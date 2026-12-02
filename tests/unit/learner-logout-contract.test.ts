import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync(
  new URL("../../supabase/functions/learner-api/index.ts", import.meta.url),
  "utf8",
);
const start = source.indexOf("if (action === 'learner.logout')");
const end = source.indexOf("if (action === 'learner.progress')", start);
const logoutAction = source.slice(start, end);

describe("learner logout token binding", () => {
  it("revokes only the exact learner session presented in the request", () => {
    expect(start).toBeGreaterThanOrEqual(0);
    expect(end).toBeGreaterThan(start);
    expect(logoutAction).toContain("req.headers.get('X-Learner-Session')");
    expect(logoutAction).toContain("const tokenDigest = await digest(sessionToken)");
    expect(logoutAction).toContain("p_token_digest: tokenDigest");
    expect(logoutAction).not.toContain("p_learner_id: learner.learner_id });");
  });
});
