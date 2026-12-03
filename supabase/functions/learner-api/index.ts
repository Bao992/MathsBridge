import { createClient, type SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2.57.4';
import { argon2id, argon2Verify } from 'npm:hash-wasm@4.12.0';
import { pairingFailure } from './pairing-error.ts';
import { isAllowedOrigin } from './origin.ts';

const supabaseUrl = Deno.env.get('SUPABASE_URL');
const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
const pairingPepper = Deno.env.get('MATHSBRIDGE_PAIRING_PEPPER');
const appOrigin = Deno.env.get('APP_ORIGIN');

// Fail at startup rather than accepting requests with incomplete or unsafe configuration.
if (
  !supabaseUrl ||
  !serviceKey ||
  !pairingPepper ||
  !/^(?:[0-9a-f]{2}){32,}$/i.test(pairingPepper) ||
  !appOrigin
) {
  throw new Error('Required learner API configuration is missing or invalid');
}

let parsedOrigin: URL;
try {

  parsedOrigin = new URL(appOrigin);
} catch {
  throw new Error('APP_ORIGIN must be a valid origin');
}

if (
  parsedOrigin.origin !== appOrigin ||
  !['http:', 'https:'].includes(parsedOrigin.protocol) ||
  (parsedOrigin.protocol === 'http:' &&
    !['localhost', '127.0.0.1'].includes(parsedOrigin.hostname))
) {
  throw new Error('APP_ORIGIN must be an exact HTTPS origin, except for local development');
}

// Keep the configured canonical origin and allow only this app's Vercel preview
// hostnames. Do not use a broad *.vercel.app wildcard for credentialed API access.
const corsHeadersFor = (origin: string | null) => ({
  ...(origin && isAllowedOrigin(origin, appOrigin) ? { 'Access-Control-Allow-Origin': origin } : {}),
  'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-learner-session',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Vary': 'Origin',
});
const json = (status: number, body: unknown, origin: string | null = null) => new Response(JSON.stringify(body), {
  status,
  headers: {
    ...corsHeadersFor(origin),
    'Content-Type': 'application/json',
    'Cache-Control': 'no-store',
  },
});
const fail = (message = 'Request could not be completed', status = 400, origin: string | null = null) =>
  json(status, { error: message }, origin);

const admin = createClient(supabaseUrl, serviceKey, {
  auth: {
    persistSession: false,
    autoRefreshToken: false,
  },
});

const randomBytes = (length: number) => crypto.getRandomValues(new Uint8Array(length));
function pairingCode() {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  let code = '';
  while (code.length < 8) {
    const bytes = randomBytes(16);
    for (const byte of bytes) {
      // Rejection sampling avoids modulo bias (32 symbols; accept 0..223).
      if (byte < 224) code += alphabet[byte % alphabet.length];
      if (code.length === 8) break;
    }
  }
  return code;
}
async function consumeRateLimit(action: string, identity: string, maximum: number, windowSeconds: number) {
  // Identity is a caregiver ID, learner ID, or stable pairing ID. The helper HMACs it
  // before storage so raw identifiers are not written to the rate-limit table.
  // Do not trust caller-supplied X-Forwarded-For values as a security boundary.
  const bucket = await hmac(`${action}:${identity}`);
  const allowed = await rpc<boolean>('mb_consume_rate_limit', { p_bucket: bucket, p_max: maximum, p_window_seconds: windowSeconds });
  return allowed === true;
}
const hex = (bytes: Uint8Array) => [...bytes].map((b) => b.toString(16).padStart(2, '0')).join('');
const digest = async (value: string) => hex(new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(value))));
async function hmac(value: string) {
  const key = await crypto.subtle.importKey('raw', new TextEncoder().encode(pairingPepper), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  return hex(new Uint8Array(await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(value))));
}
async function hashPin(pin: string) {
  return await argon2id({ password: pin, salt: randomBytes(16), parallelism: 1, iterations: 3, memorySize: 65536, hashLength: 32, outputType: 'encoded' });
}
const validPin = (pin: unknown): pin is string => typeof pin === 'string' && /^\d{4}$/.test(pin);
const validUuid = (value: unknown): value is string => typeof value === 'string' && /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(value);
async function rpc<T>(name: string, args: Record<string, unknown>) {
  const { data, error } = await admin.rpc(name, args);
  if (error) throw new Error(error.message);
  return data as T;
}
async function caregiver(req: Request) {
  const token = req.headers.get('Authorization')?.replace(/^Bearer\s+/i, '');
  if (!token) throw new Error('AUTH_REQUIRED');
  const { data, error } = await admin.auth.getUser(token);
  if (error || !data.user) throw new Error('AUTH_REQUIRED');
  return data.user;
}
async function learnerSession(req: Request) {
  const token = req.headers.get('X-Learner-Session');
  if (!token || !/^[A-Za-z0-9_-]{40,100}$/.test(token)) throw new Error('LEARNER_AUTH_REQUIRED');
  const tokenDigest = await digest(token);
  try {
    const rows = await rpc<Array<{ learner_id: string; display_name: string; grade: number }>>('mb_validate_learner_session', { p_token_digest: tokenDigest });
    if (rows?.[0]) return rows[0];
  } catch {
    // Diagnose only the exact presented token; the RPC returns no learner data.
  }
  const failure = await rpc<string>('mb_learner_session_failure', { p_token_digest: tokenDigest });
  if (failure === 'CAREGIVER_UNLINKED') throw new Error('CAREGIVER_UNLINKED');
  throw new Error('LEARNER_AUTH_REQUIRED');
}

type CaregiverLearnerRow = {
  learner_id: string;
  status: string;
  created_at: string;
};

Deno.serve(async (req) => {
  const origin = req.headers.get('Origin');
  const respond = (status: number, body: unknown) => json(status, body, origin);
  const reject = (message = 'Request could not be completed', status = 400) => fail(message, status, origin);
  // Reject untrusted browser origins before processing any request. Keep the
  // rejection helper initialized before this guard so disallowed origins get
  // a deliberate 403 rather than a runtime ReferenceError.
  if (origin && !isAllowedOrigin(origin, appOrigin)) return reject('Origin not allowed', 403);
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeadersFor(origin) });
  if (req.method !== 'POST') return reject('Method not allowed', 405);
  let parsed: unknown;
  try {
    parsed = await req.json();
  } catch {
    return reject('Invalid request body');
  }

  if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
    return reject('Invalid request body');
  }

  const body = parsed as Record<string, unknown>;
  const action = typeof body.action === 'string' ? body.action : '';
  try {
    if (action === 'caregiver.consentStatus') {
      const user = await caregiver(req);
      const accepted = await rpc<boolean>('mb_has_current_privacy_consent', { p_caregiver_id: user.id });
      return respond(200, { accepted: accepted === true });
    }

    if (action === 'caregiver.learners') {
      const user = await caregiver(req);
      // Fetch caregiver links and learner profiles separately. This avoids relying
      // on PostgREST's embedded relationship inference for this join.
      const { data: links, error: linksError } = await admin.from('caregiver_learners')
        .select('learner_id,status,created_at')
        .eq('caregiver_id', user.id).eq('status', 'Active').order('created_at', { ascending: false });
      if (linksError) throw linksError;
      const rows = (links ?? []) as CaregiverLearnerRow[];
      const learnerIds = [...new Set(rows.map((row) => row.learner_id))];
      if (learnerIds.length === 0) return respond(200, { learners: [] });
      const { data: profiles, error: profilesError } = await admin.from('learners')
        .select('id,display_name,grade')
        .in('id', learnerIds);
      if (profilesError) throw profilesError;
      const profilesById = new Map((profiles ?? []).map((profile) => [profile.id, profile]));
      const learners = rows.flatMap((row) => {
        const profile = profilesById.get(row.learner_id);
        return profile ? [{
          learner_id: row.learner_id, status: row.status, created_at: row.created_at,          display_name: profile.display_name, grade: profile.grade,
        }] : [];
      });
      return respond(200, { learners });
    }

    if (action === 'caregiver.progress') {
      const user = await caregiver(req);
      const rows = await rpc<Array<Record<string, unknown>>>('mb_caregiver_learner_progress', { p_caregiver_id: user.id });
      return respond(200, { learners: rows ?? [] });
    }

    if (action === 'caregiver.resetLearnerPin') {
      const user = await caregiver(req);
      if (!await consumeRateLimit('caregiver-pin-reset', user.id, 5, 3600)) return reject('Too many PIN reset requests. Try again later.', 429);
      if (!validUuid(body.learnerId) || !validPin(body.pin)) return reject('Enter a valid learner and four-digit PIN');
      const pinHash = await hashPin(body.pin);
      const updated = await rpc<boolean>('mb_caregiver_reset_learner_pin', {
        p_caregiver_id: user.id, p_learner_id: body.learnerId, p_pin_hash: pinHash,
      });
      if (!updated) return reject('Learner profile unavailable', 404);
      return respond(200, { success: true });
    }

    if (action === 'caregiver.unlinkLearner') {
      const user = await caregiver(req);
      if (!await consumeRateLimit('caregiver-unlink', user.id, 10, 3600)) return reject('Too many requests. Try again later.', 429);
      if (!validUuid(body.learnerId)) return reject('Invalid learner profile');
      const updated = await rpc<boolean>('mb_caregiver_unlink_learner', {
        p_caregiver_id: user.id, p_learner_id: body.learnerId,
      });
      if (!updated) return reject('Learner profile unavailable', 404);
      return respond(200, { success: true });
    }

    if (action === 'caregiver.createLearner') {
      const user = await caregiver(req);
      if (!await consumeRateLimit('caregiver-create-learner', user.id, 10, 3600)) return reject('Too many learner profiles created. Try again later.', 429);
      const name = typeof body.displayName === 'string' ? body.displayName.trim() : '';
      const grade = Number(body.grade);
      if (!name || name.length > 60 || !Number.isInteger(grade) || grade < 4 || grade > 7) return reject('Enter a learner name and a grade from 4 to 7');
      const code = pairingCode();
      const codeDigest = await hmac(code);
      const rows = await rpc<Array<{ pairing_id: string; learner_id: string; expires_at: string }>>('mb_create_learner_pairing', {
        p_caregiver_id: user.id, p_display_name: name, p_grade: grade, p_code_digest: codeDigest,
      });
      if (!rows?.[0]) throw new Error('Learner pairing could not be created');
      return respond(200, {
        pairingId: rows[0].pairing_id,
        learnerId: rows[0].learner_id,
        pairingCode: code,
        expiresAt: rows[0].expires_at,
      });
    }

    if (action === 'learner.redeemPairing') {
      const pairingId = body.pairingId;
      const code = typeof body.code === 'string' ? body.code.trim().toUpperCase() : '';
      if (!validUuid(pairingId) || !/^[A-HJ-NP-Z2-9]{8}$/.test(code) || !validPin(body.pin)) {
        return reject('Enter a valid pairing ID, 8-character code and 4-digit PIN');
      }
      // The stable pairing ID ensures different guessed codes share one rate-limit bucket.
      if (!await consumeRateLimit('pairing-redemption', pairingId, 5, 900)) {
        return reject('Too many attempts. Try again in 15 minutes.', 429);
      }
      const pinHash = await hashPin(body.pin);
      const sessionToken = hex(randomBytes(32));
      const rows = await rpc<Array<{ learner_id: string; display_name: string; grade: number; expires_at: string }>>('mb_redeem_pairing_session', {
        p_pairing_id: pairingId,
        p_code_digest: await hmac(code),
        p_pin_hash: pinHash,
        p_token_digest: await digest(sessionToken),
      });
      if (!rows?.[0]) {
        const { data: pairingState, error: pairingStateError } = await admin
          .from('caregiver_learners')
          .select('pairing_code_digest, code_expires_at, pairing_locked_until')
          .eq('id', pairingId)
          .maybeSingle();
        if (pairingStateError) throw pairingStateError;

        const failure = pairingFailure(pairingState);
        return reject(failure.message, failure.status);
      }
      return respond(200, {
        learner: { learner_id: rows[0].learner_id, display_name: rows[0].display_name, grade: rows[0].grade },
        sessionToken,
        expiresAt: rows[0].expires_at,
      });
    }

    if (action === 'learner.login') {
      if (!validUuid(body.learnerId) || !validPin(body.pin)) return reject('Enter your learner profile and 4-digit PIN');
      if (!await consumeRateLimit('learner-login', body.learnerId, 10, 900)) return reject('Too many attempts. Try again in 15 minutes.', 429);
      const rows = await rpc<Array<{ learner_id: string; pin_hash: string | null; pin_failed_attempts: number; pin_locked_until: string | null; status: string }>>('mb_get_learner_auth', { p_learner_id: body.learnerId });
      const record = rows?.[0];
      if (!record || record.status !== 'Active' || !record.pin_hash) return reject('Learner profile or PIN is incorrect', 401);
      if (record.pin_locked_until && new Date(record.pin_locked_until).getTime() > Date.now()) return reject('Too many attempts. Try again in 15 minutes.', 429);
      const matches = await argon2Verify({ password: body.pin, hash: record.pin_hash });
      if (!matches) {
        await rpc('mb_record_pin_failure', { p_learner_id: record.learner_id });
        return reject('Learner profile or PIN is incorrect', 401);
      }
      const sessionToken = hex(randomBytes(32));
      const expiresAt = await rpc<string>('mb_issue_learner_session', { p_learner_id: record.learner_id, p_token_digest: await digest(sessionToken) });
      const learner = await learnerById(admin, record.learner_id);
      return respond(200, { learner, sessionToken, expiresAt });
    }

    if (action === 'learner.me') {
      const learner = await learnerSession(req);
      return respond(200, { learner: { id: learner.learner_id, display_name: learner.display_name, grade: learner.grade } });
    }

    if (action === 'learner.logout') {
      const learner = await learnerSession(req);
      const sessionToken = req.headers.get('X-Learner-Session');
      if (!sessionToken) return reject('Learner session expired. Sign in again.', 401);

      const tokenDigest = await digest(sessionToken);
      await rpc('mb_revoke_learner_session', {
        p_learner_id: learner.learner_id,
        p_token_digest: tokenDigest,
      });
      return respond(200, { success: true });
    }

    if (action === 'learner.progress') {
      const learner = await learnerSession(req);
      const rows = await rpc<Array<Record<string, unknown>>>('mb_learner_progress', { p_learner_id: learner.learner_id });
      return respond(200, { topics: rows ?? [] });
    }

    if (action === 'learner.homeActivities') {
      const learner = await learnerSession(req);
      const rows = await rpc<Array<Record<string, unknown>>>('mb_learner_home_activities', { p_learner_id: learner.learner_id });
      return respond(200, { activities: rows ?? [] });
    }

    if (action === 'caregiver.homeActivities') {
      const user = await caregiver(req);
      const rows = await rpc<Array<Record<string, unknown>>>('mb_caregiver_home_activities', { p_caregiver_id: user.id });
      return respond(200, { activities: rows ?? [] });
    }

    if (action === 'caregiver.topicProgress') {
      const user = await caregiver(req);
      const rows = await rpc<Array<Record<string, unknown>>>('mb_caregiver_topic_progress', { p_caregiver_id: user.id });
      return respond(200, { topics: rows ?? [] });
    }

    if (action === 'learner.topics') {
      const learner = await learnerSession(req);
      const { data, error } = await admin.from('topics').select('id,grade,title,description,title_sepedi,description_sepedi,topic_order').eq('grade', learner.grade).eq('status', 'Published').order('topic_order');
      if (error) throw error;
      return respond(200, { topics: data ?? [] });
    }

    if (action === 'learner.lessons') {
      const learner = await learnerSession(req);
      if (!validUuid(body.topicId)) return reject('Invalid topic');
      const lessons = await rpc<Array<{id:string;topic_id:string;sepedi_explanation:string;english_terms:string;worked_example:string;worked_example_sepedi:string|null;title_sepedi:string|null;description_sepedi:string|null}>>(
        'mb_learner_lessons', { p_learner_id: learner.learner_id, p_topic_id: body.topicId },
      );
      return respond(200, { lessons: lessons ?? [] });
    }

    if (action === 'learner.questions') {
      const learner = await learnerSession(req);
      if (!validUuid(body.lessonId)) return reject('Invalid lesson');
      const questions = await rpc<Array<{id:string;lesson_id:string;question_text:string;options:string[];question_text_sepedi:string|null;options_sepedi:string[]|null;explanation:string;explanation_sepedi:string|null}>>(
        'mb_learner_questions', { p_learner_id: learner.learner_id, p_lesson_id: body.lessonId },
      );
      return respond(200, { questions: questions ?? [] });
    }

    if (action === 'learner.submitAnswer') {
      const learner = await learnerSession(req);
      if (!validUuid(body.questionId) || typeof body.selectedOption !== 'string' || body.selectedOption.length > 100) return reject('Invalid answer');
      if (!validUuid(body.submissionKey)) return reject('Invalid answer submission key');      const rows = await rpc<Array<{ attempt_id: string; is_correct: boolean; explanation: string; explanation_sepedi: string | null }>>('mb_submit_answer', { p_learner_id: learner.learner_id, p_question_id: body.questionId, p_selected_option: body.selectedOption, p_submission_key: body.submissionKey });
      return respond(200, { result: rows[0] });
    }

    if (action === 'learner.submitFeedback') {
      const learner = await learnerSession(req);
      const categories = ['Sepedi wording', 'Mathematics explanation', 'Other issue'];
      if (!validUuid(body.lessonId) || !validUuid(body.submissionKey) || typeof body.category !== 'string' || !categories.includes(body.category) || (body.note !== undefined && (typeof body.note !== 'string' || body.note.length > 300))) return reject('Invalid feedback details');
      const feedbackId = await rpc<string>('mb_submit_lesson_feedback', { p_learner_id: learner.learner_id, p_lesson_id: body.lessonId, p_category: body.category, p_note: body.note ?? null, p_submission_key: body.submissionKey });
      return respond(200, { feedbackId });
    }

    return reject('Unknown action', 404);
  } catch (error) {
    const message = error instanceof Error ? error.message : '';
    if (message === 'AUTH_REQUIRED') return reject('Caregiver sign-in required', 401);
    if (message === 'CAREGIVER_UNLINKED') return reject('CAREGIVER_UNLINKED', 401);
    if (message === 'LEARNER_AUTH_REQUIRED') return reject('Learner session expired. Sign in again.', 401);
    // Do not send database details or secrets to clients.
    console.error('MathsBridge learner API request failed', { action, category: 'request_error' });
    return reject('Request could not be completed. Please try again.', 500);
  }
});

async function learnerById(client: SupabaseClient, learnerId: string) {
  const { data, error } = await client.from('learners').select('id,display_name,grade,status').eq('id', learnerId).single();
  if (error || !data) throw new Error('Learner unavailable');
  return data;
}