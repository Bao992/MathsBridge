import { describe, expect, it } from "vitest";
import { isAllowedOrigin } from "../../supabase/functions/learner-api/origin";

describe("learner API origin policy", () => {
  const appOrigin = "https://mathsbridge.example.com";

  it("allows requests without an Origin header for non-browser clients", () => {
    expect(isAllowedOrigin(null, appOrigin)).toBe(true);
  });

  it("allows the configured canonical application origin", () => {
    expect(isAllowedOrigin(appOrigin, appOrigin)).toBe(true);
  });

  it("allows only the project's expected Vercel preview hostname pattern", () => {
    expect(isAllowedOrigin("https://mathsbridge-abc123-bao-kekana-s-projects.vercel.app", appOrigin)).toBe(true);
  });

  it("rejects unrelated Vercel projects and lookalike hostnames", () => {
    expect(isAllowedOrigin("https://other-app-abc123-bao-kekana-s-projects.vercel.app", appOrigin)).toBe(false);
    expect(isAllowedOrigin("https://mathsbridge-abc123-bao-kekana-s-projects.vercel.app.attacker.test", appOrigin)).toBe(false);
    expect(isAllowedOrigin("https://mathsbridge.example.com.attacker.test", appOrigin)).toBe(false);
  });

  it("rejects non-HTTPS preview origins", () => {
    expect(isAllowedOrigin("http://mathsbridge-abc123-bao-kekana-s-projects.vercel.app", appOrigin)).toBe(false);
  });
});
