// @vitest-environment jsdom
import { afterEach, describe, expect, it, vi } from "vitest";
import {
  completeEmailConfirmation,
  getSession,
  learnerApi,
  requestCaregiverEmailChange,
  requestPasswordReset,
  saveSession,
  signIn,
  signOut,
  signUp,
  updatePasswordFromRecovery,
  type AuthSession,
} from "../../src/app/auth";

const session: AuthSession = {
  access_token: "caregiver-access",
  refresh_token: "caregiver-refresh",
  expires_at: Math.floor(Date.now() / 1000) + 3600,
  user: { id: "caregiver-1", email: "guardian@example.test" },
};

describe("caregiver authentication lifecycle", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
    sessionStorage.clear();
    window.history.replaceState({}, "", "/");
  });

  function configure() {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
  }

  it("creates an account without trusting or sending consent in signup metadata", async () => {
    configure();
    const fetchMock = vi.fn(async () => new Response(JSON.stringify({
      user: { id: "caregiver-1", email: "guardian@example.test" },
    }), { status: 200, headers: { "Content-Type": "application/json" } }));
    vi.stubGlobal("fetch", fetchMock);

    await expect(signUp("guardian@example.test", "long-enough-password", "Guardian Name"))
      .resolves.toEqual({ signedIn: false });

    const [url, init] = fetchMock.mock.calls[0] as unknown as [string, RequestInit];
    expect(url).toContain("/auth/v1/signup");
    const body = JSON.parse(String(init.body));
    expect(body.data).toEqual({ full_name: "Guardian Name" });
    expect(JSON.stringify(body)).not.toContain("consent");
    expect(getSession()).toBeNull();
  });

  it("sends signup confirmation to the application callback route", async () => {
    configure();
    const fetchMock = vi.fn(async () => new Response(JSON.stringify({
      user: { id: "caregiver-1", email: "guardian@example.test" },
    }), { status: 200, headers: { "Content-Type": "application/json" } }));
    vi.stubGlobal("fetch", fetchMock);
    await signUp("guardian@example.test", "long-enough-password", "Guardian Name");
    const [url] = fetchMock.mock.calls[0] as unknown as [string, RequestInit];
    expect(decodeURIComponent(url)).toContain(`${window.location.origin}/auth/callback`);
  });

  it("verifies the signup callback, stores the authenticated session and removes tokens from the URL", async () => {
    configure();
    const fetchMock = vi.fn(async () => new Response(JSON.stringify({
      id: "caregiver-1", email: "guardian@example.test",
    }), { status: 200, headers: { "Content-Type": "application/json" } }));
    vi.stubGlobal("fetch", fetchMock);
    window.history.replaceState({}, "", "/auth/callback#access_token=confirmed-access&refresh_token=confirmed-refresh&expires_in=3600&type=signup");

    await completeEmailConfirmation();

    expect(fetchMock).toHaveBeenCalledWith(
      "https://mathsbridge-test.supabase.co/auth/v1/user",
      expect.objectContaining({ method: "GET", headers: expect.objectContaining({ Authorization: "Bearer confirmed-access" }) }),
    );
    expect(getSession()).toMatchObject({
      access_token: "confirmed-access",
      refresh_token: "confirmed-refresh",
      user: { id: "caregiver-1", email: "guardian@example.test" },
    });
    expect(window.location.hash).toBe("");
  });

  it("treats the first secure email-change confirmation as pending and does not create a session", async () => {
    configure();
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);
    window.history.replaceState({}, "", "/auth/callback#message=Confirmation+link+accepted.+Please+proceed+to+confirm+link+sent+to+the+other+email&sb=");
    
    await expect(completeEmailConfirmation()).resolves.toBe("email_change_pending");
    expect(fetchMock).not.toHaveBeenCalled();
    expect(getSession()).toBeNull();
    expect(window.location.hash).toBe("");
  });

  it("accepts a verified email-change callback and refreshes the caregiver identity", async () => {
    configure();
    const fetchMock = vi.fn(async () => new Response(JSON.stringify({
      id: "caregiver-1", email: "new-guardian@example.test",
    }), { status: 200, headers: { "Content-Type": "application/json" } }));
    vi.stubGlobal("fetch", fetchMock);
    window.history.replaceState({}, "", "/auth/callback#access_token=email-change-access&refresh_token=email-change-refresh&expires_in=3600&type=email_change");

    await completeEmailConfirmation();

    expect(getSession()).toMatchObject({
      access_token: "email-change-access",
      refresh_token: "email-change-refresh",
      user: { id: "caregiver-1", email: "new-guardian@example.test" },
    });
    expect(window.location.hash).toBe("");
  });

  it("sends email-change requests back to the application confirmation route", async () => {
    configure();
    saveSession(session);
    const fetchMock = vi.fn(async () => new Response("{}", {
      status: 200, headers: { "Content-Type": "application/json" },
    }));
    vi.stubGlobal("fetch", fetchMock);

    await requestCaregiverEmailChange("new-guardian@example.test");

    const [url, init] = fetchMock.mock.calls[0] as unknown as [string, RequestInit];
    expect(decodeURIComponent(url)).toContain("/auth/v1/user?redirect_to=");
    expect(decodeURIComponent(url)).toContain(`${window.location.origin}/auth/callback`);
    expect(init.method).toBe("PUT");
    expect(init.headers).toMatchObject({ Authorization: "Bearer caregiver-access" });
  });

  it("rejects callback links that are not signup confirmations", async () => {
    configure();
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);
    window.location.hash = "#access_token=access&refresh_token=refresh&type=recovery";
    await expect(completeEmailConfirmation()).rejects.toThrow("This email confirmation link is invalid or has expired.");
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("stores a session only after successful password sign-in", async () => {
    configure();
    vi.stubGlobal("fetch", vi.fn(async () => new Response(JSON.stringify(session), {
      status: 200, headers: { "Content-Type": "application/json" },
    })));

    await signIn("guardian@example.test", "correct-password");
    expect(getSession()?.access_token).toBe("caregiver-access");
    expect(getSession()?.user.id).toBe("caregiver-1");
  });

  it("calculates an absolute expiry when password sign-in returns expires_in only", async () => {
    configure();
    const fetchMock = vi.fn(async () => new Response(JSON.stringify({
      access_token: "short-lived-access",
      refresh_token: "refresh-for-short-lived-access",
      expires_in: 1800,
      user: { id: "caregiver-1", email: "guardian@example.test" },
    }), { status: 200, headers: { "Content-Type": "application/json" } }));
    vi.stubGlobal("fetch", fetchMock);

    const before = Math.floor(Date.now() / 1000);
    await signIn("guardian@example.test", "correct-password");
    const after = Math.floor(Date.now() / 1000);

    expect(getSession()?.expires_at).toBeGreaterThanOrEqual(before + 1800);
    expect(getSession()?.expires_at).toBeLessThanOrEqual(after + 1800);
  });

  it("does not retain a session after a failed refresh", async () => {
    configure();
    saveSession({ ...session, expires_at: Math.floor(Date.now() / 1000) - 60 });
    vi.stubGlobal("fetch", vi.fn(async () => new Response(
      JSON.stringify({ error_description: "Invalid refresh token" }),
      { status: 400, headers: { "Content-Type": "application/json" } },
    )));

    await expect(learnerApi({ action: "caregiver.learners" }))
      .rejects.toThrow("Your caregiver session expired. Please log in again.");
    expect(getSession()).toBeNull();
  });

  it("requests password recovery with the exact app reset route", async () => {
    configure();
    const fetchMock = vi.fn(async () => new Response("{}", { status: 200 }));
    vi.stubGlobal("fetch", fetchMock);
    window.history.replaceState({}, "", "/login");

    await requestPasswordReset(" guardian@example.test ");

    const [url, init] = fetchMock.mock.calls[0] as unknown as [string, RequestInit];
    expect(url).toContain("/auth/v1/recover?redirect_to=");
    expect(decodeURIComponent(url)).toContain(`${window.location.origin}/reset-password`);
    expect(JSON.parse(String(init.body))).toEqual({ email: "guardian@example.test" });
  });

  it("rejects malformed or expired recovery links without making a password request", async () => {
    configure();
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);
    window.location.hash = "#access_token=not-a-recovery-token&type=signup";

    await expect(updatePasswordFromRecovery("a-secure-new-password"))
      .rejects.toThrow("This password-reset link is invalid or has expired. Request a new one.");
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("updates the password with the recovery token and removes it from browser history", async () => {
    configure();
    const fetchMock = vi.fn(async () => new Response("{}", { status: 200 }));
    vi.stubGlobal("fetch", fetchMock);
    window.history.replaceState({}, "", "/reset-password#access_token=recovery-secret&type=recovery");

    await updatePasswordFromRecovery("a-secure-new-password");

    expect(fetchMock).toHaveBeenCalledWith(
      "https://mathsbridge-test.supabase.co/auth/v1/user",
      expect.objectContaining({
        method: "PUT",
        headers: expect.objectContaining({ Authorization: "Bearer recovery-secret" }),
        body: JSON.stringify({ password: "a-secure-new-password" }),
      }),
    );
    expect(window.location.hash).toBe("");
    expect(window.location.pathname).toBe("/reset-password");
  });

  it("clears the local session even when the remote logout request fails", async () => {
    configure();
    saveSession(session);
    vi.stubGlobal("fetch", vi.fn(async () => { throw new Error("network unavailable"); }));

    await signOut();
    expect(getSession()).toBeNull();
  });

  it("never sends caregiver credentials with learner actions", async () => {
    configure();
    saveSession(session);
    sessionStorage.setItem("mathsbridge-learner-session", "learner-scoped-token");
    let requestInit: RequestInit | undefined;
    vi.stubGlobal("fetch", vi.fn(async (_url: RequestInfo | URL, init?: RequestInit) => {
      requestInit = init;
      return new Response(JSON.stringify({ learner: { id: "learner-1" } }), {
        status: 200, headers: { "Content-Type": "application/json" },
      });
    }));

    await learnerApi({ action: "learner.me" });

    const headers = requestInit?.headers as Record<string, string>;
    expect(headers.Authorization).toBeUndefined();
    expect(headers["X-Learner-Session"]).toBe("learner-scoped-token");
  });
});
