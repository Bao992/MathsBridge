# MathsBridge — Engineering Assessment Handoff

**Prepared:** 3 December 2026  
**Repository:** https://github.com/Bao992/MathsBridge  
**Implementation branch:** `phase3/learner-overview-acceptance`  
**Current implementation commit:** `d2d657f08b301abb00e3313b37870fbe78303ce9`

## Project summary

MathsBridge is a multilingual Mathematics learning platform for South African learners in Grades 4–7, beginning with Sepedi and English. It connects caregiver oversight with learner access, structured lessons, practice and progress feedback.

## Implemented learner and caregiver flow

The authenticated production-intended flow is implemented through the existing learner API:

1. A caregiver creates a learner profile and one-time pairing code.
2. The learner redeems the pairing code and creates a PIN, or signs in with their learner profile ID and PIN.
3. The Edge Function validates the scoped learner session from the `X-Learner-Session` header.
4. `learner.topics` returns only topics matching the learner grade with `status = 'Published'`.
5. `learner.lessons` calls `mb_learner_lessons`; `learner.questions` calls `mb_learner_questions`. These service-role-only RPCs enforce learner/topic/lesson access and published content.
6. `learner.submitAnswer` calls `mb_submit_answer`, which checks the active learner session and requires the question, lesson and topic all to be Published before recording an attempt.
7. `learner.progress` reads learner progress. The caregiver's separate authenticated `caregiver.topicProgress` and `caregiver.progress` actions return progress only for the authenticated caregiver's linked learners.

The Edge Function uses the service role only server-side; browser requests do not receive the service key. Learner requests use a scoped learner-session token, while caregiver requests use the caregiver bearer session. Browser roles do not directly execute the trusted learner RPCs.

## Demonstration route added

Open **`/demo`** (also linked from the welcome page as “Try interactive demonstration”).

This is a clearly labelled, synthetic demonstration with a sample learner, Grade 4 division topic, lesson explanation, English terms, worked example, two practice questions and a caregiver progress view. Correct/incorrect attempts update the caregiver view immediately; the demo can be reset.

**Isolation boundary:** this demonstration uses in-memory React state only. It does not call Supabase, create accounts, write learner records, persist progress, or alter curriculum publication. The sample Sepedi text is illustrative and is not approved for teaching or curriculum use. It demonstrates the product interaction and caregiver feedback loop, not the authenticated hosted API.

## Automated learner journey verification

The disposable CI database fixture in `supabase/tests/practice_progress_acceptance.sh` now verifies the backend content-to-progress path with synthetic UUIDs and rows created only in the isolated CI database:

- Published topic is visible to the learner catalogue path.
- `mb_learner_lessons` returns the published lesson for the linked learner.
- `mb_learner_questions` returns the published practice question.
- A correct and an incorrect answer are submitted through `mb_submit_answer`.
- Learner progress and linked-caregiver topic progress both report 2 attempts, 1 correct and 50% accuracy.
- The fixture is removed by the test cleanup trap.

This validates the database functions and progress aggregation with disposable published fixture content. It is not a claim that the live hosted Edge Function, a real authenticated browser session, or a hosted caregiver refresh has been manually exercised end-to-end.

## Latest CI verification

The current implementation commit `d2d657f08b301abb00e3313b37870fbe78303ce9` passed both required GitHub Actions jobs in [CI run 47076194608](https://github.com/Bao992/MathsBridge/actions/runs/47076194608):

- **Verify application:** npm audit reported zero vulnerabilities; ESLint, TypeScript type-check, all 87 tests across 14 test files, and the production build passed.
- **Verify database migrations and security:** isolated Supabase startup, clean replay of every migration, database security assertions, Auth confirmation/recovery/secure email-change checks, concurrent idempotent answer submissions, concurrent topic archive/learner reads, published-fixture topic/lesson/question retrieval, correct and incorrect answer submissions, learner progress and linked-caregiver progress checks, and clean shutdown all passed.
- The frontend demo suite has three lifecycle tests, including a correct answer followed by an incorrect answer and verification that caregiver progress reports 2 attempts, 1 correct and 50% accuracy. Incorrect-answer feedback is rendered once; correct feedback retains the Sepedi success message.
- The database acceptance fixture printed: `PASS: disposable published fixture accepted correct and incorrect attempts; learner and linked-caregiver topic progress both report 2 attempts, 1 correct, 50% accuracy.`

**Preview status:** Vercel returned a deployment rate-limit failure for this head (`retry in 24 hours`). CI is green, but no new Preview deployment was produced for commit `d2d657f`; do not treat this commit as newly deployed or claim a new Preview URL.

## Other implemented workflows

- Responsive welcome, caregiver registration, login, email verification, password recovery and account settings.
- Explicit adult/guardian attestation and server-authoritative Privacy Notice acceptance.
- Caregiver dashboard, learner profile creation, one-time pairing, learner PIN reset and unlink/session revocation.
- Learner pairing and PIN sign-in, topic/lesson/practice workspace, progress views and lesson feedback.
- Caregiver-facing linked-learner overview and home-activity/progress context.
- Supabase schema, migrations, access controls and trusted learner API operations.

## Important limitations — disclose clearly

- The curriculum inventory contains 14 draft topics, 14 draft lessons, 91 draft practice questions and 14 draft home activities across Grades 4–7. **All remain Draft and are not available in the authenticated learner catalogue.**
- Sepedi lesson content is placeholder or unreviewed initial translation. Qualified Sepedi language review and Mathematics/CAPS review are outstanding.
- The new `/demo` route is a frontend-only synthetic demonstration; it must not be represented as authenticated persistence or live API acceptance.
- The complete hosted lesson → practice submission → caregiver progress-refresh journey has not been manually verified with an authorised browser session and approved learner-facing content.
- Authenticated screenshot comparison against all approved design references, full manual keyboard/screen-reader acceptance, safeguarding/security sign-off and shared-development migration-provenance reconciliation remain open.
- Supabase leaked-password protection is disabled on the current Free plan. Local password validation does not prove hosted server-side enforcement.
- PR #7 and PR #8 are open, Draft and unmerged. The work has not been approved for Production release.

## Demonstration and application routes

- `/` — welcome experience and demonstration entry.
- `/demo` — interactive synthetic learner → lesson → practice → caregiver progress demonstration; no sign-in required.
- `/sign-up` — caregiver registration and Privacy Notice.
- `/login` and `/reset-password` — caregiver authentication and recovery.
- `/caregiver` — caregiver dashboard and linked learner management.
- `/learner` — real learner pairing/PIN sign-in and authenticated learning workspace.
- `/settings` — caregiver account and privacy settings.

Authenticated routes require an authorised development test account. Do not include credentials, PINs, service-role keys or private environment variables in an assessment submission.

## Pull requests

- [PR #7 — caregiver authentication and profile shell](https://github.com/Bao992/MathsBridge/pull/7)
- [PR #8 — learner overview and acceptance](https://github.com/Bao992/MathsBridge/pull/8)

Both PRs are stacked, open, Draft and unmerged. The CI evidence above is for the current PR #8 head.

## Security and release boundary

- Hosted Supabase leaked-password protection remains disabled on the Free plan. Repository configuration and client-side validation do not prove hosted server-side enforcement; client validation can be bypassed. This remains a release gate unless resolved and verified or explicitly accepted.
- The Supabase advisor flags the authenticated SECURITY DEFINER privacy-consent RPC. Existing review found caregiver binding to `auth.uid()`, pinned empty `search_path`, exact notice-version and guardian-attestation checks, and private receipt writes. Retain for security sign-off; do not casually change grants.
- Duplicate logical migration-history entries remain in the shared development project. Do not edit the migration ledger ad hoc.
- Private-schema RLS warnings were checked against schema exposure and table ACLs; no direct browser-role table access was found in the inspected configuration. RLS remains a defense-in-depth review item.
- No Production deployment, curriculum publication, production-data mutation, hosted Auth configuration change, plan/billing change, or migration-ledger repair was performed. CI and the synthetic demonstration do not constitute product-owner acceptance, curriculum approval, safeguarding sign-off or Production-release approval.

## Assessment statement

This handoff describes implementation and automated verification evidence available as of 3 December 2026. The synthetic demonstration makes the learner-to-caregiver interaction inspectable without changing the published curriculum. It is not a claim of full curriculum completion, independent accessibility or security certification, authenticated hosted end-to-end acceptance, or Production readiness. Outstanding work is disclosed rather than represented as complete.
