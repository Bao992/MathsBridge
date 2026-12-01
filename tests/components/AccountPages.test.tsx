// @vitest-environment jsdom
import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { BrowserRouter } from "../../src/app/Router";
import { CaregiverPage, LearnerAccessPage, LoginPage, SignUpPage } from "../../src/pages/AccountPages";

describe("Account access screens", () => {
  it("shows the caregiver signup form and explicit notice acceptance", () => {
    render(<BrowserRouter><SignUpPage /></BrowserRouter>);
    expect(screen.getByRole("heading", { name: "Create your caregiver account" })).toBeTruthy();
    expect(screen.getByLabelText("Full name")).toBeTruthy();
    expect(screen.getByLabelText("Email address")).toBeTruthy();
    expect(screen.getByLabelText("Confirm password")).toBeTruthy();
    expect(screen.getByLabelText("I am 18 or older and the parent or legal guardian responsible for this learner.")).toBeTruthy();
    expect(screen.getByText("mathsbridge-privacy-notice-v1")).toBeTruthy();
    expect(screen.getByLabelText("I have read the Privacy Notice.")).toBeTruthy();
    expect(screen.getByLabelText("I explicitly accept this Privacy Notice on behalf of my caregiver account.")).toBeTruthy();
  });

  it("shows caregiver login", () => {
    render(<BrowserRouter><LoginPage /></BrowserRouter>);
    expect(screen.getByRole("heading", { name: "Welcome back" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Log in" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Forgot password?" })).toBeTruthy();
  });

  it("shows learner pairing and learner login modes", () => {
    render(<BrowserRouter><LearnerAccessPage /></BrowserRouter>);
    expect(screen.getByRole("heading", { name: "Learner access" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Pair this device" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Learner log in" })).toBeTruthy();
  });
});


describe("Caregiver learner management", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
    sessionStorage.clear();
  });

  it("loads linked learner progress and exposes safe account controls", async () => {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    sessionStorage.setItem("mathsbridge-caregiver-session-v1", JSON.stringify({
      access_token: "test-access-token",
      refresh_token: "test-refresh-token",
      expires_at: Math.floor(Date.now() / 1000) + 3600,
      user: { id: "caregiver-1", email: "caregiver@example.test" },
      consent_accepted: true,
    }));
    const requests: Array<Record<string, unknown>> = [];
    vi.stubGlobal("fetch", vi.fn(async (_url: RequestInfo | URL, init?: RequestInit) => {
      const payload = JSON.parse(String(init?.body ?? "{}")) as Record<string, unknown>;
      requests.push(payload);
      const data = payload.action === "caregiver.learners"
        ? { learners: [{ learner_id: "learner-1", display_name: "Test learner", grade: 4 }] }
        : payload.action === "caregiver.progress"
          ? { learners: [{ learner_id: "learner-1", display_name: "Test learner", grade: 4, total_attempts: 5, correct_attempts: 4, accuracy_percent: 80, last_activity: null }] }
          : payload.action === "caregiver.topicProgress"
            ? { topics: [] }
            : payload.action === "caregiver.homeActivities"
              ? { activities: [] }
              : { success: true };
      return new Response(JSON.stringify(data), { status: 200, headers: { "Content-Type": "application/json" } });
    }));

    render(<BrowserRouter><CaregiverPage /></BrowserRouter>);
    expect((await screen.findAllByText("Test learner")).length).toBeGreaterThan(0);
    expect(await screen.findByText("80.0%")).toBeTruthy();
    expect(screen.getByRole("button", { name: "Reset PIN" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Unlink learner" })).toBeTruthy();

    fireEvent.change(screen.getByLabelText("New PIN for Test learner"), { target: { value: "1234" } });
    fireEvent.click(screen.getByRole("button", { name: "Reset PIN" }));
    await waitFor(() => expect(requests.some(item => item.action === "caregiver.resetLearnerPin" && item.pin === "1234")).toBe(true));
    expect(await screen.findByRole("status")).toBeTruthy();
  });
});
