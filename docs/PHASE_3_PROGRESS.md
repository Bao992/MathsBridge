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

- `tests/components/Phase3Acceptance.test.tsx`: acceptance tests for successful login, generic signup errors, email-change callback, generic login errors, password-reset privacy messaging, logout cancel/confirm, and protected caregiver routes.
- `tests/unit/auth-lifecycle.test.ts`: coverage for email-change callback session refresh and email-change redirect target.
- `tests/components/AccountPages.test.tsx`: verifies the email-change request points back to the application callback.
- `src/app/auth.ts`: accepts signup and final email-change session callbacks, and treats Supabase's first secure-email-change confirmation message as a pending step without creating a session.
- `src/pages/AccountPages.tsx`: shows clear guidance to check the other inbox after the first email-change confirmation; it only routes to the caregiver dashboard after final confirmation.
- `scripts/verify-auth-email.mjs`: extends the isolated Auth/Mailpit test to request a secure email change, collect confirmation emails sent to both addresses, follow both links, and verify that Auth reports the new email only after both confirmations.
- `tests/unit/auth-lifecycle.test.ts` and `tests/components/Phase3Acceptance.test.tsx`: cover the pending first-confirmation callback and caregiver-facing guidance.
- `.github/workflows/ci.yml`: enables CI for this Phase 3 branch and pull requests based on the Phase 2 proposal.

## Remaining Phase 3 verification

- Run and pass lint, type-check, full unit/component tests, production build, and inherited Phase 2 database/security CI on the latest Phase 3 commit.
- Verify the complete browser-driven journey: signup → email confirmation → fresh guardian attestation and consent → learner creation/pairing → learner PIN login.
- Verify email-change confirmation using the isolated Supabase Auth/Mailpit environment, including both old and new inboxes and the first-confirmation pending state.
- Manually inspect S2, S3, S10, S11, S12 and M1 at mobile and desktop widths against approved designs.

## Explicitly out of scope until separately approved

- Hosted/production database migrations or changes.
- Deployment or merging.
- Caregiver account deletion or learner-data deletion semantics. These remain blocked on approved retention, ownership and safeguarding policy.
- Publishing starter content before qualified Sepedi and Mathematics/CAPS review.

## Current validation

GitHub Actions run [46801627002](https://github.com/Bao992/MathsBridge/actions/runs/46801627002) passed on the latest Phase 3 changes. The application job passed dependency audit (0 vulnerabilities), ESLint, TypeScript, Vitest and production build. The database job passed clean migration application, all security/lifecycle assertions, real Supabase Auth signup/recovery/secure two-address email-change tests through Mailpit, and both concurrency tests. Earlier run [46798235364](https://github.com/Bao992/MathsBridge/actions/runs/46798235364) also passed on the earlier implementation commit. The secure two-address email-change integration test, first-confirmation UI handling and dedicated forgot-password screen were added after that run and still require a fresh CI result.

- Dependency audit: zero vulnerabilities.
- ESLint and TypeScript type-check: passed.
- Vitest: 12 test files and 68 tests passed, including the complete mocked browser journey.
- Production build: passed.
- Clean isolated Supabase migration application: passed.
- All six database security/lifecycle assertion files: passed.
- Real Supabase Auth confirmation and password-recovery emails through Mailpit: passed.
- Concurrent idempotent answer-submission test: passed.
- Concurrent topic-archive/learner-read test: passed.

This run validates the code at the recorded commit in an isolated CI environment. It did not modify the user's local or hosted database and is not production certification.

## Follow-up acceptance work — 2 December 2026

### Consent-status failure handling
- Caregiver dashboard now fails closed when the server-side Privacy Notice receipt cannot be verified.
- A temporary API/network failure no longer gets presented as if the caregiver has not accepted the notice.
- Learner creation and learner-management data remain gated until the authoritative status check succeeds.
- Added a retry action and a component acceptance test covering transient failure followed by successful verification.

### Approved-screen visual inspection
The six committed reference images under `docs/designs/` were retrieved and inspected directly:
- **S2 (caregiver signup):** current form has the required guardian attestation and explicit privacy acceptance, but the implementation is denser than the reference and uses a generic caregiver shell rather than the reference's compact branded header and language control.
- **S3 (learner overview):** reference calls for learner-specific cards, last-topic context and a primary learning action. The current caregiver dashboard exposes linked-learner management and aggregate progress, but does not yet present that card hierarchy. The action needs a safe, correctly scoped learner entry flow before it can be implemented as a real CTA.
- **S10 (profile/settings):** current screen supports email changes and privacy information. The reference additionally shows a language pair and instruction-mode preferences with a save action. No persisted caregiver/learner preference schema or API exists in the current branch; these controls must not be rendered as editable until persistence and scope are defined.
- **S11 (caregiver login):** authentication and recovery navigation are implemented; visual hierarchy and header treatment remain simpler than the reference.
- **S12 (forgot password):** dedicated screen, generic privacy-safe response and reset email flow are implemented; visual layout remains simpler than the reference.
- **M1 (logout confirmation):** confirmation/cancel behavior is implemented and covered by tests; visual treatment remains simpler than the reference modal.

### Remaining Phase 3 acceptance gates
1. Complete S2/S3/S10/S11/S12/M1 visual alignment with responsive browser screenshots at reference-sized viewports.
2. Define and implement a persisted language/instruction preference model before adding editable settings controls.
3. Define the safe learner-specific entry action and align S3 cards to actual supported flows.
4. Re-run full CI on the latest commits and review the complete PR diff.
5. Keep PR #7 draft and PR #6 unmerged until review and explicit approval. No hosted database mutation or deployment is authorised by this work.
