# MathsBridge PRD edge-case traceability

**Status:** Phase 2 review artifact. This matrix preserves the seven situations and exact user-facing copy from PRD v0.5, Section 6.2. It records current implementation evidence separately from automated-test evidence; a passing final-state CI run is not evidence that every edge case is covered.

## Traceability matrix

| ID | PRD situation | Required exact text | Required behaviour | Current implementation evidence | Automated coverage / gap |
|---|---|---|---|---|---|
| T-EDGE-1 | Internet drops while opening lesson | “You’re offline. Reconnect to load this lesson.” | Do not create partial lesson or attempt records. | Learner lesson/question reads are server-side RPCs; the frontend offline banner exists. A failed lesson request must remain a read failure and must not submit an attempt. | Added a learner component test that loads the topic while online, switches offline before opening its lesson, asserts the exact message, and verifies no answer submission is sent. The component test also restores connectivity, retries the same lesson and verifies that the lesson request proceeds. |
| T-EDGE-2 | User taps Check answer repeatedly | “Your answer has already been recorded.” | Accept only first submission for current question; disable button after submission. | `mb_submit_answer` takes a per-learner advisory transaction lock and checks the 20-per-10-minute rate limit. The existing Attempt entity now has a nullable UUID `submission_key` and a partial unique index on `(learner_id, submission_key)`. Each question-list load generates or recovers a key per learner/question presentation; pending keys are retained in session storage across reloads/remounts and cleared only after the server confirms success. The service-role RPC serializes per learner, returns the original Attempt for a matching retry, rejects reuse with a different question/answer, and permits a later attempt with a new key. The UI still disables Check answer while a request is in flight. | Added a database behaviour test proving same-key retry returns the same Attempt, conflicting payload reuse is rejected, and a new key creates a distinct later Attempt. Frontend tests verify one UUID key per question presentation, distinct keys for different questions, and reuse of a pending key after a retryable request failure and component remount. Added supabase/tests/concurrent_attempt_submission.sh. It overlaps two same-key submissions and asserts both return the same Attempt ID and exactly one row is persisted; this passed CI run #371. The per-learner advisory transaction lock serializes same-learner submissions, and the unique partial index is the database backstop. |
| T-EDGE-3 | Topic archived while old page is open | “This lesson is no longer available.” | Remove from lists and route to S5. | Lesson/question RPCs filter published topic and lesson status; an archived topic should no longer return lesson/question data. | Added a learner component test that returns a published lesson on the first read, then simulates an archived topic on the next read. The UI detects that the lesson disappeared, shows the exact message and returns to the topic list. Added supabase/tests/concurrent_topic_archive_read.sh. It synchronizes learner reads with an uncommitted archive and verifies the published snapshot is visible before commit and no lesson/questions remain after commit; this passed CI run #371. |
| T-EDGE-4 | Caregiver unlinks learner while S9 open | “You no longer have access to this learner.” | Recheck permission per request and clear learner data from view. | Caregiver progress/home-activity RPCs and learner session checks include active-link predicates; unlink revokes the presented learner session and records the digest plus a coarse revocation reason. The trusted API diagnoses the exact token as caregiver-unlinked without returning learner data. Idle expiry remains distinguishable because its token digest remains in the active-session column. | `guardian_consent_behavior.sql` asserts idle expiry returns `SESSION_EXPIRED`, PIN reset returns the separate `SESSION_REVOKED` classification, and caregiver unlink returns `CAREGIVER_UNLINKED`. The component test verifies the exact PRD message and clears cached learner/session data. |
 |
| T-EDGE-5 | Published lesson has no questions | “Practice questions are not available for this lesson yet.” | Return option to S6; do not show broken question. | `learner.questions` returns a questions array; an empty result is possible when no published questions exist. | Added an empty-array component test asserting the exact PRD message and a return-to-lessons action (the S6-equivalent lesson list). |
| T-EDGE-6 | Feedback request fails | “Feedback wasn’t sent. Try again.” | Preserve category and note. | `learner.submitFeedback` validates category, note length, and a UUID submission key. The database stores a unique per-learner key; same-key/same-payload retries return the original feedback ID, while a changed payload using that key is rejected. | The component persists a pending key in session storage and reuses it for retries with unchanged category/note; editing the payload creates a new key. The SQL behaviour test proves replay returns one row and rejects mismatched payload reuse. The component test verifies category/note preservation and identical keys across retry attempts. |
| T-EDGE-7 | Pairing code expired/used | “This code has expired or has already been used. Ask for a new code.” | Do not create a link. | `mb_redeem_pairing_session` rejects expired/consumed pairing rows; successful redemption clears the stored digest and expiry. The API now checks the pairing state after a no-row result to distinguish expired/used codes from incorrect guesses and temporary lockout. | `guardian_consent_behavior.sql` verifies expired and second-use redemption do not issue a session/PIN; a component test asserts the exact expired/used copy. Added focused unit tests for missing/consumed/expired pairing state, active lockout, elapsed lockout and incorrect-code mapping. Database-query failures now fail closed as a generic server error rather than being misreported as expired codes. |

## Phase 2 implementation notes

1. The current CI suite passed on the proposal branch, but it does not close all seven PRD edge cases. Keep this matrix as a separate acceptance gate.
2. T-EDGE-2 uses a nullable UUID `submission_key` on the existing Attempt entity, unique per learner when present. The learner API supplies a key per rendered question presentation; retries retain the key and selected option, while a later intentional attempt uses a new key. The server checks for an existing matching Attempt before rate limiting and rejects reuse with a different question or option. No new entity is introduced. The true parallel same-key database test now runs in CI and passed run #371.
3. Preserve the nine approved data entities. Any idempotency design must first be evaluated against the existing Attempt entity and current schema.
4. Keep the exact PRD messages; do not substitute generic errors where the PRD defines exact copy.
5. Use fictional fixtures only. Do not run destructive resets or apply migrations to local/hosted databases as part of this review.

## Acceptance closure checklist

- [x] T-EDGE-1 offline lesson-load exact-copy/no-attempt and reconnect/retry component test
- [x] T-EDGE-2 in-flight UI guard, server idempotency, retry/replay and new-attempt behaviour tests; [x] parallel database concurrency test
- [x] T-EDGE-3 archived-topic stale-page component test; [x] database-level concurrent archive/read race test
- [x] T-EDGE-4 component test for stale-view clearing and exact PRD message
- [x] T-EDGE-5 empty-question message and return-to-lessons component test
- [x] T-EDGE-6 feedback-failure message and state-preservation/retry component test
- [x] T-EDGE-7 database assertions for expired and second-use pairing codes; [x] exact user-facing message component test; [x] API-level state-to-message mapping test


## CI verification update — 2 December 2026

The two previously open concurrency checks are now implemented and executed in CI:
- T-EDGE-2: concurrent same-key submissions returned one shared Attempt ID and persisted exactly one Attempt row.
- T-EDGE-3: the synchronized archive/read race observed the committed Published version during the in-flight transaction and returned no learner-visible lesson or questions after the archive committed.

Both checks passed in CI run #371. T-EDGE-4's distinction between idle expiry and caregiver unlink, and T-EDGE-6's server-side duplicate-feedback protection, remain separate review items.


## CI verification update — 2 December 2026 (implementation pending CI)

The proposal branch now includes migration `20261201270000_session_reason_and_feedback_idempotency.sql`, API/UI wiring, SQL behaviour assertions, and contract/component tests for T-EDGE-4 and T-EDGE-6. These changes are not considered validated until the new CI run completes successfully.
