# Phase 3 progress — caregiver authentication and profile shell

**Status:** In progress. Work is isolated on `phase3/caregiver-auth-profile-shell`, based on the Phase 2 integration proposal. Draft PR: https://github.com/Bao992/MathsBridge/pull/7.

## Phase 3 scope

Phase 3 follows the approved MathsBridge Implementation Plan: caregiver sign-up and email verification, login, password reset, caregiver home/profile shell, settings, logout confirmation, and protected navigation.

## Existing implementation inspected

- Caregiver sign-up with full name, email, password confirmation, adult/guardian attestation and explicit Privacy Notice acceptance.
- Email confirmation callback and authenticated caregiver session storage.
- Password sign-in, refresh handling, recovery email and password update.
- Caregiver dashboard with server-authoritative consent status and linked learner management.
- Caregiver settings and verified email-change request.
- Logout confirmation and local session cleanup.
- Redirects from caregiver dashboard/settings when no caregiver session exists.

## Phase 3 work added in this branch

- `tests/components/Phase3Acceptance.test.tsx`: acceptance tests for successful login, generic signup errors, email-change callback, generic login errors, password-reset privacy messaging, logout cancel/confirm, protected caregiver routes, and consent-status failure/retry.
- `tests/unit/auth-lifecycle.test.ts`: coverage for email-change callback session refresh, secure two-step confirmation, and email-change redirect target.
- `tests/components/AccountPages.test.tsx`: verifies the email-change request points back to the application callback.
- `src/app/auth.ts`: accepts signup and final email-change session callbacks, and treats Supabase's first secure-email-change confirmation message as a pending step without creating a session.
- `src/pages/AccountPages.tsx`: shows clear guidance to check the other inbox after the first email-change confirmation; it only routes to the caregiver dashboard after final confirmation. Consent verification fails closed and offers retry after a transient error.
- `scripts/verify-auth-email.mjs`: isolated Auth/Mailpit integration test for signup confirmation, password recovery, and secure email change with confirmation messages delivered to both old and new addresses.
- `.github/workflows/ci.yml`: enables CI for this Phase 3 branch and pull requests based on the Phase 2 proposal, including isolated Supabase Auth/Mailpit verification.

## Validation — caregiver shell branch

GitHub Actions run [46827680255](https://github.com/Bao992/MathsBridge/actions/runs/46827680255) passed on the PR #7 head `62a91e9f0799ebd19536b25c25ae193f516c9ae3`. The follow-up learner-overview head has its own full validation recorded below.

The latest commit includes a regression test for the learner-specific caregiver handoff: selecting a linked learner opens the learner login route with that profile ID prefilled while still requiring the learner PIN. It also covers the immediate-signup consent write occurring before the caregiver dashboard is mounted.

- Dependency audit: passed with zero reported vulnerabilities.
- ESLint: passed.
- TypeScript type-check: passed.
- Vitest unit/component tests: passed.
- Production build: passed.
- Clean migration application to an isolated Supabase database: passed.
- All six database security/lifecycle assertion files: passed.
- Supabase Auth signup confirmation, password recovery, and secure two-address email-change integration through Mailpit: passed.
- Concurrent idempotent answer-submission test: passed.
- Concurrent topic-archive/learner-read test: passed.

This validates the recorded commit in an isolated CI environment. It did not modify the user's local or hosted database and is not production certification.

## Remaining Phase 3 acceptance work

- Complete one browser-driven journey and responsive screenshot comparison against S2, S3, S10, S11, S12 and M1 at reference-sized mobile and desktop viewports. The current end-to-end component test is mocked; it is not a substitute for browser-level acceptance. The S3 learner overview implementation is present, but its screenshot comparison remains outstanding.
- The current PRD does not define editable language or instruction-mode preferences. These appear in the draft S10 design export, not in the approved v1 requirements. They remain excluded from implementation unless the product owner/facilitator approves a PRD change and defines preference ownership and persistence.

## Latest learner-overview implementation

The isolated branch `phase3/learner-overview-acceptance` adds a caregiver learner overview card that combines the existing caregiver learner, aggregate progress, and topic-progress API responses. The most recent topic is selected by timestamp; no additional server action or database schema is introduced. Profile ID and account-management controls are behind a disclosure, while learner sign-in remains prominent and still requires the learner PIN. Regression coverage asserts topic context, last activity, accuracy, and the primary action. Full application and isolated database/security CI passed on implementation commit `ee5c67c1783665de786dc8fae499b262c61053f1` and the later documentation-only head `81004bc7caed377b088d4cbc678c5ed971554e70`.

## Approved-screen visual inspection

The six committed reference images under `docs/designs/` were retrieved and inspected directly:
- **S2 (caregiver signup):** current form has the required guardian attestation and explicit privacy acceptance, but the implementation is denser than the reference and uses a generic caregiver shell rather than the reference's compact branded header and language control.
- **S3 (learner overview):** the learner-specific card hierarchy is now implemented on `phase3/learner-overview-acceptance`: latest topic, last activity, practice accuracy and a primary learner sign-in action. PIN-reset/unlink/profile controls are secondary. The sign-in route remains PIN-protected. Browser screenshot comparison is still outstanding.
- **S10 (profile/settings):** current screen supports email changes and privacy information. The draft reference additionally shows language and instruction-mode controls, but these are not specified in the current PRD's S10 requirements. Do not add them to v1 without an approved PRD change; the existing account/privacy scope remains authoritative.
- **S11 (caregiver login):** authentication and recovery navigation are implemented; visual hierarchy and header treatment remain simpler than the reference.
- **S12 (forgot password):** dedicated screen, generic privacy-safe response and reset email flow are implemented; visual layout remains simpler than the reference.
- **M1 (logout confirmation):** confirmation/cancel behavior is implemented and covered by tests; visual treatment remains simpler than the reference modal.

## Explicitly out of scope until separately approved

- Hosted/production database migrations or changes.
- Deployment or merging.
- Caregiver account deletion or learner-data deletion semantics. These remain blocked on approved retention, ownership and safeguarding policy.
- Publishing starter content before qualified Sepedi and Mathematics/CAPS review.

## Follow-up acceptance branch

PR #8 (`phase3/learner-overview-acceptance`) is stacked on PR #7 and contains the S3 learner overview improvement and its regression coverage. Both required CI jobs passed on current PR head `4b3b6e59776c92cd20c1fd20d19078c9286166a3` in [run 46830997623](https://github.com/Bao992/MathsBridge/actions/runs/46830997623): application audit/lint/type-check/tests/build and isolated database migration/security/Auth/concurrency checks. The preceding documentation-only head `81004bc7caed377b088d4cbc678c5ed971554e70` passed in [run 46830481554](https://github.com/Bao992/MathsBridge/actions/runs/46830481554), and implementation commit `ee5c67c1783665de786dc8fae499b262c61053f1` passed in [run 46830129567](https://github.com/Bao992/MathsBridge/actions/runs/46830129567). Browser screenshot comparison remains outstanding because no linked preview deployment is available. The branch introduces no database migration.

## Safety and review state

PR #7 and PR #8 remain open, draft and unmerged; PR #6 remains unmerged pending local migration-history reconciliation and explicit approval. No hosted database mutation or deployment has been performed. No review submissions or inline review threads were present at the latest inspection.
