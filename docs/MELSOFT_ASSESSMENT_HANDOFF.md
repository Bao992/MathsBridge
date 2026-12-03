# MathsBridge — Engineering Assessment Handoff

**Prepared:** 3 December 2026  
**Repository:** https://github.com/Bao992/MathsBridge  
**Implementation branch:** `phase3/learner-overview-acceptance`  
**Current commit at preparation:** `77eda24a31f066084fe304f03c365839915aede0`

## Project summary

MathsBridge is a multilingual Mathematics learning platform for South African learners in Grades 4–7, beginning with Sepedi and English. It is designed to connect caregiver oversight with learner access, structured lessons, practice and progress feedback.

## What is implemented

- Responsive welcome, caregiver registration, login, email verification, password recovery and account settings.
- Explicit adult/guardian attestation and server-authoritative Privacy Notice acceptance.
- Caregiver dashboard, learner profile creation, one-time pairing, learner PIN reset and unlink/session revocation.
- Learner pairing and PIN sign-in, topic/lesson/practice workspace, progress views and lesson feedback.
- Caregiver-facing linked-learner overview and home-activity/progress context.
- Supabase schema, migrations, access controls and trusted learner API operations.
- Automated application, database migration, security and concurrency checks.

## Verification evidence

The current commit `77eda24a31f066084fe304f03c365839915aede0` passed both required GitHub Actions jobs in [run 47069611160](https://github.com/Bao992/MathsBridge/actions/runs/47069611160):

- **Verify application:** dependency audit summary, lint, TypeScript type-check, unit tests and production build passed.
- **Verify database migrations and security:** isolated Supabase startup, clean replay of all migrations, database security assertions, Auth confirmation/recovery/secure email-change checks, concurrency tests, synthetic practice/caregiver-progress fixture and clean shutdown passed.

Previous hosted development-preview checks verified caregiver access, learner sign-in/dashboard rendering and session persistence, plus caregiver visibility of a linked learner. These checks are not evidence that every end-to-end hosted learner workflow is complete on the current commit.

## Important limitations — disclose clearly

- The content inventory contains 14 draft topics, 14 draft lessons, 91 draft practice questions and 14 draft home activities across Grades 4–7. **All remain Draft and are not available in the learner catalogue.**
- Sepedi lesson content is placeholder or unreviewed initial translation. Qualified Sepedi language review and Mathematics/CAPS review are outstanding.
- The complete hosted lesson → practice submission → caregiver progress-refresh journey has not been verified with approved learner-facing content.
- Authenticated screenshot comparison against all approved design references, full manual keyboard/screen-reader acceptance, safeguarding/security sign-off and shared-development migration-provenance reconciliation remain open.
- Supabase leaked-password protection is disabled on the current Free plan. Local password validation does not prove hosted server-side enforcement.
- PR #7 and PR #8 are open, Draft and unmerged. The work has not been approved for Production release.

## Demonstration route

A reviewer can inspect the implemented experience through these application routes:

1. `/` — welcome experience.
2. `/sign-up` — caregiver registration and Privacy Notice.
3. `/login` and `/reset-password` — caregiver authentication and recovery.
4. `/caregiver` — caregiver dashboard and linked learner management.
5. `/learner` — learner pairing/PIN sign-in and learning workspace.
6. `/settings` — caregiver account and privacy settings.

Authenticated routes require an authorised development test account. Do not include credentials, PINs, service-role keys or private environment variables in an assessment submission.

## Pull requests

- [PR #7 — caregiver authentication and profile shell](https://github.com/Bao992/MathsBridge/pull/7)
- [PR #8 — learner overview and acceptance](https://github.com/Bao992/MathsBridge/pull/8)

Both PRs are stacked, open, Draft and unmerged. The CI evidence above is for the current PR #8 head.

## Assessment statement

This handoff describes the engineering implementation and the verification evidence available as of 3 December 2026. It is not a claim of full curriculum completion, independent accessibility or security certification, or Production readiness. Outstanding work is disclosed rather than represented as complete.
