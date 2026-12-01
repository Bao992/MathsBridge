import { randomUUID } from "node:crypto";

const apiUrl = process.env.SUPABASE_URL ?? "http://127.0.0.1:54321";
const anonKey = process.env.SUPABASE_ANON_KEY;
const mailpitUrl = process.env.MAILPIT_URL ?? "http://127.0.0.1:54324";
if (!anonKey) throw new Error("SUPABASE_ANON_KEY is required (use supabase status -o env).");

const email = `mathsbridge-ci+${randomUUID()}@example.test`;
const initialPassword = `Initial-${randomUUID()}-Aa9!`;
const updatedPassword = `Updated-${randomUUID()}-Bb8!`;
const headers = { apikey: anonKey, "Content-Type": "application/json" };

async function waitForEmail(subjectPart) {
  const deadline = Date.now() + 30_000;
  while (Date.now() < deadline) {
    const response = await fetch(`${mailpitUrl}/api/v1/messages`);
    if (!response.ok) throw new Error(`Mailpit list failed: ${response.status}`);
    const data = await response.json();
    const messages = data.messages ?? [];
    for (const message of messages) {
      const recipients = (message.To ?? []).map((item) => item.Address?.toLowerCase());
      if (!recipients.includes(email.toLowerCase())) continue;
      const detailResponse = await fetch(`${mailpitUrl}/api/v1/message/${message.ID}`);
      if (!detailResponse.ok) continue;
      const detail = await detailResponse.json();
      const body = `${detail.Subject ?? ""}\n${detail.Text ?? ""}\n${detail.HTML ?? ""}`;
      if (body.toLowerCase().includes(subjectPart.toLowerCase())) return body;
    }
    await new Promise((resolve) => setTimeout(resolve, 500));
  }
  throw new Error(`Timed out waiting for ${subjectPart} email to ${email}`);
}

function extractVerifyUrl(body) {
  const candidates = [...body.matchAll(/https?:\\/\\/[^\\s"'<>]+/g)].map((match) =>
    match[0].replaceAll("&amp;", "&").replace(/[),]+$/, ""),
  );
  const url = candidates.find((candidate) => candidate.includes("/auth/v1/verify"));
  if (!url) throw new Error("No Supabase verification URL found in Mailpit message.");
  return url;
}

async function followEmailLink(body, expectedType) {
  const response = await fetch(extractVerifyUrl(body), { redirect: "manual" });
  if (![301, 302, 303, 307, 308].includes(response.status)) {
    throw new Error(`Email verification did not redirect (HTTP ${response.status}).`);
  }
  const location = response.headers.get("location");
  if (!location) throw new Error("Verification response did not include a redirect location.");
  const redirected = new URL(location, apiUrl);
  const params = new URLSearchParams(redirected.hash.slice(1));
  if (params.get("type") !== expectedType) {
    throw new Error(`Expected ${expectedType} callback, received ${params.get("type")}.`);
  }
  const accessToken = params.get("access_token");
  const refreshToken = params.get("refresh_token");
  if (!accessToken || !refreshToken) throw new Error("Email callback did not contain an authenticated session.");
  const userResponse = await fetch(`${apiUrl}/auth/v1/user`, {
    headers: { apikey: anonKey, Authorization: `Bearer ${accessToken}` },
  });
  if (!userResponse.ok) throw new Error(`Verified user lookup failed: HTTP ${userResponse.status}`);
  const user = await userResponse.json();
  if (user.email?.toLowerCase() !== email.toLowerCase()) throw new Error("Verified email does not match test account.");
  return { accessToken, refreshToken, user };
}

async function authPost(path, body) {
  const response = await fetch(`${apiUrl}/auth/v1/${path}`, {
    method: "POST", headers, body: JSON.stringify(body),
  });
  const result = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(`${path} failed: HTTP ${response.status} ${JSON.stringify(result)}`);
  return result;
}

const signup = await authPost("signup?redirect_to=http%3A%2F%2Flocalhost%3A5173%2Fauth%2Fcallback", {
  email, password: initialPassword, data: { full_name: "MathsBridge CI Guardian" },
});
if (signup.access_token) throw new Error("Email confirmation is enabled but signup returned an active session.");
console.log("Signup created; awaiting confirmation email.");
const confirmation = await waitForEmail("confirm");
const verified = await followEmailLink(confirmation, "signup");
console.log("Confirmation email delivered; verification link established the expected caregiver session.");

await authPost("recover?redirect_to=http%3A%2F%2Flocalhost%3A5173%2Freset-password", { email });
console.log("Password recovery requested; awaiting recovery email.");
const recovery = await waitForEmail("reset");
const recovered = await followEmailLink(recovery, "recovery");
const updateResponse = await fetch(`${apiUrl}/auth/v1/user`, {
  method: "PUT",
  headers: { ...headers, Authorization: `Bearer ${recovered.accessToken}` },
  body: JSON.stringify({ password: updatedPassword }),
});
if (!updateResponse.ok) throw new Error(`Recovery password update failed: HTTP ${updateResponse.status}`);
const login = await authPost("token?grant_type=password", { email, password: updatedPassword });
if (!login.access_token) throw new Error("Updated password did not produce an authenticated session.");
console.log("Password recovery email delivered; recovery link verified, password updated, and new password sign-in succeeded.");

const oldLogin = await fetch(`${apiUrl}/auth/v1/token?grant_type=password`, {
  method: "POST", headers, body: JSON.stringify({ email, password: initialPassword }),
});
if (oldLogin.ok) throw new Error("Previous password unexpectedly remains valid after recovery.");
console.log("Previous password rejected after recovery. Auth/email integration checks passed.");
