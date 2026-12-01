import { afterEach, describe, expect, it, vi } from "vitest";
import { signIn, signUp, learnerApi } from "../../src/app/auth";

describe("offline request protection", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.unstubAllEnvs();
    sessionStorage.clear();
  });

  it("does not send caregiver login requests while offline", async () => {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);
    vi.stubGlobal("navigator", { onLine: false });

    await expect(signIn("caregiver@example.test", "correct-password"))
      .rejects.toThrow("You’re offline");
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("does not submit learner actions while offline", async () => {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);
    vi.stubGlobal("navigator", { onLine: false });

    await expect(learnerApi({ action: "learner.submitAnswer", questionId: "question-1", selectedOption: "A" }))
      .rejects.toThrow("You’re offline");
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("does not create caregiver accounts while offline", async () => {
    vi.stubEnv("VITE_SUPABASE_URL", "https://mathsbridge-test.supabase.co");
    vi.stubEnv("VITE_SUPABASE_ANON_KEY", "test-anon-key");
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);
    vi.stubGlobal("navigator", { onLine: false });

    await expect(signUp("caregiver@example.test", "long-enough-password", "Test caregiver"))
      .rejects.toThrow("You’re offline");
    expect(fetchMock).not.toHaveBeenCalled();
  });
});
