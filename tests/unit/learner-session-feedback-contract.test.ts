import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const api = readFileSync(
  new URL("../../supabase/functions/learner-api/index.ts", import.meta.url),
  "utf8",
);
const migration = readFileSync(
  new URL("../../supabase/migrations/20261201270000_session_reason_and_feedback_idempotency.sql", import.meta.url),
  "utf8",
);

describe("learner session failure and feedback idempotency contracts", () => {
  it("diagnoses unlink against the exact presented token without returning learner data", () => {
    expect(api).toContain("mb_learner_session_failure");
    expect(api).toContain("failure === 'CAREGIVER_UNLINKED'");
    expect(api).toContain("return reject('CAREGIVER_UNLINKED', 401)");
    expect(migration).toContain("learner_session_revoked_token_hash = p_token_digest");
    expect(migration).toContain("THEN 'CAREGIVER_UNLINKED'");
    expect(migration).toContain("THEN 'SESSION_EXPIRED'");
    expect(migration).toContain("THEN 'SESSION_REVOKED'");
  });

  it("requires a feedback submission key and binds retries to the original payload", () => {
    expect(api).toContain("!validUuid(body.submissionKey)");
    expect(api).toContain("p_submission_key: body.submissionKey");
    expect(migration).toContain("lesson_feedback_learner_submission_key_uidx");
    expect(migration).toContain("v_existing.note IS DISTINCT FROM p_note");
    expect(migration).toContain("RETURN v_existing.id");
  });
});
