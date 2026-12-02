import { randomUUID } from "node:crypto";

const api = process.env.SUPABASE_URL || "http://127.0.0.1:54321";
const key = process.env.SUPABASE_ANON_KEY;
const mailpit = process.env.MAILPIT_URL || "http://127.0.0.1:54324";
if (!key) throw new Error("SUPABASE_ANON_KEY is required.");

const suffix = randomUUID();
const email = "mathsbridge-ci+" + suffix + "@example.test";
const oldEmail = "mathsbridge-ci-change-old+" + suffix + "@example.test";
const newEmail = "mathsbridge-ci-change-new+" + suffix + "@example.test";
const password = "Initial-" + randomUUID() + "-Aa9!";
const headers = { apikey: key, "Content-Type": "application/json" };

async function post(path, body, extraHeaders = {}) {
  const response = await fetch(api + "/auth/v1/" + path, {
    method: "POST", headers: { ...headers, ...extraHeaders }, body: JSON.stringify(body),
  });
  const data = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(path + ": HTTP " + response.status + " " + JSON.stringify(data));
  return data;
}

async function waitForMessage(subject, recipient, requiredText = null) {
  const deadline = Date.now() + 45_000;
  while (Date.now() < deadline) {
    const response = await fetch(mailpit + "/api/v1/messages");
    if (!response.ok) throw new Error("Mailpit returned HTTP " + response.status);
    const messages = (await response.json()).messages || [];
    for (const message of messages) {
      if (!(message.To || []).some((to) => to.Address?.toLowerCase() === recipient.toLowerCase())) continue;
      const detailResponse = await fetch(mailpit + "/api/v1/message/" + message.ID);
      if (!detailResponse.ok) continue;
      const detail = await detailResponse.json();
      const body = String(detail.Subject || "") + "\n" + String(detail.Text || "") + "\n" + String(detail.HTML || "");
      if (body.toLowerCase().includes(subject.toLowerCase()) && (!requiredText || body.toLowerCase().includes(requiredText.toLowerCase()))) return body;
    }
    await new Promise((resolve) => setTimeout(resolve, 500));
  }
  throw new Error("Timed out waiting for " + subject + " email to " + recipient);
}

function verificationUrl(message) {
  const urls = [...message.matchAll(/https?:\/\/[^\s"'<>]+/g)]
    .map((match) => match[0].replaceAll("&amp;", "&").replace(/[),]+$/, ""));
  const found = urls.find((url) => url.includes("/auth/v1/verify"));
  if (!found) throw new Error("Mailpit message did not contain a Supabase verification URL.");
  return found;
}

async function followVerification(message, expectedRedirect) {
  const response = await fetch(verificationUrl(message), { redirect: "manual" });
  if (![301, 302, 303, 307, 308].includes(response.status)) {
    throw new Error("Verification returned HTTP " + response.status + ", expected redirect.");
  }
  const location = response.headers.get("location");
  if (!location) throw new Error("Verification response omitted redirect location.");
  const callback = new URL(location, api);
  if (expectedRedirect) {
    const expected = new URL(expectedRedirect);
    if (callback.origin !== expected.origin || callback.pathname !== expected.pathname) {
      throw new Error("Verification redirected to an unexpected origin or path.");
    }
  }
  return callback;
}

async function verifySignup(recipient) {
  const result = await post("signup?redirect_to=http%3A%2F%2Flocalhost%3A5173%2Fauth%2Fcallback", {
    email: recipient, password, data: { full_name: "MathsBridge CI Guardian" },
  });
  if (result.access_token) throw new Error("Signup unexpectedly bypassed email confirmation.");
  const callback = await followVerification(await waitForMessage("confirm", recipient), "http://localhost:5173/auth/callback");
  const params = new URLSearchParams(callback.hash.slice(1));
  if (params.get("type") !== "signup" || !params.get("access_token") || !params.get("refresh_token")) {
    throw new Error("Signup confirmation did not produce the expected authenticated callback.");
  }
  const accessToken = params.get("access_token");
  const userResponse = await fetch(api + "/auth/v1/user", {
    headers: { apikey: key, Authorization: "Bearer " + accessToken },
  });
  if (!userResponse.ok) throw new Error("Verified user lookup failed: HTTP " + userResponse.status);
  const user = await userResponse.json();
  if (user.email?.toLowerCase() !== recipient.toLowerCase()) throw new Error("Verified account email mismatch.");
  return accessToken;
}

console.log("Testing caregiver signup confirmation and password recovery.");
await verifySignup(email);
await post("recover?redirect_to=http%3A%2F%2Flocalhost%3A5173%2Freset-password", { email });
const recoveryCallback = await followVerification(await waitForMessage("reset", email), "http://localhost:5173/reset-password");
const recoveryToken = new URLSearchParams(recoveryCallback.hash.slice(1)).get("access_token");
if (!recoveryToken) throw new Error("Recovery callback omitted the access token.");
const newPassword = "Updated-" + randomUUID() + "-Bb8!";
const update = await fetch(api + "/auth/v1/user", {
  method: "PUT",
  headers: { ...headers, Authorization: "Bearer " + recoveryToken },
  body: JSON.stringify({ password: newPassword }),
});
if (!update.ok) throw new Error("Password update failed: HTTP " + update.status);
const login = await post("token?grant_type=password", { email, password: newPassword });
if (!login.access_token) throw new Error("Updated password did not authenticate.");
const oldLogin = await fetch(api + "/auth/v1/token?grant_type=password", {
  method: "POST", headers, body: JSON.stringify({ email, password }),
});
if (oldLogin.ok) throw new Error("Old password remained valid after recovery.");
console.log("Signup confirmation and password recovery email lifecycle passed.");

console.log("Testing secure email change with confirmations sent to both addresses.");
const changeAccessToken = await verifySignup(oldEmail);
const redirectTo = encodeURIComponent("http://localhost:5173/auth/callback");
const changeResponse = await fetch(api + "/auth/v1/user?redirect_to=" + redirectTo, {
  method: "PUT",
  headers: { ...headers, Authorization: "Bearer " + changeAccessToken },
  body: JSON.stringify({ email: newEmail }),
});
const changeResult = await changeResponse.json().catch(() => ({}));
if (!changeResponse.ok) throw new Error("Email change request failed: HTTP " + changeResponse.status + " " + JSON.stringify(changeResult));

const oldConfirmation = await waitForMessage("confirm", oldEmail, newEmail);
const newConfirmation = await waitForMessage("confirm", newEmail, newEmail);
const oldCallback = await followVerification(oldConfirmation, "http://localhost:5173/auth/callback");
const newCallback = await followVerification(newConfirmation, "http://localhost:5173/auth/callback");

const currentUserResponse = await fetch(api + "/auth/v1/user", {
  headers: { apikey: key, Authorization: "Bearer " + changeAccessToken },
});
if (!currentUserResponse.ok) throw new Error("Could not inspect caregiver after email confirmations: HTTP " + currentUserResponse.status);
const currentUser = await currentUserResponse.json();
if (currentUser.email?.toLowerCase() !== newEmail.toLowerCase()) {
  throw new Error("Secure email change did not complete after both confirmations. Current email: " + currentUser.email);
}
console.log("Secure email change passed: both old/new inboxes received confirmation messages, both links were accepted, and Auth now reports the new email.");
// Never print callback URLs: Supabase may place temporary access tokens in the URL fragment.
for (const [label, callback] of [["old-email", oldCallback], ["new-email", newCallback]]) {
  const callbackType = new URLSearchParams(callback.hash.slice(1)).get("type") || "none";
  console.log("Observed " + label + " callback at " + callback.origin + callback.pathname + " (type=" + callbackType + "; token values redacted).");
}
