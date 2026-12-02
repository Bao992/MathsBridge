-- Phase 2 edge-case hardening: distinguish caregiver unlink from idle expiry
-- and make lesson feedback submissions idempotent across retries.
BEGIN;

ALTER TABLE public.learners
  ADD COLUMN IF NOT EXISTS learner_session_revoked_token_hash text,
  ADD COLUMN IF NOT EXISTS learner_session_revocation_reason text;

ALTER TABLE public.learners
  ADD CONSTRAINT learners_session_revocation_reason_check
  CHECK (
    learner_session_revocation_reason IS NULL
    OR learner_session_revocation_reason IN ('caregiver_unlinked', 'pin_reset')
  );

ALTER TABLE public.lesson_feedback
  ADD COLUMN IF NOT EXISTS submission_key uuid;

CREATE UNIQUE INDEX IF NOT EXISTS lesson_feedback_learner_submission_key_uidx
  ON public.lesson_feedback (learner_id, submission_key)
  WHERE submission_key IS NOT NULL;

CREATE OR REPLACE FUNCTION public.mb_caregiver_reset_learner_pin(
  p_caregiver_id uuid, p_learner_id uuid, p_pin_hash text
) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $function$
BEGIN
  IF p_pin_hash IS NULL OR p_pin_hash NOT LIKE '$argon2id$%' THEN
    RAISE EXCEPTION 'Invalid PIN hash';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.caregiver_learners cl
    WHERE cl.caregiver_id = p_caregiver_id
      AND cl.learner_id = p_learner_id
      AND cl.status = 'Active'
  ) THEN
    RAISE EXCEPTION 'Learner link unavailable';
  END IF;

  UPDATE public.learners
  SET pin_hash = p_pin_hash,
      pin_changed_at = now(),
      pin_failed_attempts = 0,
      pin_locked_until = NULL,
      learner_session_revoked_token_hash = learner_session_token_hash,
      learner_session_revocation_reason = CASE
        WHEN learner_session_token_hash IS NOT NULL THEN 'pin_reset'
        ELSE learner_session_revocation_reason
      END,
      learner_session_token_hash = NULL,
      learner_session_expires_at = NULL,
      learner_session_last_seen_at = NULL
  WHERE id = p_learner_id AND status = 'Active';
  RETURN FOUND;
END;
$function$;

CREATE OR REPLACE FUNCTION public.mb_caregiver_unlink_learner(
  p_caregiver_id uuid, p_learner_id uuid
) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $function$
DECLARE
  v_updated integer;
BEGIN
  UPDATE public.caregiver_learners
  SET status = 'Unlinked',
      pairing_code_hash = NULL,
      pairing_code_digest = NULL,
      code_expires_at = NULL,
      pairing_failed_attempts = 0,
      pairing_locked_until = NULL
  WHERE caregiver_id = p_caregiver_id
    AND learner_id = p_learner_id
    AND status = 'Active';
  GET DIAGNOSTICS v_updated = ROW_COUNT;
  IF v_updated = 0 THEN RETURN false; END IF;

  UPDATE public.learners
  SET learner_session_revoked_token_hash = learner_session_token_hash,
      learner_session_revocation_reason = CASE
        WHEN learner_session_token_hash IS NOT NULL THEN 'caregiver_unlinked'
        ELSE learner_session_revocation_reason
      END,
      learner_session_token_hash = NULL,
      learner_session_expires_at = NULL,
      learner_session_last_seen_at = NULL
  WHERE id = p_learner_id;
  RETURN true;
END;
$function$;

-- This diagnostic returns only a coarse reason for the exact presented token.
-- It never returns learner identity or session data to the caller.
CREATE OR REPLACE FUNCTION public.mb_learner_session_failure(p_token_digest text)
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT CASE
    WHEN l.learner_session_revoked_token_hash = p_token_digest
      AND l.learner_session_revocation_reason = 'caregiver_unlinked'
      THEN 'CAREGIVER_UNLINKED'
    WHEN l.learner_session_revoked_token_hash = p_token_digest
      AND l.learner_session_revocation_reason = 'pin_reset'
      THEN 'SESSION_REVOKED'
    WHEN l.learner_session_token_hash = p_token_digest
      AND (
        l.learner_session_expires_at <= now()
        OR l.learner_session_last_seen_at <= now() - interval '30 minutes'
      )
      THEN 'SESSION_EXPIRED'
    ELSE 'SESSION_INVALID'
  END
  FROM public.learners l
  WHERE l.learner_session_token_hash = p_token_digest
     OR l.learner_session_revoked_token_hash = p_token_digest
  LIMIT 1;
$function$;

DROP FUNCTION IF EXISTS public.mb_submit_lesson_feedback(uuid, uuid, text, text);

CREATE OR REPLACE FUNCTION public.mb_submit_lesson_feedback(
  p_learner_id uuid,
  p_lesson_id uuid,
  p_category text,
  p_note text DEFAULT NULL,
  p_submission_key uuid DEFAULT NULL
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_id uuid;
  v_count integer;
  v_existing public.lesson_feedback%rowtype;
BEGIN
  IF p_submission_key IS NULL THEN
    RAISE EXCEPTION 'Feedback submission key is required';
  END IF;

  PERFORM pg_advisory_xact_lock(hashtextextended(p_learner_id::text || ':feedback', 0));

  IF NOT EXISTS (
    SELECT 1 FROM public.learners l
    WHERE l.id = p_learner_id
      AND l.status = 'Active'
      AND l.learner_session_expires_at > now()
      AND l.learner_session_last_seen_at > now() - interval '30 minutes'
      AND EXISTS (
        SELECT 1 FROM public.caregiver_learners cl
        WHERE cl.learner_id = l.id AND cl.status = 'Active'
      )
  ) THEN
    RAISE EXCEPTION 'Learner session expired';
  END IF;

  IF p_category NOT IN ('Sepedi wording', 'Mathematics explanation', 'Other issue')
    OR (p_note IS NOT NULL AND char_length(p_note) > 300) THEN
    RAISE EXCEPTION 'Invalid feedback';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.lessons le
    JOIN public.topics t ON t.id = le.topic_id
    JOIN public.learners l ON l.id = p_learner_id AND l.grade = t.grade
    WHERE le.id = p_lesson_id
      AND le.status = 'Published'
      AND t.status = 'Published'
  ) THEN
    RAISE EXCEPTION 'Lesson unavailable';
  END IF;

  SELECT f.* INTO v_existing
  FROM public.lesson_feedback f
  WHERE f.learner_id = p_learner_id
    AND f.submission_key = p_submission_key;

  IF FOUND THEN
    IF v_existing.lesson_id <> p_lesson_id
      OR v_existing.category <> p_category
      OR v_existing.note IS DISTINCT FROM p_note THEN
      RAISE EXCEPTION 'Feedback submission key was reused with different content';
    END IF;
    RETURN v_existing.id;
  END IF;

  SELECT count(*) INTO v_count
  FROM public.lesson_feedback f
  WHERE f.learner_id = p_learner_id
    AND f.created_at >= date_trunc('day', now() AT TIME ZONE 'UTC') AT TIME ZONE 'UTC';

  IF v_count >= 5 THEN
    RAISE EXCEPTION 'Daily feedback limit reached';
  END IF;

  INSERT INTO public.lesson_feedback (
    learner_id, lesson_id, category, note, submission_key
  )
  VALUES (
    p_learner_id, p_lesson_id, p_category, p_note, p_submission_key
  )
  RETURNING id INTO v_id;

  UPDATE public.learners
  SET learner_session_last_seen_at = now()
  WHERE id = p_learner_id;

  RETURN v_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.mb_learner_session_failure(text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mb_learner_session_failure(text)
  TO service_role;

REVOKE ALL ON FUNCTION public.mb_submit_lesson_feedback(uuid, uuid, text, text, uuid)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mb_submit_lesson_feedback(uuid, uuid, text, text, uuid)
  TO service_role;

COMMIT;
