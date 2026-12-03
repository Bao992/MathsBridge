// @vitest-environment jsdom
import { fireEvent, render, screen, waitFor, within } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { App } from "../../src/app/App";
import { getSession } from "../../src/app/auth";
import { BrowserRouter, useLocation } from "../../src/app/Router";
import { CaregiverPage, EmailConfirmationPage, ForgotPasswordPage, LoginPage, SignUpPage } from "../../src/pages/AccountPages";

function PathProbe() {
  const { pathname } = useLocation();
  return <output aria-label="Current path">{pathname}</output>;
}

function configureAuth() {
  vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
  vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
}

function seedCaregiverSession() {
  sessionStorage.setItem("mathsbridge-caregiver-session-v1", JSON.stringify({
    access_token: "caregiver-access-token",
    refresh_token: "caregiver-refresh-token",
    expires_at: Math.floor(Date.now() / 1000) + 3600,
    user: { id: "caregiver-1", email: "caregiver@example.test" },
  }));
}

describe("Phase 3 caregiver authentication acceptance", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
    sessionStorage.clear();
    window.history.replaceState({}, "", "/");
  });

  it("completes the browser journey from caregiver signup through learner device pairing", async () => {
    configureAuth();
    window.history.replaceState({}, "", "/sign-up");
    const actions: string[] = [];
    vi.stubGlobal("fetch", vi.fn(async (url: RequestInfo | URL, init?: RequestInit) => {
      const target = String(url);
      if (target.includes("/auth/v1/signup")) {
        return new Response(JSON.stringify({ user: { id: "caregiver-1", email: "caregiver@example.test" } }), {
          status: 200, headers: { "Content-Type": "application/json" },
        });
      }
      if (target.includes("/auth/v1/user")) {
        return new Response(JSON.stringify({ id: "caregiver-1", email: "caregiver@example.test" }), {
          status: 200, headers: { "Content-Type": "application/json" },
        });
      }
      if (target.includes("/rest/v1/rpc/mb_accept_privacy_notice")) {
        return new Response("{}", { status: 200 });
      }
      if (target.includes("/functions/v1/learner-api")) {
        const payload = JSON.parse(String(init?.body ?? "{}")) as Record<string, unknown>;
        const action = String(payload.action ?? "");
        actions.push(action);
        const data: Record<string, unknown> = {
          "caregiver.consentStatus": { accepted: false },
          "caregiver.learners": { learners: [] },
          "caregiver.progress": { learners: [] },
          "caregiver.topicProgress": { topics: [] },
          "caregiver.homeActivities": { activities: [] },
          "caregiver.createLearner": {
            pairingId: "pairing-1",
            learnerId: "learner-1",
            pairingCode: "ABCD1234",
            expiresAt: "2026-12-03T12:00:00.000Z",
          },
          "learner.redeemPairing": {
            learner: { id: "learner-1", display_name: "Lerato", grade: 5 },
            sessionToken: "l".repeat(64),
            expiresAt: "2026-12-03T12:00:00.000Z",
          },
          "learner.topics": { topics: [] },
          "learner.progress": { topics: [] },
          "learner.homeActivities": { activities: [] },
        };
        return new Response(JSON.stringify(data[action] ?? {}), {
          status: 200, headers: { "Content-Type": "application/json" },
        });
      }
      throw new Error("Unexpected request: " + target);
    }));

    render(<App />);

    fireEvent.change(screen.getByLabelText("Full name"), { target: { value: "Test caregiver" } });
    fireEvent.change(screen.getByLabelText("Email address"), { target: { value: "caregiver@example.test" } });
    fireEvent.change(screen.getByLabelText("Password"), { target: { value: "Correct-Horse-Battery9!" } });
    fireEvent.change(screen.getByLabelText("Confirm password"), { target: { value: "Correct-Horse-Battery9!" } });
    fireEvent.click(screen.getByLabelText("I am 18 or older and the parent or legal guardian responsible for this learner."));
    fireEvent.click(screen.getByLabelText("I have read the Privacy Notice."));
    fireEvent.click(screen.getByLabelText("I explicitly accept this Privacy Notice on behalf of my caregiver account."));
    fireEvent.click(screen.getByRole("button", { name: "Create caregiver account" }));
    expect(await screen.findByRole("heading", { name: "Check your email" })).toBeTruthy();

    window.history.replaceState({}, "", "/auth/callback#access_token=signup-access&refresh_token=signup-refresh&expires_in=3600&type=signup");
    fireEvent(window, new PopStateEvent("popstate"));
    expect(await screen.findByRole("heading", { name: "Privacy Notice acceptance required" })).toBeTruthy();

    fireEvent.click(screen.getByLabelText("I am 18 or older and the parent or legal guardian responsible for this learner."));
    fireEvent.click(screen.getByRole("button", { name: "I have read and accept the Privacy Notice" }));
    expect(await screen.findByRole("heading", { name: "Add a learner" })).toBeTruthy();

    fireEvent.change(screen.getByLabelText("Learner display name"), { target: { value: "Lerato" } });
    fireEvent.change(screen.getByLabelText("Grade"), { target: { value: "5" } });
    fireEvent.click(screen.getByRole("button", { name: "Create learner & pairing code" }));
    expect(await screen.findByRole("heading", { name: "Pairing code created" })).toBeTruthy();
    expect(screen.getByText("ABCD1234")).toBeTruthy();

    window.history.pushState({}, "", "/learner");
    fireEvent(window, new PopStateEvent("popstate"));
    fireEvent.change(screen.getByLabelText("Pairing ID"), { target: { value: "pairing-1" } });
    fireEvent.change(screen.getByLabelText("8-character pairing code"), { target: { value: "ABCD1234" } });
    fireEvent.change(screen.getByLabelText("Create a 4-digit PIN"), { target: { value: "1234" } });
    fireEvent.click(screen.getByRole("button", { name: "Pair learner device" }));

    expect(await screen.findByRole("heading", { name: "Dumela, Lerato!" })).toBeTruthy();
    expect(sessionStorage.getItem("mathsbridge-learner-session")).toBe("l".repeat(64));
    expect(actions).toContain("caregiver.createLearner");
    expect(actions).toContain("learner.redeemPairing");
  });

  it("shows each linked learner's latest topic and last activity with a primary learner sign-in action", async () => {
    configureAuth();
    seedCaregiverSession();
    vi.stubGlobal("fetch", vi.fn(async (url: RequestInfo | URL, init?: RequestInit) => {
      if (String(url).includes("/functions/v1/learner-api")) {
        const payload = JSON.parse(String(init?.body ?? "{}")) as { action?: string };
        const data: Record<string, unknown> = {
          "caregiver.consentStatus": { accepted: true },
          "caregiver.learners": { learners: [{ learner_id: "learner-42", display_name: "Lerato", grade: 5 }] },
          "caregiver.progress": { learners: [{
            learner_id: "learner-42", display_name: "Lerato", grade: 5,
            total_attempts: 8, correct_attempts: 6, accuracy_percent: 75,
            last_activity: "2026-12-01T10:30:00.000Z",
          }] },
          "caregiver.topicProgress": { topics: [{
            learner_id: "learner-42", topic_id: "topic-1", topic_title: "Fractions",
            total_attempts: 4, correct_attempts: 3, accuracy_percent: 75,
            topic_status: "In progress", last_attempt_at: "2026-12-01T10:30:00.000Z",
          }] },
          "caregiver.homeActivities": { activities: [] },
        };
        return new Response(JSON.stringify(data[payload.action ?? ""] ?? {}), {
          status: 200, headers: { "Content-Type": "application/json" },
        });
      }
      return new Response("{}", { status: 200 });
    }));

    window.history.replaceState({}, "", "/caregiver");
    render(<App />);

    expect(await screen.findByText("Last topic")).toBeTruthy();
    const linkedLearnerSection = screen.getByRole("heading", { name: "Linked learners" }).closest("section");
    expect(linkedLearnerSection).toBeTruthy();
    const card = within(linkedLearnerSection as HTMLElement);
    expect(card.getByText("Fractions")).toBeTruthy();
    expect(card.getByText("Last activity")).toBeTruthy();
    expect(card.getByText("Practice accuracy")).toBeTruthy();
    const learnerCard = card.getByText("Open learner sign-in").closest("article");
    expect(learnerCard).toBeTruthy();
    expect(within(learnerCard as HTMLElement).getByRole("button", { name: "Open learner sign-in" })).toBeTruthy();
    expect(within(learnerCard as HTMLElement).getByText("Manage learner access")).toBeTruthy();
  });

  it("opens the selected learner sign-in with the learner profile prefilled and still requires a PIN", async () => {
    configureAuth();
    seedCaregiverSession();
    vi.stubGlobal("fetch", vi.fn(async (url: RequestInfo | URL, init?: RequestInit) => {
      if (String(url).includes("/functions/v1/learner-api")) {
        const payload = JSON.parse(String(init?.body ?? "{}")) as { action?: string };
        const data: Record<string, unknown> = {
          "caregiver.consentStatus": { accepted: true },
          "caregiver.learners": { learners: [{ learner_id: "learner-42", display_name: "Lerato", grade: 5 }] },
          "caregiver.progress": { learners: [] },
          "caregiver.topicProgress": { topics: [] },
          "caregiver.homeActivities": { activities: [] },
        };
        return new Response(JSON.stringify(data[payload.action ?? ""] ?? {}), {
          status: 200, headers: { "Content-Type": "application/json" },
        });
      }
      return new Response("{}", { status: 200 });
    }));

    window.history.replaceState({}, "", "/caregiver");
    render(<App />);
    fireEvent.click(await screen.findByRole("button", { name: "Open learner sign-in" }));

    await waitFor(() => expect(window.location.pathname).toBe("/learner"));
    const learnerId = screen.getByLabelText("Learner profile ID") as HTMLInputElement;
    expect(learnerId.value).toBe("learner-42");
    expect(screen.getByLabelText("4-digit PIN")).toBeTruthy();
    expect(screen.queryByRole("button", { name: "Pair learner device" })).toBeNull();
    expect(screen.getByRole("button", { name: "Log in as learner" })).toBeTruthy();
  });

  it("T-US2-1 signs in a caregiver and stores the verified session", async () => {
    configureAuth();
    const fetchMock = vi.fn(async () => new Response(JSON.stringify({
      access_token: "caregiver-access-token",
      refresh_token: "caregiver-refresh-token",
      expires_in: 3600,
      user: { id: "caregiver-1", email: "caregiver@example.test" },
    }), { status: 200, headers: { "Content-Type": "application/json" } }));
    vi.stubGlobal("fetch", fetchMock);

    render(<BrowserRouter><LoginPage /><PathProbe /></BrowserRouter>);
    fireEvent.change(screen.getByLabelText("Email address"), { target: { value: "caregiver@example.test" } });
    fireEvent.change(screen.getByLabelText("Password"), { target: { value: "correct-password" } });
    fireEvent.click(screen.getByRole("button", { name: "Log in" }));

    await waitFor(() => expect(window.location.pathname).toBe("/caregiver"));
    expect(getSession()?.user.id).toBe("caregiver-1");
    expect(fetchMock).toHaveBeenCalledWith(
      expect.stringContaining("/auth/v1/token?grant_type=password"),
      expect.objectContaining({ method: "POST" }),
    );
  });

  it("records guardian consent before mounting the caregiver dashboard after immediate signup", async () => {
    configureAuth();
    const requestOrder: string[] = [];
    vi.stubGlobal("fetch", vi.fn(async (url: RequestInfo | URL, init?: RequestInit) => {
      const target = String(url);
      if (target.includes("/auth/v1/signup")) {
        requestOrder.push("signup");
        return new Response(JSON.stringify({
          access_token: "signup-access-token",
          refresh_token: "signup-refresh-token",
          expires_in: 3600,
          user: { id: "caregiver-1", email: "caregiver@example.test" },
        }), { status: 200, headers: { "Content-Type": "application/json" } });
      }
      if (target.includes("/rest/v1/rpc/mb_accept_privacy_notice")) {
        requestOrder.push("consent");
        return new Response("{}", { status: 200 });
      }
      if (target.includes("/functions/v1/learner-api")) {
        const body = JSON.parse(String(init?.body ?? "{}")) as { action?: string };
        const action = body.action ?? "";
        if (action === "caregiver.consentStatus") requestOrder.push("consent-status");
        const data: Record<string, unknown> = {
          "caregiver.consentStatus": { accepted: true },
          "caregiver.learners": { learners: [] },
          "caregiver.progress": { learners: [] },
          "caregiver.topicProgress": { topics: [] },
          "caregiver.homeActivities": { activities: [] },
        };
        return new Response(JSON.stringify(data[action] ?? {}), {
          status: 200, headers: { "Content-Type": "application/json" },
        });
      }
      throw new Error("Unexpected request: " + target);
    }));

    window.history.replaceState({}, "", "/sign-up");
    render(<App />);
    fireEvent.change(screen.getByLabelText("Full name"), { target: { value: "Test caregiver" } });
    fireEvent.change(screen.getByLabelText("Email address"), { target: { value: "caregiver@example.test" } });
    fireEvent.change(screen.getByLabelText("Password"), { target: { value: "Correct-Horse-Battery9!" } });
    fireEvent.change(screen.getByLabelText("Confirm password"), { target: { value: "Correct-Horse-Battery9!" } });
    fireEvent.click(screen.getByLabelText("I am 18 or older and the parent or legal guardian responsible for this learner."));
    fireEvent.click(screen.getByLabelText("I have read the Privacy Notice."));
    fireEvent.click(screen.getByLabelText("I explicitly accept this Privacy Notice on behalf of my caregiver account."));
    fireEvent.click(screen.getByRole("button", { name: "Create caregiver account" }));

    await waitFor(() => expect(window.location.pathname).toBe("/caregiver"));
    expect(requestOrder.slice(0, 2)).toEqual(["signup", "consent"]);
    await waitFor(() => expect(requestOrder).toContain("consent-status"));
    expect(await screen.findByRole("heading", { name: "Add a learner" })).toBeTruthy();
    expect(screen.queryByRole("heading", { name: "Privacy Notice acceptance required" })).toBeNull();
  });

  it("T-US1-2 shows a generic signup error without exposing provider account details", async () => {
    configureAuth();
    vi.stubGlobal("fetch", vi.fn(async () => new Response(JSON.stringify({
      msg: "User already registered",
    }), { status: 400, headers: { "Content-Type": "application/json" } })));

    render(<BrowserRouter><SignUpPage /></BrowserRouter>);
    fireEvent.change(screen.getByLabelText("Full name"), { target: { value: "Test caregiver" } });
    fireEvent.change(screen.getByLabelText("Email address"), { target: { value: "caregiver@example.test" } });
    fireEvent.change(screen.getByLabelText("Password"), { target: { value: "Correct-Horse-Battery9!" } });
    fireEvent.change(screen.getByLabelText("Confirm password"), { target: { value: "Correct-Horse-Battery9!" } });
    fireEvent.click(screen.getByLabelText("I am 18 or older and the parent or legal guardian responsible for this learner."));
    fireEvent.click(screen.getByLabelText("I have read the Privacy Notice."));
    fireEvent.click(screen.getByLabelText("I explicitly accept this Privacy Notice on behalf of my caregiver account."));
    fireEvent.click(screen.getByRole("button", { name: "Create caregiver account" }));

    expect(await screen.findByText("We couldn’t create your account. Check your details or try signing in.")).toBeTruthy();
    expect(screen.queryByText("User already registered")).toBeNull();
  });

  it("T-AUTH-2 completes an email-change callback and returns to the caregiver dashboard", async () => {
    configureAuth();
    window.history.replaceState({}, "", "/auth/callback#access_token=email-change-access&refresh_token=email-change-refresh&expires_in=3600&type=email_change");
    vi.stubGlobal("fetch", vi.fn(async (url: RequestInfo | URL) => {
      const data = String(url).includes("/auth/v1/user")
        ? { id: "caregiver-1", email: "new-caregiver@example.test" }
        : { accepted: false };
      return new Response(JSON.stringify(data), { status: 200, headers: { "Content-Type": "application/json" } });
    }));

    render(<BrowserRouter><EmailConfirmationPage /><PathProbe /></BrowserRouter>);

    await waitFor(() => expect(screen.getByLabelText("Current path").textContent).toBe("/caregiver"));
    expect(getSession()?.user.email).toBe("new-caregiver@example.test");
    expect(window.location.hash).toBe("");
  });

  it("shows the secure email-change pending state after the first inbox confirms", async () => {
    configureAuth();
    window.history.replaceState({}, "", "/auth/callback#message=Confirmation+link+accepted.+Please+proceed+to+confirm+link+sent+to+the+other+email&sb=");
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);

    render(<BrowserRouter><EmailConfirmationPage /><PathProbe /></BrowserRouter>);

    expect(await screen.findByRole("heading", { name: "One confirmation received" })).toBeTruthy();
    expect(screen.getByRole("heading", { name: "Check your other inbox" })).toBeTruthy();
    expect(screen.getByText(/Your account email will remain unchanged until both confirmations are complete/)).toBeTruthy();
    expect(screen.getByLabelText("Current path").textContent).toBe("/auth/callback");
    expect(getSession()).toBeNull();
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("navigates from caregiver login to the dedicated forgot-password screen", async () => {
    window.history.replaceState({}, "", "/login");
    render(<App />);
    fireEvent.click(screen.getByRole("link", { name: "Forgot password?" }));
    expect(await screen.findByRole("heading", { name: "Forgot password?" })).toBeTruthy();
    expect(window.location.pathname).toBe("/forgot-password");
    expect(screen.getByRole("button", { name: "Send reset instructions" })).toBeTruthy();
    expect(screen.getByRole("link", { name: "← Back to log in" })).toBeTruthy();
  });

  it("T-US2-2 shows a generic login error and retains the email after invalid credentials", async () => {
    configureAuth();
    vi.stubGlobal("fetch", vi.fn(async () => new Response(JSON.stringify({
      error_description: "Invalid login credentials",
    }), { status: 400, headers: { "Content-Type": "application/json" } })));

    render(<BrowserRouter><LoginPage /></BrowserRouter>);
    const email = screen.getByLabelText("Email address") as HTMLInputElement;
    fireEvent.change(email, { target: { value: "caregiver@example.test" } });
    fireEvent.change(screen.getByLabelText("Password"), { target: { value: "wrong-password" } });
    fireEvent.click(screen.getByRole("button", { name: "Log in" }));

    expect(await screen.findByText("Email or password is incorrect.")).toBeTruthy();
    expect(email.value).toBe("caregiver@example.test");
    expect(getSession()).toBeNull();
  });

  it("T-AUTH-1 requests password recovery on the dedicated screen without disclosing whether an account exists", async () => {
    configureAuth();
    const fetchMock = vi.fn(async () => new Response("{}", {
      status: 200,
      headers: { "Content-Type": "application/json" },
    }));
    vi.stubGlobal("fetch", fetchMock);

    render(<BrowserRouter><ForgotPasswordPage /></BrowserRouter>);
    fireEvent.change(screen.getByLabelText("Email address"), { target: { value: "caregiver@example.test" } });
    fireEvent.click(screen.getByRole("button", { name: "Send reset instructions" }));

    expect(await screen.findByRole("status")).toBeTruthy();
    expect(screen.getByText("If an account exists for this email, a secure single-use recovery link has been sent.")).toBeTruthy();
    expect(fetchMock).toHaveBeenCalledWith(
      expect.stringContaining("/auth/v1/recover?redirect_to="),
      expect.objectContaining({ method: "POST", body: JSON.stringify({ email: "caregiver@example.test" }) }),
    );
  });

  it("keeps keyboard focus inside the logout dialog and restores it when Escape cancels", async () => {
    configureAuth();
    seedCaregiverSession();
    vi.stubGlobal("fetch", vi.fn(async (_url: RequestInfo | URL, init?: RequestInit) => {
      const payload=JSON.parse(String(init?.body??"{}")) as { action?: string };
      const data=payload.action==="caregiver.consentStatus" ? { accepted:true }
        : payload.action==="caregiver.learners" ? { learners:[] }
        : payload.action==="caregiver.progress" ? { learners:[] }
        : payload.action==="caregiver.topicProgress" ? { topics:[] }
        : payload.action==="caregiver.homeActivities" ? { activities:[] } : {};
      return new Response(JSON.stringify(data), { status:200, headers:{ "Content-Type":"application/json" } });
    }));

    render(<BrowserRouter><CaregiverPage /></BrowserRouter>);
    const trigger=await screen.findByRole("button", { name: "Log out" });
    trigger.focus();
    fireEvent.click(trigger);
    const dialog=screen.getByRole("dialog", { name: "Log out?" });
    const cancel=within(dialog).getByRole("button", { name: "Cancel" });
    const confirm=within(dialog).getByRole("button", { name: "Log out" });
    expect(document.activeElement).toBe(cancel);

    // Forward and reverse Tab navigation must wrap at both dialog boundaries.
    confirm.focus();
    fireEvent.keyDown(document, { key: "Tab" });
    expect(document.activeElement).toBe(cancel);
    fireEvent.keyDown(document, { key: "Tab", shiftKey: true });
    expect(document.activeElement).toBe(confirm);
    fireEvent.keyDown(document, { key: "Escape" });
    expect(screen.queryByRole("dialog")).toBeNull();
    expect(document.activeElement).toBe(trigger);
  });

  it("T-M1-1 allows a caregiver to cancel logout and remain signed in", async () => {
    configureAuth();
    seedCaregiverSession();
    vi.stubGlobal("fetch", vi.fn(async () => new Response(JSON.stringify({ accepted: false }), {
      status: 200,
      headers: { "Content-Type": "application/json" },
    })));

    render(<BrowserRouter><CaregiverPage /></BrowserRouter>);
    fireEvent.click(await screen.findByRole("button", { name: "Log out" }));
    expect(screen.getByRole("dialog")).toBeTruthy();
    fireEvent.click(screen.getByRole("button", { name: "Cancel" }));

    expect(screen.queryByRole("dialog")).toBeNull();
    expect(getSession()?.user.id).toBe("caregiver-1");
  });

  it("T-M1-2 confirms logout, clears the caregiver session and returns to the welcome route", async () => {
    configureAuth();
    seedCaregiverSession();
    const requests: Array<{ url: string; method: string }> = [];
    vi.stubGlobal("fetch", vi.fn(async (url: RequestInfo | URL, init?: RequestInit) => {
      requests.push({ url: String(url), method: init?.method ?? "GET" });
      return new Response(JSON.stringify({ accepted: false }), {
        status: 200,
        headers: { "Content-Type": "application/json" },
      });
    }));

    render(<BrowserRouter><CaregiverPage /><PathProbe /></BrowserRouter>);
    fireEvent.click(await screen.findByRole("button", { name: "Log out" }));
    fireEvent.click(within(screen.getByRole("dialog")).getByRole("button", { name: "Log out" }));

    await waitFor(() => expect(screen.getByLabelText("Current path").textContent).toBe("/"));
    expect(getSession()).toBeNull();
    expect(requests.some(request => request.url.endsWith("/auth/v1/logout") && request.method === "POST")).toBe(true);
  });

  it("T-NAV-1 redirects unauthenticated caregivers away from the protected dashboard", async () => {
    window.history.replaceState({}, "", "/caregiver");
    render(<App />);

    await waitFor(() => expect(window.location.pathname).toBe("/login"));
    expect(screen.getByRole("heading", { name: "Welcome back" })).toBeTruthy();
  });

  it("fails closed and offers retry when caregiver consent status cannot be verified", async () => {
    configureAuth();
    seedCaregiverSession();
    let consentChecks = 0;
    vi.stubGlobal("fetch", vi.fn(async (url: RequestInfo | URL, init?: RequestInit) => {
      if (!String(url).includes("/functions/v1/learner-api")) {
        throw new Error("Unexpected request: " + String(url));
      }
      const payload = JSON.parse(String(init?.body ?? "{}")) as { action?: string };
      if (payload.action === "caregiver.consentStatus") {
        consentChecks += 1;
        if (consentChecks === 1) {
          return new Response(JSON.stringify({ error: "Temporary service failure" }), {
            status: 503, headers: { "Content-Type": "application/json" },
          });
        }
        return new Response(JSON.stringify({ accepted: true }), {
          status: 200, headers: { "Content-Type": "application/json" },
        });
      }
      return new Response(JSON.stringify({ learners: [], topics: [], activities: [] }), {
        status: 200, headers: { "Content-Type": "application/json" },
      });
    }));

    render(<BrowserRouter><CaregiverPage /></BrowserRouter>);
    expect(await screen.findByRole("heading", { name: "Could not verify your account status" })).toBeTruthy();
    expect(screen.queryByRole("heading", { name: "Privacy Notice acceptance required" })).toBeNull();
    expect(screen.queryByRole("heading", { name: "Add a learner" })).toBeNull();

    fireEvent.click(screen.getByRole("button", { name: "Retry verification" }));
    expect(await screen.findByRole("heading", { name: "Add a learner" })).toBeTruthy();
    expect(consentChecks).toBe(2);
  });

  it("T-NAV-2 redirects unauthenticated users away from caregiver settings", async () => {
    window.history.replaceState({}, "", "/settings");
    render(<App />);

    await waitFor(() => expect(window.location.pathname).toBe("/login"));
    expect(screen.getByRole("heading", { name: "Welcome back" })).toBeTruthy();
  });

  it("updates caregiver overall and topic progress after a learner submits practice", async () => {
    configureAuth();
    const topicId = "11111111-1111-4111-8111-111111111111";
    const lessonId = "22222222-2222-4222-8222-222222222222";
    const questionId = "33333333-3333-4333-8333-333333333333";
    let attempts = 0;
    let correct = 0;
    sessionStorage.setItem("mathsbridge-learner-session", "l".repeat(64));
    sessionStorage.setItem("mathsbridge-learner-profile", JSON.stringify({ learner_id: "learner-42", display_name: "Lerato", grade: 5 }));
    vi.stubGlobal("fetch", vi.fn(async (url: RequestInfo | URL, init?: RequestInit) => {
      if (!String(url).includes("/functions/v1/learner-api")) return new Response("{}", { status: 200 });
      const body = JSON.parse(String(init?.body ?? "{}")) as Record<string, unknown>;
      const action = String(body.action ?? "");
      const json = (data: unknown) => new Response(JSON.stringify(data), { status: 200, headers: { "Content-Type": "application/json" } });
      if (action === "learner.topics") return json({ topics: [{ id: topicId, grade: 5, title: "Fractions", description: "Fractions", topic_order: 1 }] });
      if (action === "learner.progress") return json({ topics: [{ topic_id: topicId, topic_title: "Fractions", total_attempts: attempts, correct_attempts: correct, accuracy_percent: attempts ? correct / attempts * 100 : 0, topic_status: attempts ? "In progress" : "Not started", last_attempt_at: attempts ? "2026-12-03T10:30:00.000Z" : null }] });
      if (action === "learner.homeActivities" || action === "caregiver.homeActivities") return json({ activities: [] });
      if (action === "learner.lessons") return json({ lessons: [{ id: lessonId, topic_id: topicId, sepedi_explanation: "A fraction is part of a whole.", english_terms: "Fractions", worked_example: "One half is 1/2." }] });
      if (action === "learner.questions") return json({ questions: [{ id: questionId, lesson_id: lessonId, question_text: "Which fraction means one half?", options: ["1/2", "1/3"] }] });
      if (action === "learner.submitAnswer") { attempts++; if (body.selectedOption === "1/2") correct++; return json({ result: { attempt_id: "attempt-1", is_correct: body.selectedOption === "1/2", explanation: "One of two equal parts is one half." } }); }
      if (action === "caregiver.consentStatus") return json({ accepted: true });
      if (action === "caregiver.learners") return json({ learners: [{ learner_id: "learner-42", display_name: "Lerato", grade: 5, status: "Active" }] });
      if (action === "caregiver.progress") return json({ learners: [{ learner_id: "learner-42", display_name: "Lerato", grade: 5, total_attempts: attempts, correct_attempts: correct, accuracy_percent: attempts ? correct / attempts * 100 : 0, last_activity: attempts ? "2026-12-03T10:30:00.000Z" : null }] });
      if (action === "caregiver.topicProgress") return json({ topics: attempts ? [{ learner_id: "learner-42", topic_id: topicId, topic_title: "Fractions", total_attempts: attempts, correct_attempts: correct, accuracy_percent: correct / attempts * 100, topic_status: "In progress", last_attempt_at: "2026-12-03T10:30:00.000Z" }] : [] });
      return json({});
    }));

    window.history.replaceState({}, "", "/learner");
    const learnerView = render(<App />);
    expect(await screen.findByRole("heading", { name: "Dumela, Lerato!" })).toBeTruthy();
    fireEvent.click(await screen.findByRole("button", { name: /Fractions/ }));
    const lessonsSection = (await screen.findByRole("heading", { name: "Lessons • Dithuto" })).closest("section");
    expect(lessonsSection).toBeTruthy();
    fireEvent.click(within(lessonsSection as HTMLElement).getByRole("button", { name: /Fractions/ }));
    fireEvent.click(await screen.findByLabelText("1/2"));
    fireEvent.click(screen.getByRole("button", { name: "Check answer" }));
    expect((await screen.findByRole("status")).textContent).toContain("Correct. Well done!");
    await waitFor(() => expect(screen.getByText("1 correct")).toBeTruthy());
    expect(attempts).toBe(1);

    learnerView.unmount();
    sessionStorage.removeItem("mathsbridge-learner-session");
    sessionStorage.removeItem("mathsbridge-learner-profile");
    seedCaregiverSession();
    window.history.replaceState({}, "", "/caregiver");
    render(<App />);
    expect(await screen.findByText(/1 practice attempt/)).toBeTruthy();
    expect(screen.getAllByText("100.0%")).toHaveLength(2);
    const topicSection = screen.getByRole("heading", { name: "Progress by topic" }).closest("section");
    expect(topicSection).toBeTruthy();
    expect(within(topicSection as HTMLElement).getByText("1/1 correct")).toBeTruthy();
  });

});
