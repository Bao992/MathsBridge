// @vitest-environment jsdom
import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { BrowserRouter } from "../../src/app/Router";
import { LearnerAccessPage } from "../../src/pages/AccountPages";

describe("bilingual learner practice", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
    sessionStorage.clear();
    localStorage.clear();
  });

  it("switches language without losing a selected answer and scores the canonical option id", async () => {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    sessionStorage.setItem("mathsbridge-learner-session", "l".repeat(64));
    sessionStorage.setItem("mathsbridge-learner-profile", JSON.stringify({
      learner_id: "learner-1", display_name: "Lerato", grade: 4,
    }));

    const requests: Array<{ action: string; body: Record<string, unknown> }> = [];
    vi.stubGlobal("fetch", vi.fn(async (_url: RequestInfo | URL, init?: RequestInit) => {
      const body = JSON.parse(String(init?.body ?? "{}")) as Record<string, unknown>;
      const action = String(body.action ?? "");
      requests.push({ action, body });
      const payload: Record<string, unknown> = {
        "learner.topics": { topics: [{ id: "topic-1", grade: 4, title: "Addition", description: "Add numbers", topic_order: 1, title_sepedi: "Go kopanya", description_sepedi: "Kopanya dinomoro" }] },
        "learner.progress": { topics: [] },
        "learner.homeActivities": { activities: [] },
        "learner.lessons": { lessons: [{ id: "lesson-1", topic_id: "topic-1", sepedi_explanation: "Kopanya dinomoro tše pedi.", english_terms: "addition; sum", worked_example: "2 + 2 = 4", worked_example_sepedi: "2 + 2 = 4" }] },
        "learner.questions": { questions: [{
          id: "question-1", lesson_id: "lesson-1", question_text: "What is 2 + 2?",
          options: ["4", "3"], question_text_sepedi: "2 + 2 ke bokae?",
          options_sepedi: ["Nne", "Tharo"], explanation: "Add the two numbers.",
          explanation_sepedi: "Kopanya dinomoro tše pedi.",
        }] },
        "learner.submitAnswer": { result: { is_correct: true, explanation: "Add the two numbers.", explanation_sepedi: "Kopanya dinomoro tše pedi." } },
      };
      return new Response(JSON.stringify(payload[action] ?? {}), {
        status: 200, headers: { "Content-Type": "application/json" },
      });
    }));

    render(<BrowserRouter><LearnerAccessPage /></BrowserRouter>);
    expect(await screen.findByRole("heading", { name: "Dumela, Lerato!" })).toBeTruthy();

    fireEvent.click(screen.getByRole("button", { name: /Addition/ }));
    // The selected topic exposes its published lesson.
    const lessonChoice = await screen.findByRole("button", { name: /addition; sum/i });
    fireEvent.click(lessonChoice);

    const question = await screen.findByText("What is 2 + 2?");
    expect(question).toBeTruthy();
    fireEvent.click(screen.getByLabelText("4"));
    fireEvent.click(screen.getByRole("button", { name: "Sepedi" }));
    const translatedOption = screen.getByLabelText("Nne") as HTMLInputElement;
    expect(translatedOption.checked).toBe(true);
    expect(screen.getByText("2 + 2 ke bokae?")).toBeTruthy();

    fireEvent.click(screen.getByRole("button", { name: "Lekola karabo" }));
    await waitFor(() => expect(requests.some(item => item.action === "learner.submitAnswer")).toBe(true));
    const submission = requests.find(item => item.action === "learner.submitAnswer");
    expect(submission?.body.selectedOption).toBe("4");
    expect((await screen.findByRole("status")).textContent).toContain("Kopanya dinomoro tše pedi.");
    fireEvent.click(screen.getByRole("button", { name: "English" }));
    expect(screen.getByRole("status").textContent).toContain("Correct. Well done!");
    fireEvent.click(screen.getByRole("button", { name: "Sepedi" }));
    expect(screen.getByRole("status").textContent).toContain("O nepagetše. Šoma gabotse!");
    expect(localStorage.getItem("mathsbridge-language")).toBe("nso");
  });
});
