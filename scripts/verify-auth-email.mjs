import { randomUUID } from "node:crypto";

const api = process.env.SUPABASE_URL || "http://127.0.0.1:54321";
const key = process.env.SUPABASE_ANON_KEY;
const mailpit = process.env.MAILPIT_URL || "http://127.0.0.1:54324";
if (!key) throw new Error("SUPABASE_ANON_KEY is required.");

const email = "mathsbridge-ci+" + randomUUID() + "@example.test";
const oldPassword = "Initial-" + randomUUID() + "-Aa9!";
const newPassword = "Updated-" + randomUUID() + "-Bb8!";
const headers = { apikey: key, "Content-Type": "application/json" };

async function post(path, body) {
  const response = await fetch(api + "/auth/v1/" + path, {
    method: "POST", headers, body: JSON.stringify(body),
  });
  const data = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(path + ": HTTP " + response.status + " " + JSON.stringify(data));
  return data;
}

async function waitForMessage(subject) {
  const deadline = Date.now() + 45_000;
  while (Date.now() < deadline) {
    const response = await fetch(mailpit + "/api/v1/messages");
    if (!response.ok) throw new Error("Mailpit returned HTTP " + response.status);
    const messages = (await response.json()).messages || [];
    for (const message of messages) {
      if (!(message.To || []).some((to) => to.Address?.toLowerCase() === email.toLowerCase())) continue;
      const detailResponse = await fetch(mailpit + "/api/v1/message/" + message.ID);
      if (!detailResponse.ok) continue;
      const detail = await detailResponse.json();
      const body = String(detail.Subject || "") + "\n" + String(detail.Text || "") + "\n" + String(detail.HTML || "");
      if (body.toLowerCase().includes(subject.toLowerCase())) return body;
    }
    await new Promise((resolve) => setTimeout(resolve, 500));
  }
  throw new Error("Timed out waiting for " + subject + " email to " + email);
}

function verificationUrl(message) {
  const urls = [...message.matchAll(/https?:\\/\\/[^\\s"'<>]+/g)]
    .map((match) => match[0].replaceAll("&amp;", "&").replace(/[),]+$/, ""));
  const found = urls.find((url) => url.includes("/auth/v1/verify"));
  if (!found) throw new Error("Mailpit message did not contain a Supabase verification URL.");
  return found;
}

async function consumeLink(message, type) {
  const response = await fetch(verificationUrl(message), { redirect: "manual" });
  if (![301, 302, 303, 307, 308].includes(response.status)) {
    throw new Error("Verification returned HTTP " + response.status + ", expected redirect.");
  }
  const location = response.headers.get("location");
  if (!location) throw new Error("Verification response omitted redirect location.");
  const callback = new URL(location, api);
  const params = new URLSearchParams(callback.hash.slice(1));
  if (params.get("type") !== type) throw new Error("Expected " + type + " callback; got " + params.get("type") + ".");
  const accessToken = params.get("access_token");
  if (!accessToken || !params.get("refresh_token")) throw new Error("Callback omitted session tokens.");
  const userResponse = await fetch(api + "/auth/v1/user", {
    headers: { apikey: key, Authorization: "Bearer " + accessToken },
  });
  if (!userResponse.ok) throw new Error("Verified user lookup failed: HTTP " + userResponse.status);
  const user = await userResponse.json();
  if (user.email?.toLowerCase() !== email.toLowerCase()) throw new Error("Verified account email mismatch.");
  return accessToken;
}

const signup = await post("signup?redirect_to=http%3A%2F%2Flocalhost%3A5173%2Fauth%2Fcallback", {
  email, password: oldPassword, data: { full_name: "MathsBridge CI Guardian" },
});
if (signup.access_token) throw new Error("Signup unexpectedly bypassed email confirmation.");
console.log("Signup request accepted; waiting for confirmation email.");
await consumeLink(await waitForMessage("confirm"), "signup");
console.log("Confirmation email delivered and verification link produced a valid caregiver session.");

await post("recover?redirect_to=http%3A%2F%2Flocalhost%3A5173%2Freset-password", { email });
console.log("Password recovery requested; waiting for recovery email.");
const recoveryToken = await consumeLink(await waitForMessage("reset"), "recovery");
const update = await fetch(api + "/auth/v1/user", {
  method: "PUT",
  headers: { ...headers, Authorization: "Bearer " + recoveryToken },
  body: JSON.stringify({ password: newPassword }),
});
if (!update.ok) throw new Error("Password update failed: HTTP " + update.status);
const login = await post("token?grant_type=password", { email, password: newPassword });
if (!login.access_token) throw new Error("Updated password did not authenticate.");
const oldLogin = await fetch(api + "/auth/v1/token?grant_type=password", {
  method: "POST", headers, body: JSON.stringify({ email, password: oldPassword }),
});
if (oldLogin.ok) throw new Error("Old password remained valid after recovery.");
console.log("Recovery email delivered, link verified, password changed, new password accepted and old password rejected.");
