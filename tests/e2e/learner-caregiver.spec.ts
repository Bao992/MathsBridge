import { expect, test } from "@playwright/test";

const learnerId = "e2e-learner-0001";
const topicId = "e2e-topic-0001";
const lessonId = "e2e-lesson-0001";
const questionId = "e2e-question-0001";

test("learner completes bilingual practice and caregiver sees the saved progress", async ({ page }) => {
  let submittedAttempts = 0;

  await page.addInitScript(() => {
    sessionStorage.setItem("mathsbridge-learner-session", "e".repeat(64));
    sessionStorage.setItem("mathsbridge-learner-profile", JSON.stringify({
      learner_id: "e2e-learner-0001",
      display_name: "Demo Learner",
      grade: 4,
    }));
    localStorage.setItem("mathsbridge-language", "en");
  });

  await page.route("**/functions/v1/learner-api", async (route) => {
    const request = route.request();
    const body = request.postDataJSON() as { action?: string; selectedOption?: string };
    const attempts = submittedAttempts;
    let payload: Record<string, unknown>;

    switch (body.action) {
      case "learner.topics":
        payload = { topics: [{
          id: topicId, grade: 4, title: "Addition", description: "Add whole numbers",
          title_sepedi: "Go kopanya", description_sepedi: "Kopanya dinomoro",
          topic_order: 1,
        }] };
        break;
      case "learner.progress":
        payload = { topics: attempts ? [{
          topic_id: topicId, topic_title: "Addition", total_attempts: attempts,
          correct_attempts: attempts, accuracy_percent: 100, topic_status: "In progress",
          last_attempt_at: "2026-12-03T08:00:00.000Z",
        }] : [] };
        break;
      case "learner.homeActivities":
        payload = { activities: [] };
        break;
      case "learner.lessons":
        payload = { lessons: [{
          id: lessonId, topic_id: topicId, sepedi_explanation: "Go kopanya ke go hlakantšha dinomoro.",
          english_terms: "Addition", worked_example: "2 + 2 = 4",
          worked_example_sepedi: "2 + 2 = 4", title_sepedi: "Go kopanya",
        }] };
        break;
      case "learner.questions":
        payload = { questions: [{
          id: questionId, lesson_id: lessonId, question_text: "What is 2 + 2?",
          options: ["4", "3"], question_text_sepedi: "2 + 2 ke bokae?",
          options_sepedi: ["Nne", "Tharo"], explanation: "Add the two numbers.",
          explanation_sepedi: "Kopanya dinomoro tše pedi.",
        }] };
        break;
      case "learner.submitAnswer":
        submittedAttempts += 1;
        payload = { result: {
          is_correct: body.selectedOption === "4",
          explanation: "Add the two numbers.",
          explanation_sepedi: "Kopanya dinomoro tše pedi.",
        } };
        break;
      case "caregiver.consentStatus":
        payload = { accepted: true };
        break;
      case "caregiver.learners":
        payload = { learners: [{ learner_id: learnerId, display_name: "Demo Learner", grade: 4 }] };
        break;
      case "caregiver.progress":
        payload = { learners: submittedAttempts ? [{
          learner_id: learnerId, display_name: "Demo Learner", grade: 4,
          total_attempts: submittedAttempts, correct_attempts: submittedAttempts,
          accuracy_percent: 100, last_activity: "2026-12-03T08:00:00.000Z",
        }] : [] };
        break;
      case "caregiver.topicProgress":
        payload = { topics: submittedAttempts ? [{
          learner_id: learnerId, topic_id: topicId, topic_title: "Addition",
          total_attempts: submittedAttempts, correct_attempts: submittedAttempts,
          accuracy_percent: 100, topic_status: "In progress",
          last_attempt_at: "2026-12-03T08:00:00.000Z",
        }] : [] };
        break;
      case "caregiver.homeActivities":
        payload = { activities: [] };
        break;
      default:
        throw new Error(`Unexpected learner API action in browser test: ${body.action}`);
    }

    await route.fulfill({
      status: 200,
      contentType: "application/json",
      body: JSON.stringify(payload),
    });
  });

  await page.goto("/learner");
  await expect(page.getByRole("heading", { name: "Dumela, Demo Learner!" })).toBeVisible();

  await page.getByRole("button", { name: /Addition/ }).click();
  await page.getByRole("button", { name: /Addition/ }).last().click();
  await expect(page.getByText("Worked example")).toBeVisible();
  await expect(page.getByText("2 + 2 = 4")).toBeVisible();
  await expect(page.getByRole("heading", { name: "What is 2 + 2?" })).toBeVisible();

  await page.getByLabel("4").check();
  await page.getByRole("button", { name: "Sepedi" }).click();
  await expect(page.getByRole("heading", { name: "2 + 2 ke bokae?" })).toBeVisible();
  await expect(page.getByLabel("Nne")).toBeChecked();

  await page.getByRole("button", { name: "Lekola karabo" }).click();
  await expect(page.getByRole("status")).toContainText("O nepaget");
  expect(submittedAttempts).toBe(1);

  await page.getByRole("button", { name: "English" }).click();
  await expect(page.getByRole("status")).toContainText("Correct. Well done!");

  // Use a separate caregiver session in the same browser after the learner's
  // answer has been accepted by the mocked API. No real account or data is used.
  await page.evaluate(() => {
    sessionStorage.removeItem("mathsbridge-learner-session");
    sessionStorage.removeItem("mathsbridge-learner-profile");
    sessionStorage.setItem("mathsbridge-caregiver-session-v1", JSON.stringify({
      access_token: "test-caregiver-access-token",
      refresh_token: "test-caregiver-refresh-token",
      expires_at: Math.floor(Date.now() / 1000) + 3600,
      user: { id: "e2e-caregiver-0001", email: "caregiver@example.test" },
      consent_accepted: true,
    }));
  });
  await page.goto("/caregiver");
  await expect(page.getByRole("heading", { name: "Your learning dashboard" })).toBeVisible();
  await expect(page.getByText("Demo Learner · In progress", { exact: true })).toBeVisible();
  await expect(page.getByRole("heading", { name: "Learning progress" })).toBeVisible();
  await expect(page.getByText("1 practice attempts")).toBeVisible();
  await expect(page.getByRole("heading", { name: "Progress by topic" })).toBeVisible();
  await expect(page.getByText("Addition").last()).toBeVisible();
});
