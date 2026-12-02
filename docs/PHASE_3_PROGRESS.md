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
