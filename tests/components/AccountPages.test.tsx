// @vitest-environment jsdom
import { fireEvent, render, screen, waitFor, within } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { BrowserRouter } from "../../src/app/Router";
import { CaregiverPage, CaregiverSettingsPage, ForgotPasswordPage, LearnerAccessPage, LoginPage, ResetPasswordPage, SignUpPage } from "../../src/pages/AccountPages";

describe("Account access screens", () => {
  it("shows the caregiver signup form and explicit notice acceptance", () => {
    render(<BrowserRouter><SignUpPage /></BrowserRouter>);
    expect(document.title).toBe("Create your caregiver account | MathsBridge");
    expect(screen.getByRole("heading", { name: "Create your caregiver account" })).toBeTruthy();
    expect(screen.getByLabelText("Full name")).toBeTruthy();
    expect(screen.getByLabelText("Email address")).toBeTruthy();
    expect(screen.getByLabelText("Password")).toBeTruthy();
    expect(screen.getByLabelText("Confirm password")).toBeTruthy();
    expect(screen.getByText("At least 12 characters, with lowercase and uppercase letters, a number and a symbol.")).toBeTruthy();
    expect(screen.getByLabelText("I am 18 or older and the parent or legal guardian responsible for this learner.")).toBeTruthy();
    expect(screen.getByText("mathsbridge-privacy-notice-v1")).toBeTruthy();
    expect(screen.getByLabelText("I have read the Privacy Notice.")).toBeTruthy();
    expect(screen.getByLabelText("I explicitly accept this Privacy Notice on behalf of my caregiver account.")).toBeTruthy();
  });

  it("shows caregiver login", () => {
    render(<BrowserRouter><LoginPage /></BrowserRouter>);
    expect(screen.getByRole("heading", { name: "Welcome back" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Log in" })).toBeTruthy();
    expect(screen.getByRole("link", { name: "Forgot password?" })).toBeTruthy();
  });

  it("submits a password recovery request on the dedicated screen", async () => {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    const fetchMock = vi.fn(async () => new Response("{}", {
      status: 200,
      headers: { "Content-Type": "application/json" },
    }));
    vi.stubGlobal("fetch", fetchMock);

    render(<BrowserRouter><ForgotPasswordPage /></BrowserRouter>);
    fireEvent.change(screen.getByLabelText("Email address"), { target: { value: "caregiver@example.test" } });
    fireEvent.click(screen.getByRole("button", { name: "Send reset instructions" }));

    expect(await screen.findByRole("heading", { name: "Check your email" })).toBeTruthy();
    expect(screen.getByText("If an account exists for this email, a secure single-use recovery link has been sent.")).toBeTruthy();
    expect(fetchMock).toHaveBeenCalledWith(
      expect.stringContaining("/auth/v1/recover?redirect_to="),
      expect.objectContaining({ method: "POST", body: JSON.stringify({ email: "caregiver@example.test" }) }),
    );
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
  });

  it("shows learner pairing and learner login modes", () => {
    render(<BrowserRouter><LearnerAccessPage /></BrowserRouter>);
    expect(screen.getByRole("heading", { name: "Learner access" })).toBeTruthy();
    expect(screen.getByText("MATHSBRIDGE LEARNER")).toBeTruthy();
    expect(screen.queryByText("MATHSBRIDGE CAREGIVER")).toBeNull();
    expect(screen.getByRole("button", { name: "Pair this device" })).toBeTruthy();
    expect(screen.getByRole("button", { name: "Learner log in" })).toBeTruthy();
  });

  it("shows the exact expired or previously used pairing-code message", async () => {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    vi.stubGlobal("fetch", vi.fn(async () => new Response(JSON.stringify({
      error: "This code has expired or has already been used. Ask for a new code.",
    }), { status: 401, headers: { "Content-Type": "application/json" } })));
    render(<BrowserRouter><LearnerAccessPage /></BrowserRouter>);
    fireEvent.change(screen.getByLabelText("Pairing ID"), { target: { value: "11111111-1111-4111-8111-111111111111" } });
    fireEvent.change(screen.getByLabelText("8-character pairing code"), { target: { value: "ABCDEFGH" } });
    fireEvent.change(screen.getByLabelText("Create a 4-digit PIN"), { target: { value: "1234" } });
    fireEvent.click(screen.getByRole("button", { name: "Pair learner device" }));
    expect(await screen.findByText("This code has expired or has already been used. Ask for a new code.")).toBeTruthy();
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
      const data = payload.action === "caregiver.consentStatus"
        ? { accepted: true }
        : payload.action === "caregiver.learners"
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
    expect((await screen.findAllByText("80.0%")).length).toBeGreaterThan(0);
    const linkedLearners = screen.getByRole("heading", { name: "Linked learners" }).closest("section");
    expect(linkedLearners).toBeTruthy();
    const learnerCard = within(linkedLearners as HTMLElement).getByText("Test learner").closest("article");
    expect(learnerCard).toBeTruthy();
    const card = within(learnerCard as HTMLElement);
    expect(card.getByRole("button", { name: "Open learner sign-in" })).toBeTruthy();
    fireEvent.click(card.getByText("Manage learner access"));
    expect(card.getByRole("button", { name: "Reset PIN" })).toBeTruthy();
    expect(card.getByRole("button", { name: "Unlink learner" })).toBeTruthy();

    fireEvent.change(card.getByLabelText("New PIN for Test learner"), { target: { value: "1234" } });
    fireEvent.click(screen.getByRole("button", { name: "Reset PIN" }));
    await waitFor(() => expect(requests.some(item => item.action === "caregiver.resetLearnerPin" && item.pin === "1234")).toBe(true));
    expect(await screen.findByRole("status")).toBeTruthy();
  });
});


describe("Learner practice flow", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
    sessionStorage.clear();
  });

  it("reuses the same submission key when retrying an unanswered request", async () => {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    sessionStorage.setItem("mathsbridge-learner-session", "a".repeat(64));
    sessionStorage.setItem("mathsbridge-learner-profile", JSON.stringify({
      learner_id: "learner-1", display_name: "Lerato", grade: 4,
    }));
    const submissions: Array<Record<string, unknown>> = [];
    let answerCalls = 0;
    vi.stubGlobal("fetch", vi.fn(async (_url: RequestInfo | URL, init?: RequestInit) => {
      const payload = JSON.parse(String(init?.body ?? "{}")) as Record<string, unknown>;
      if (payload.action === "learner.submitAnswer") {
        submissions.push(payload);
        answerCalls += 1;
        if (answerCalls === 1) return new Response(JSON.stringify({ error: "temporary failure" }), { status: 500 });
        return new Response(JSON.stringify({ result: { is_correct: true, explanation: "One of two equal parts." } }), { status: 200 });
      }
      const data = payload.action === "learner.topics"
        ? { topics: [{ id: "topic-1", grade: 4, title: "Fractions", description: "Equal parts", topic_order: 1 }] }
        : payload.action === "learner.progress" ? { topics: [] }
        : payload.action === "learner.homeActivities" ? { activities: [] }
        : payload.action === "learner.lessons"
          ? { lessons: [{ id: "lesson-1", topic_id: "topic-1", sepedi_explanation: "Karolwana", english_terms: "Fraction", worked_example: "1/2" }] }
          : payload.action === "learner.questions"
            ? { questions: [{ id: "q1", lesson_id: "lesson-1", question_text: "What is one half?", options: ["1/2", "1/3"] }] }
            : { success: true };
      return new Response(JSON.stringify(data), { status: 200, headers: { "Content-Type": "application/json" } });
    }));

    const firstRender = render(<BrowserRouter><LearnerAccessPage /></BrowserRouter>);
    fireEvent.click(await screen.findByRole("button", { name: /Fractions/ }));
    fireEvent.click(await screen.findByRole("button", { name: /Karolwana/ }));
    fireEvent.click(await screen.findByRole("radio", { name: "1/2" }));
    fireEvent.click(screen.getByRole("button", { name: "Check answer" }));
    await waitFor(() => expect(answerCalls).toBe(1));
    const firstKey = submissions[0].submissionKey;
    expect(firstKey).toMatch(/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i);
    expect(sessionStorage.getItem("mathsbridge-pending-answer:learner-1:q1")).toBe(firstKey);

    firstRender.unmount();
    render(<BrowserRouter><LearnerAccessPage /></BrowserRouter>);
    fireEvent.click(await screen.findByRole("button", { name: /Fractions/ }));
    fireEvent.click(await screen.findByRole("button", { name: /Karolwana/ }));
    const restoredChoice = await screen.findByRole("radio", { name: "1/2" }) as HTMLInputElement;
    expect(restoredChoice.checked).toBe(true);
    expect(restoredChoice.disabled).toBe(true);
    expect((screen.getByRole("radio", { name: "1/3" }) as HTMLInputElement).disabled).toBe(true);
    fireEvent.click(screen.getByRole("button", { name: "Check answer" }));
    expect(await screen.findByText(/Correct\. Well done!/)).toBeTruthy();
    expect(submissions).toHaveLength(2);
    expect(submissions[1].submissionKey).toBe(firstKey);
    expect(sessionStorage.getItem("mathsbridge-pending-answer:learner-1:q1")).toBeNull();
  });

  it("shows one question at a time and advances after feedback", async () => {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    sessionStorage.setItem("mathsbridge-learner-session", "a".repeat(64));
    sessionStorage.setItem("mathsbridge-learner-profile", JSON.stringify({
      learner_id: "learner-1", display_name: "Lerato", grade: 4,
    }));
    const submissions: Array<Record<string, unknown>> = [];
    vi.stubGlobal("fetch", vi.fn(async (_url: RequestInfo | URL, init?: RequestInit) => {
      const payload = JSON.parse(String(init?.body ?? "{}")) as Record<string, unknown>;
      if (payload.action === "learner.submitAnswer") submissions.push(payload);
      const data = payload.action === "learner.topics"
        ? { topics: [{ id: "topic-1", grade: 4, title: "Fractions", description: "Equal parts", topic_order: 1 }] }
        : payload.action === "learner.progress"
          ? { topics: [] }
          : payload.action === "learner.homeActivities"
            ? { activities: [] }
            : payload.action === "learner.lessons"
              ? { lessons: [{ id: "lesson-1", topic_id: "topic-1", sepedi_explanation: "Karolwana", english_terms: "Fraction", worked_example: "1 of 2 = 1/2" }] }
              : payload.action === "learner.questions"
                ? { questions: [
                    { id: "q1", lesson_id: "lesson-1", question_text: "What is one half?", options: ["1/2", "1/3"] },
                    { id: "q2", lesson_id: "lesson-1", question_text: "What is one quarter?", options: ["1/4", "1/2"] },
                  ] }
                : payload.action === "learner.submitAnswer"
                  ? { result: { is_correct: true, explanation: "One of two equal parts is one half." } }
                  : { success: true };
      return new Response(JSON.stringify(data), { status: 200, headers: { "Content-Type": "application/json" } });
    }));

    render(<BrowserRouter><LearnerAccessPage /></BrowserRouter>);
    fireEvent.click(await screen.findByRole("button", { name: /Fractions/ }));
    fireEvent.click(await screen.findByRole("button", { name: /Karolwana/ }));
    expect(await screen.findByText("Question 1 of 2")).toBeTruthy();
    expect(screen.getByText("What is one half?")).toBeTruthy();
    expect(screen.queryByText("What is one quarter?")).toBeNull();

    fireEvent.click(screen.getByRole("radio", { name: "1/2" }));
    fireEvent.click(screen.getByRole("button", { name: "Check answer" }));
    expect(await screen.findByText(/Correct\. Well done!/)).toBeTruthy();
    fireEvent.click(screen.getByRole("button", { name: "Next question" }));
    expect(await screen.findByText("Question 2 of 2")).toBeTruthy();
    expect(screen.getByText("What is one quarter?")).toBeTruthy();
    expect(screen.queryByText("What is one half?")).toBeNull();
    expect(submissions).toHaveLength(1);
    expect(submissions[0].submissionKey).toMatch(/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i);
    fireEvent.click(screen.getByRole("radio", { name: "1/4" }));
    fireEvent.click(screen.getByRole("button", { name: "Check answer" }));
    await waitFor(() => expect(submissions).toHaveLength(2));
    expect(submissions[1].submissionKey).not.toBe(submissions[0].submissionKey);
  });
});


describe("Learner edge-case feedback", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
    sessionStorage.clear();
  });

  function prepareLearner() {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    sessionStorage.setItem("mathsbridge-learner-session", "a".repeat(64));
    sessionStorage.setItem("mathsbridge-learner-profile", JSON.stringify({
      learner_id: "learner-1", display_name: "Lerato", grade: 4,
    }));
  }

  it("shows the required empty-practice message and returns to the lesson list", async () => {
    prepareLearner();
    vi.stubGlobal("fetch", vi.fn(async (_url: RequestInfo | URL, init?: RequestInit) => {
      const payload = JSON.parse(String(init?.body ?? "{}")) as Record<string, unknown>;
      const data = payload.action === "learner.topics"
        ? { topics: [{ id: "topic-1", grade: 4, title: "Fractions", description: "Equal parts", topic_order: 1 }] }
        : payload.action === "learner.progress" ? { topics: [] }
        : payload.action === "learner.homeActivities" ? { activities: [] }
        : payload.action === "learner.lessons"
          ? { lessons: [{ id: "lesson-1", topic_id: "topic-1", sepedi_explanation: "Karolwana", english_terms: "Fraction", worked_example: "1/2" }] }
          : payload.action === "learner.questions" ? { questions: [] } : { success: true };
      return new Response(JSON.stringify(data), { status: 200, headers: { "Content-Type": "application/json" } });
    }));

    render(<BrowserRouter><LearnerAccessPage /></BrowserRouter>);
    fireEvent.click(await screen.findByRole("button", { name: /Fractions/ }));
    fireEvent.click(await screen.findByRole("button", { name: /Karolwana/ }));
    expect(await screen.findByText("Practice questions are not available for this lesson yet.")).toBeTruthy();
    fireEvent.click(screen.getByRole("button", { name: "Back to lessons" }));
    expect(screen.getByRole("heading", { name: "Lessons • Dithuto" })).toBeTruthy();
  });

  it("shows the exact offline lesson message and does not submit an attempt", async () => {
    prepareLearner();
    const network = { onLine: true };
    vi.stubGlobal("navigator", network);
    const requests: Array<Record<string, unknown>> = [];
    vi.stubGlobal("fetch", vi.fn(async (_url: RequestInfo | URL, init?: RequestInit) => {
      const payload = JSON.parse(String(init?.body ?? "{}")) as Record<string, unknown>;
      requests.push(payload);
      const data = payload.action === "learner.topics"
        ? { topics: [{ id: "topic-1", grade: 4, title: "Fractions", description: "Equal parts", topic_order: 1 }] }
        : payload.action === "learner.progress" ? { topics: [] }
        : payload.action === "learner.homeActivities" ? { activities: [] }
        : payload.action === "learner.lessons"
          ? { lessons: [{ id: "lesson-1", topic_id: "topic-1", sepedi_explanation: "Karolwana", english_terms: "Fraction", worked_example: "1/2" }] }
          : { questions: [] };
      return new Response(JSON.stringify(data), { status: 200, headers: { "Content-Type": "application/json" } });
    }));

    render(<BrowserRouter><LearnerAccessPage /></BrowserRouter>);
    fireEvent.click(await screen.findByRole("button", { name: /Fractions/ }));
    expect(await screen.findByRole("button", { name: /Karolwana/ })).toBeTruthy();
    network.onLine = false;
    fireEvent.click(screen.getByRole("button", { name: /Karolwana/ }));
    expect(await screen.findByText("You’re offline. Reconnect to load this lesson.")).toBeTruthy();
    expect(requests.some(item => item.action === "learner.questions")).toBe(false);
    expect(requests.some(item => item.action === "learner.submitAnswer")).toBe(false);

    network.onLine = true;
    fireEvent.click(screen.getByRole("button", { name: /Karolwana/ }));
    expect(await screen.findByText("Practice questions are not available for this lesson yet.")).toBeTruthy();
  });

  it("returns to the topic list when a topic is archived after its lesson page was opened", async () => {
    prepareLearner();
    let lessonReads = 0;
    vi.stubGlobal("fetch", vi.fn(async (_url: RequestInfo | URL, init?: RequestInit) => {
      const payload = JSON.parse(String(init?.body ?? "{}")) as Record<string, unknown>;
      let data: Record<string, unknown> = {};
      if (payload.action === "learner.topics") {
        data = { topics: [{ id: "topic-1", grade: 4, title: "Fractions", description: "Equal parts", topic_order: 1 }] };
      } else if (payload.action === "learner.progress") data = { topics: [] };
      else if (payload.action === "learner.homeActivities") data = { activities: [] };
      else if (payload.action === "learner.lessons") {
        lessonReads += 1;
        data = { lessons: lessonReads === 1
          ? [{ id: "lesson-1", topic_id: "topic-1", sepedi_explanation: "Karolwana", english_terms: "Fraction", worked_example: "1/2" }]
          : [] };
      } else if (payload.action === "learner.questions") data = { questions: [] };
      return new Response(JSON.stringify(data), { status: 200, headers: { "Content-Type": "application/json" } });
    }));

    render(<BrowserRouter><LearnerAccessPage /></BrowserRouter>);
    fireEvent.click(await screen.findByRole("button", { name: /Fractions/ }));
    fireEvent.click(await screen.findByRole("button", { name: /Karolwana/ }));
    expect(await screen.findByText("This lesson is no longer available.")).toBeTruthy();
    expect(screen.queryByRole("heading", { name: "Lessons • Dithuto" })).toBeNull();
    expect(screen.getByRole("heading", { name: "Topics • Dihlogo" })).toBeTruthy();
  });

  it("clears learner data when a later lesson request returns an invalid session", async () => {
    prepareLearner();
    vi.stubGlobal("fetch", vi.fn(async (_url: RequestInfo | URL, init?: RequestInit) => {
      const payload = JSON.parse(String(init?.body ?? "{}")) as Record<string, unknown>;
      if (payload.action === "learner.topics") return new Response(JSON.stringify({ topics: [{ id: "topic-1", grade: 4, title: "Fractions", description: "Equal parts", topic_order: 1 }] }), { status: 200 });
      if (payload.action === "learner.progress") return new Response(JSON.stringify({ topics: [] }), { status: 200 });
      if (payload.action === "learner.homeActivities") return new Response(JSON.stringify({ activities: [] }), { status: 200 });
      if (payload.action === "learner.lessons") return new Response(JSON.stringify({ lessons: [{ id: "lesson-1", topic_id: "topic-1", sepedi_explanation: "Karolwana", english_terms: "Fraction", worked_example: "1/2" }] }), { status: 200 });
      if (payload.action === "learner.questions") return new Response(JSON.stringify({ error: "Learner session expired. Sign in again." }), { status: 401 });
      return new Response(JSON.stringify({ success: true }), { status: 200 });
    }));
    render(<BrowserRouter><LearnerAccessPage /></BrowserRouter>);
    fireEvent.click(await screen.findByRole("button", { name: /Fractions/ }));
    fireEvent.click(await screen.findByRole("button", { name: /Karolwana/ }));
    expect(await screen.findByText("Your learner session has expired. Sign in again.")).toBeTruthy();
    expect(sessionStorage.getItem("mathsbridge-learner-session")).toBeNull();
    expect(sessionStorage.getItem("mathsbridge-learner-profile")).toBeNull();
    expect(screen.getByRole("heading", { name: "Learner access" })).toBeTruthy();
  });

  it("shows the specific access message when a caregiver unlinks the learner", async () => {
    prepareLearner();
    vi.stubGlobal("fetch", vi.fn(async (_url: RequestInfo | URL, init?: RequestInit) => {
      const payload = JSON.parse(String(init?.body ?? "{}")) as Record<string, unknown>;
      if (payload.action === "learner.topics") return new Response(JSON.stringify({ topics: [{ id: "topic-1", grade: 4, title: "Fractions", description: "Equal parts", topic_order: 1 }] }), { status: 200 });
      if (payload.action === "learner.progress") return new Response(JSON.stringify({ topics: [] }), { status: 200 });
      if (payload.action === "learner.homeActivities") return new Response(JSON.stringify({ activities: [] }), { status: 200 });
      if (payload.action === "learner.lessons") return new Response(JSON.stringify({ lessons: [{ id: "lesson-1", topic_id: "topic-1", sepedi_explanation: "Karolwana", english_terms: "Fraction", worked_example: "1/2" }] }), { status: 200 });
      if (payload.action === "learner.questions") return new Response(JSON.stringify({ error: "CAREGIVER_UNLINKED" }), { status: 401 });
      return new Response(JSON.stringify({ success: true }), { status: 200 });
    }));
    render(<BrowserRouter><LearnerAccessPage /></BrowserRouter>);
    fireEvent.click(await screen.findByRole("button", { name: /Fractions/ }));
    fireEvent.click(await screen.findByRole("button", { name: /Karolwana/ }));
    expect(await screen.findByText("You no longer have access to this learner.")).toBeTruthy();
    expect(sessionStorage.getItem("mathsbridge-learner-session")).toBeNull();
    expect(sessionStorage.getItem("mathsbridge-learner-profile")).toBeNull();
  });

  it("preserves feedback category and note when the request fails and allows retry", async () => {
    prepareLearner();
    let feedbackCalls = 0;
    const feedbackKeys: unknown[] = [];
    vi.stubGlobal("fetch", vi.fn(async (_url: RequestInfo | URL, init?: RequestInit) => {
      const payload = JSON.parse(String(init?.body ?? "{}")) as Record<string, unknown>;
      if (payload.action === "learner.topics") return new Response(JSON.stringify({ topics: [{ id: "topic-1", grade: 4, title: "Fractions", description: "Equal parts", topic_order: 1 }] }), { status: 200 });
      if (payload.action === "learner.progress") return new Response(JSON.stringify({ topics: [] }), { status: 200 });
      if (payload.action === "learner.homeActivities") return new Response(JSON.stringify({ activities: [] }), { status: 200 });
      if (payload.action === "learner.lessons") return new Response(JSON.stringify({ lessons: [{ id: "lesson-1", topic_id: "topic-1", sepedi_explanation: "Karolwana", english_terms: "Fraction", worked_example: "1/2" }] }), { status: 200 });
      if (payload.action === "learner.questions") return new Response(JSON.stringify({ questions: [] }), { status: 200 });
      if (payload.action === "learner.submitFeedback") { feedbackCalls += 1; feedbackKeys.push(payload.submissionKey); return new Response(JSON.stringify({ error: "temporary failure" }), { status: 500 }); }
      return new Response(JSON.stringify({ success: true }), { status: 200 });
    }));

    render(<BrowserRouter><LearnerAccessPage /></BrowserRouter>);
    fireEvent.click(await screen.findByRole("button", { name: /Fractions/ }));
    fireEvent.click(await screen.findByRole("button", { name: /Karolwana/ }));
    const category = screen.getByLabelText("What needs attention?") as HTMLSelectElement;
    const note = screen.getByLabelText("Optional note") as HTMLTextAreaElement;
    fireEvent.change(category, { target: { value: "Mathematics explanation" } });
    fireEvent.change(note, { target: { value: "The worked example skips a step." } });
    fireEvent.click(screen.getByRole("button", { name: "Send feedback" }));

    expect(await screen.findByText("Feedback wasn’t sent. Try again.")).toBeTruthy();
    expect(category.value).toBe("Mathematics explanation");
    expect(note.value).toBe("The worked example skips a step.");
    fireEvent.click(screen.getByRole("button", { name: "Send feedback" }));
    await waitFor(() => expect(feedbackCalls).toBe(2));
    expect(feedbackKeys[0]).toBeTruthy();
    expect(feedbackKeys[1]).toBe(feedbackKeys[0]);
    expect(note.value).toBe("The worked example skips a step.");
  });
});

describe("Caregiver settings", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
    sessionStorage.clear();
  });

  it("requests a verified email change and explains privacy controls", async () => {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    sessionStorage.setItem("mathsbridge-caregiver-session-v1", JSON.stringify({
      access_token: "test-access-token",
      refresh_token: "test-refresh-token",
      expires_at: Math.floor(Date.now() / 1000) + 3600,
      user: { id: "caregiver-1", email: "caregiver@example.test" },
    }));
    let request: { url?: string; method?: string; body?: string } = {};
    vi.stubGlobal("fetch", vi.fn(async (url: RequestInfo | URL, init?: RequestInit) => {
      request = { url: String(url), method: init?.method, body: String(init?.body ?? "") };
      return new Response(JSON.stringify({}), { status: 200, headers: { "Content-Type": "application/json" } });
    }));
    render(<BrowserRouter><CaregiverSettingsPage /></BrowserRouter>);
    expect(screen.getByText("mathsbridge-privacy-notice-v1")).toBeTruthy();
    fireEvent.change(screen.getByLabelText("New email address"), { target: { value: "new-caregiver@example.test" } });
    fireEvent.click(screen.getByRole("button", { name: "Request email change" }));
    await waitFor(() => expect(request.method).toBe("PUT"));
    expect(request.url).toContain("/auth/v1/user?redirect_to=");
    expect(decodeURIComponent(request.url ?? "")).toContain(`${window.location.origin}/auth/callback`);
    expect(request.body).toContain("new-caregiver@example.test");
    expect(await screen.findByRole("status")).toBeTruthy();
  });
});


describe("Password recovery", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
    window.location.hash = "";
  });

  it("rejects passwords shorter than the caregiver password policy", async () => {
    render(<BrowserRouter><ResetPasswordPage /></BrowserRouter>);
    fireEvent.change(screen.getByLabelText("New password"), { target: { value: "123456789" } });
    fireEvent.change(screen.getByLabelText("Confirm new password"), { target: { value: "123456789" } });
    fireEvent.click(screen.getByRole("button", { name: "Update password" }));
    expect(await screen.findByText("Use at least 12 characters, including lowercase and uppercase letters, a number and a symbol.")).toBeTruthy();
  });

  it("updates a password meeting the full password policy using a recovery token", async () => {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    window.location.hash = "#access_token=recovery-access-token&type=recovery";
    const fetchMock = vi.fn(async () => new Response("{}", { status: 200, headers: { "Content-Type": "application/json" } }));
    vi.stubGlobal("fetch", fetchMock);
    render(<BrowserRouter><ResetPasswordPage /></BrowserRouter>);
    fireEvent.change(screen.getByLabelText("New password"), { target: { value: "Correct-Horse-9!" } });
    fireEvent.change(screen.getByLabelText("Confirm new password"), { target: { value: "Correct-Horse-9!" } });
    fireEvent.click(screen.getByRole("button", { name: "Update password" }));
    expect(await screen.findByRole("heading", { name: "Password updated" })).toBeTruthy();
    expect(fetchMock).toHaveBeenCalledWith(
      "https://mathsbridge-test.supabase.co/auth/v1/user",
      expect.objectContaining({ method: "PUT", body: JSON.stringify({ password: "Correct-Horse-9!" }) }),
    );
  });
});


describe("Caregiver signup consent lifecycle", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
    sessionStorage.clear();
    window.history.replaceState({}, "", "/");
  });

  function completeCaregiverForm() {
    fireEvent.change(screen.getByLabelText("Full name"), { target: { value: "Test caregiver" } });
    fireEvent.change(screen.getByLabelText("Email address"), { target: { value: "caregiver@example.test" } });
    fireEvent.change(screen.getByLabelText("Password"), { target: { value: "Correct-Horse-Battery9!" } });
    fireEvent.change(screen.getByLabelText("Confirm password"), { target: { value: "Correct-Horse-Battery9!" } });
    fireEvent.click(screen.getByLabelText("I am 18 or older and the parent or legal guardian responsible for this learner."));
    fireEvent.click(screen.getByLabelText("I have read the Privacy Notice."));
    fireEvent.click(screen.getByLabelText("I explicitly accept this Privacy Notice on behalf of my caregiver account."));
  }

  it("records consent only after an authenticated signup and affirmative acceptance", async () => {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    const calls: Array<{ url: string; init?: RequestInit }> = [];
    vi.stubGlobal("fetch", vi.fn(async (url: RequestInfo | URL, init?: RequestInit) => {
      calls.push({ url: String(url), init });
      if (String(url).includes("/auth/v1/signup")) {
        return new Response(JSON.stringify({
          access_token: "caregiver-access-token",
          refresh_token: "caregiver-refresh-token",
          expires_in: 3600,
          user: { id: "caregiver-1", email: "caregiver@example.test" },
        }), { status: 200, headers: { "Content-Type": "application/json" } });
      }
      return new Response(JSON.stringify([{ accepted_at: "2026-12-01T10:00:00Z", notice_version: "mathsbridge-privacy-notice-v1" }]), {
        status: 200, headers: { "Content-Type": "application/json" },
      });
    }));

    render(<BrowserRouter><SignUpPage /></BrowserRouter>);
    completeCaregiverForm();
    fireEvent.click(screen.getByRole("button", { name: "Create caregiver account" }));

    await waitFor(() => expect(calls).toHaveLength(2));
    expect(calls[0].url).toContain("/auth/v1/signup");
    const signupBody = JSON.parse(String(calls[0].init?.body));
    expect(signupBody.data).toEqual({ full_name: "Test caregiver" });
    expect(JSON.stringify(signupBody)).not.toContain("consent");
    expect(calls[1].url).toContain("/rest/v1/rpc/mb_accept_privacy_notice");
    expect(calls[1].init?.headers).toMatchObject({ Authorization: "Bearer caregiver-access-token" });
    expect(JSON.parse(String(calls[1].init?.body))).toEqual({ p_notice_version: "mathsbridge-privacy-notice-v1", p_guardian_attested: true });
    expect(window.location.pathname).toBe("/caregiver");
  });

  it("does not record consent before email confirmation when signup returns no session", async () => {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    const calls: string[] = [];
    vi.stubGlobal("fetch", vi.fn(async (url: RequestInfo | URL) => {
      calls.push(String(url));
      return new Response(JSON.stringify({ user: { id: "caregiver-1", email: "caregiver@example.test" } }), {
        status: 200, headers: { "Content-Type": "application/json" },
      });
    }));

    render(<BrowserRouter><SignUpPage /></BrowserRouter>);
    completeCaregiverForm();
    fireEvent.click(screen.getByRole("button", { name: "Create caregiver account" }));

    expect(await screen.findByRole("heading", { name: "Check your email" })).toBeTruthy();
    expect(calls).toHaveLength(1);
    expect(calls[0]).toContain("/auth/v1/signup");
    expect(sessionStorage.getItem("mathsbridge-caregiver-session-v1")).toBeNull();
  });
});


describe("Server-authoritative consent", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
    sessionStorage.clear();
  });

  it("does not trust a stale browser consent flag when the server says acceptance is missing", async () => {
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
      return new Response(JSON.stringify({ accepted: false }), {
        status: 200, headers: { "Content-Type": "application/json" },
      });
    }));

    render(<BrowserRouter><CaregiverPage /></BrowserRouter>);
    expect(await screen.findByRole("heading", { name: "Privacy Notice acceptance required" })).toBeTruthy();
    expect(screen.queryByRole("heading", { name: "Add a learner" })).toBeNull();
    expect(requests).toHaveLength(1);
    expect(requests[0].action).toBe("caregiver.consentStatus");
  });
});


describe("Guardian attestation", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
    sessionStorage.clear();
  });

  it("requires a guardian attestation before recording dashboard consent", async () => {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    sessionStorage.setItem("mathsbridge-caregiver-session-v1", JSON.stringify({
      access_token: "test-access-token",
      refresh_token: "test-refresh-token",
      expires_at: Math.floor(Date.now() / 1000) + 3600,
      user: { id: "caregiver-1", email: "caregiver@example.test" },
    }));
    const requests: Array<{ url: string; body: string }> = [];
    vi.stubGlobal("fetch", vi.fn(async (url: RequestInfo | URL, init?: RequestInit) => {
      requests.push({ url: String(url), body: String(init?.body ?? "") });
      const data = String(url).includes("learner-api") ? { accepted: false } : {};
      return new Response(JSON.stringify(data), { status: 200, headers: { "Content-Type": "application/json" } });
    }));

    render(<BrowserRouter><CaregiverPage /></BrowserRouter>);
    expect(await screen.findByRole("heading", { name: "Privacy Notice acceptance required" })).toBeTruthy();
    const accept = screen.getByRole("button", { name: "I have read and accept the Privacy Notice" });
    expect((accept as HTMLButtonElement).disabled).toBe(true);
    fireEvent.click(accept);
    expect(requests).toHaveLength(1);

    fireEvent.click(screen.getByLabelText("I am 18 or older and the parent or legal guardian responsible for this learner."));
    expect((accept as HTMLButtonElement).disabled).toBe(false);
    expect(requests.some(item => item.url.includes("/rest/v1/rpc/mb_accept_privacy_notice"))).toBe(false);
    expect((accept as HTMLButtonElement).disabled).toBe(false);
  });
});
