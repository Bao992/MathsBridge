const sessionKey = "mathsbridge-caregiver-session-v1";

export interface AuthSession {
  access_token: string;
  refresh_token: string;
  expires_at?: number;
  user: { id: string; email?: string };
  consent_accepted?: boolean;
}

function ensureOnline() {
  if (typeof navigator !== "undefined" && !navigator.onLine) {
    throw new Error("You’re offline. Reconnect before changing account details or submitting learning activity.");
  }
}

function configuration() {
  const supabaseUrl = import.meta.env.VITE_SUPABASE_URL as string | undefined;
  const anonKey = import.meta.env.VITE_SUPABASE_ANON_KEY as string | undefined;
  if (!supabaseUrl || !anonKey || !/^https:\/\//.test(supabaseUrl) && !/^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(supabaseUrl)) {
    throw new Error("MathsBridge authentication is not configured. Set the development Supabase URL and public anon key.");
  }
  return { url: supabaseUrl.replace(/\/$/, ""), key: anonKey };
}

export function getSession(): AuthSession | null {
  try {
    const raw = sessionStorage.getItem(sessionKey);
    return raw ? (JSON.parse(raw) as AuthSession) : null;
  } catch {
    return null;
  }
}

export function saveSession(session: AuthSession | null) {
  if (session) sessionStorage.setItem(sessionKey, JSON.stringify(session));
  else sessionStorage.removeItem(sessionKey);
}

async function authRequest(path: string, body: Record<string, unknown>) {
  ensureOnline();
  const { url, key } = configuration();
  const response = await fetch(`${url}/auth/v1/${path}`, {
    method: "POST",
    headers: { "Content-Type": "application/json", apikey: key },
    body: JSON.stringify(body),
  });
  const result = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(result.msg || result.message || result.error_description || result.error || "Authentication failed. Please try again.");
  return result;
}

export async function signUp(email: string, password: string, fullName: string) {
  ensureOnline();
  let result: { access_token?: string; refresh_token?: string; expires_at?: number; expires_in?: number; user: AuthSession["user"] };
  try {
    const redirectTo = `${window.location.origin}/auth/callback`;
    result = await authRequest(`signup?redirect_to=${encodeURIComponent(redirectTo)}`, { email, password, data: { full_name: fullName } });
  } catch (error) {
    if (error instanceof Error && (error.message.includes("not configured") || error.message.includes("offline"))) throw error;
    throw new Error("We couldn’t create your account. Check your details or try signing in.", { cause: error });
  }
  if (result.access_token && result.refresh_token) {
    saveSession({ access_token: result.access_token, refresh_token: result.refresh_token, expires_at: result.expires_at ?? Math.floor(Date.now() / 1000) + (result.expires_in ?? 3600), user: result.user });
    return { signedIn: true };
  }
  return { signedIn: false };
}

export async function signIn(email: string, password: string) {
  let result: { access_token: string; refresh_token: string; expires_at?: number; expires_in?: number; user: AuthSession["user"] };
  try {
    result = await authRequest("token?grant_type=password", { email, password });
  } catch (error) {
    if (error instanceof Error && (error.message.includes("not configured") || error.message.includes("offline"))) throw error;
    throw new Error("Email or password is incorrect.", { cause: error });
  }
  // GoTrue token responses may provide expires_in without an absolute expires_at.
  // Persist a calculated expiry so freshSession refreshes the access token before
  // it expires instead of treating a missing timestamp as valid indefinitely.
  saveSession({
    access_token: result.access_token,
    refresh_token: result.refresh_token,
    expires_at: result.expires_at ?? Math.floor(Date.now() / 1000) + (result.expires_in ?? 3600),
    user: result.user,
  });
}

async function freshSession() {
  const session = getSession();
  if (!session) return null;
  if (!session.expires_at || session.expires_at * 1000 > Date.now() + 60_000) return session;
  try {
    const result = await authRequest("token?grant_type=refresh_token", { refresh_token: session.refresh_token });
    const refreshed: AuthSession = {
      access_token: result.access_token,
      refresh_token: result.refresh_token,
      expires_at: result.expires_at ?? Math.floor(Date.now() / 1000) + (result.expires_in ?? 3600),
      user: result.user,
      consent_accepted: session.consent_accepted,
    };
    saveSession(refreshed);
    return refreshed;
  } catch {
    saveSession(null);
    throw new Error("Your caregiver session expired. Please log in again.");
  }
}

export async function signOut() {
  const session = getSession();
  if (session) {
    const { url, key } = configuration();
    await fetch(`${url}/auth/v1/logout`, {
      method: "POST",
      headers: { apikey: key, Authorization: `Bearer ${session.access_token}` },
    }).catch(() => undefined);
  }
  saveSession(null);
}

export async function acceptPrivacyNotice(guardianAttested: boolean) {
  ensureOnline();
  if (guardianAttested !== true) throw new Error("Confirm that you are an adult parent or legal guardian to continue.");
  const session = await freshSession();
  if (!session) throw new Error("Please sign in again.");
  const { url, key } = configuration();
  const response = await fetch(`${url}/rest/v1/rpc/mb_accept_privacy_notice`, {
    method: "POST",
    headers: {
      apikey: key,
      Authorization: `Bearer ${session.access_token}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ p_notice_version: "mathsbridge-privacy-notice-v1", p_guardian_attested: true }),
  });
  if (!response.ok) {
    const result = await response.json().catch(() => ({}));
    throw new Error(result.message || result.error || "We could not record your acceptance. Please try again.");
  }
  saveSession({ ...session, consent_accepted: true });
}

export async function learnerApi<T>(payload: Record<string, unknown>): Promise<T> {
  ensureOnline();
  // Keep caregiver credentials out of learner requests. Caregiver actions refresh
  // and send the caregiver bearer token; learner actions use only their scoped token.
  const isCaregiverAction = typeof payload.action === "string" && payload.action.startsWith("caregiver.");
  const session = isCaregiverAction ? await freshSession() : null;
  const learnerToken = sessionStorage.getItem("mathsbridge-learner-session");
  const { url, key } = configuration();
  const headers: Record<string, string> = { apikey: key, "Content-Type": "application/json" };
  if (session?.access_token) headers.Authorization = `Bearer ${session.access_token}`;
  if (!isCaregiverAction && learnerToken) headers["X-Learner-Session"] = learnerToken;
  const response = await fetch(`${url}/functions/v1/learner-api`, {
    method: "POST",
    headers,
    body: JSON.stringify(payload),
  });
  const result = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(result.error || "The request could not be completed.");
  return result as T;
}


export async function completeEmailConfirmation(): Promise<"complete" | "email_change_pending"> {
  ensureOnline();
  const query = new URLSearchParams(window.location.search);
  const params = new URLSearchParams(window.location.hash.replace(/^#/, ""));
  const accessToken = params.get("access_token");
  const refreshToken = params.get("refresh_token");
  const type = params.get("type");
  const authError = params.get("error_description") || params.get("error") || query.get("error_description") || query.get("error");
  const message = params.get("message") || query.get("message") || "";

  if (authError) throw new Error("Your email confirmation link is invalid or has expired. Please request a new one.");

  // With secure email change enabled, Supabase accepts the first of the two
  // confirmation links without creating a session. It redirects with a
  // message asking the user to confirm the other inbox. Do not treat this as
  // an error and do not grant a caregiver session yet.
  if (message.toLowerCase().includes("confirmation link accepted")) {
    window.history.replaceState({}, document.title, window.location.pathname);
    return "email_change_pending";
  }

  if (!accessToken || !refreshToken || (type !== "signup" && type !== "email_change")) {
    throw new Error("This email confirmation link is invalid or has expired. Please request a new one.");
  }

  const { url, key } = configuration();
  const response = await fetch(`${url}/auth/v1/user`, {
    method: "GET",
    headers: { apikey: key, Authorization: `Bearer ${accessToken}` },
  });
  const user = await response.json().catch(() => ({}));
  if (!response.ok || typeof user.id !== "string") {
    throw new Error("We could not verify your email. Please request a new confirmation link.");
  }

  const expiresIn = Number(params.get("expires_in") || 3600);
  saveSession({
    access_token: accessToken,
    refresh_token: refreshToken,
    expires_at: Math.floor(Date.now() / 1000) + (Number.isFinite(expiresIn) ? expiresIn : 3600),
    user: { id: user.id, email: user.email },
  });
  window.history.replaceState({}, document.title, window.location.pathname);
  return "complete";
}

export async function requestPasswordReset(email: string) {
  const redirectTo = `${window.location.origin}/reset-password`;
  await authRequest(`recover?redirect_to=${encodeURIComponent(redirectTo)}`, { email: email.trim() });
}

export async function updatePasswordFromRecovery(password: string) {
  ensureOnline();
  const { url, key } = configuration();
  const params = new URLSearchParams(window.location.hash.replace(/^#/, ""));
  const token = params.get("access_token");
  const type = params.get("type");
  if (!token || type !== "recovery") {
    throw new Error("This password-reset link is invalid or has expired. Request a new one.");
  }
  const response = await fetch(`${url}/auth/v1/user`, {
    method: "PUT",
    headers: { apikey: key, Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
    body: JSON.stringify({ password }),
  });
  const result = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(result.msg || result.message || "Your password could not be updated. Request a new reset link.");
  window.history.replaceState({}, document.title, `${window.location.pathname}`);
}


export async function requestCaregiverEmailChange(email: string) {
  ensureOnline();
  const session = await freshSession();
  if (!session) throw new Error("Please log in again.");
  const { url, key } = configuration();
  const redirectTo = `${window.location.origin}/auth/callback`;
  const response = await fetch(`${url}/auth/v1/user?redirect_to=${encodeURIComponent(redirectTo)}`, {
    method: "PUT",
    headers: { apikey: key, Authorization: `Bearer ${session.access_token}`, "Content-Type": "application/json" },
    body: JSON.stringify({ email: email.trim() }),
  });
  const result = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(result.msg || result.message || "We couldn’t request the email change. Try again.");
}
