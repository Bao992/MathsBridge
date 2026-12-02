# Phase 3 progress — caregiver authentication and learner overview

**Current status:** Implementation and automated validation are complete for the current Phase 3 caregiver shell and learner overview. Real-user acceptance and visual comparison remain in progress. Work is isolated on the stacked branches below; neither pull request is merged.

- PR #7 — caregiver authentication/profile shell: https://github.com/Bao992/MathsBridge/pull/7
- PR #8 — learner overview acceptance, stacked on PR #7: https://github.com/Bao992/MathsBridge/pull/8

## Implemented scope

- Caregiver signup with full name, email, password confirmation, adult/guardian attestation and explicit Privacy Notice acceptance.
- Email confirmation callback, caregiver login, refresh handling, password recovery and password update.
- Caregiver dashboard/settings, linked learner management, logout confirmation and protected navigation.
- Server-authoritative consent checks and guardian attestation receipts.
- Secure email-change callback handling with both-address confirmation.
- Learner overview cards showing latest attempted topic, last activity and practice accuracy.
- Learner-specific sign-in handoff remains PIN-protected; PIN reset, unlink and profile ID controls are secondary.
- SPA fallback routing for direct navigation on Vercel.

## Automated validation — latest PR #8 head

Latest head: `79796c990e364c76e8473e9d16bc2116ed59c4b2`.

GitHub Actions run [46841553051](https://github.com/Bao992/MathsBridge/actions/runs/46841553051) passed both required jobs:
- Application: dependency audit, lint, TypeScript type-check, unit/component tests and production build.
- Database/security: isolated clean database startup, all migrations, database security assertions, Supabase Auth confirmation/recovery/secure email-change tests, and concurrency tests for answer submissions and topic archive/learner reads.

This is automated validation against an isolated CI database. It is not production certification.

## Development backend and preview

- Supabase project `MathsBridge-Dev` (`dffcsmeewndzatxhfort`) is `ACTIVE_HEALTHY`.
- All 27 repository migrations are recorded in the development project.
- The `learner-api` Edge Function is deployed and active (version 1).
- Function smoke tests confirmed CORS preflight succeeds, unauthenticated caregiver access returns 401, and unknown actions return 404.
- Vercel project `mathsbridge` is linked to `Bao992/MathsBridge`.
- Latest known preview deployment is READY at https://mathsbridge-git-phase3-learner-ove-5be8a4-bao-kekana-s-projects.vercel.app and was built from the latest PR #8 head.
- Preview environment has the public Supabase URL and publishable/anon key; privileged service-role credentials are not exposed in the browser.
- User configured the Edge Function-only `MATHSBRIDGE_PAIRING_PEPPER` and `APP_ORIGIN` secrets in Supabase. Supabase-provided `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` are not manually duplicated.
- Live smoke tests confirmed the Edge Function is reachable and rejects unauthenticated caregiver requests as expected.

## Real-user acceptance still required

- One caregiver account exists in MathsBridge-Dev and is confirmed (`email_confirmed_at` is set). A subsequent manual login attempt showed “Email or password is incorrect”; the account/password combination still needs a successful user sign-in test.
- A password-reset attempt hit Supabase's built-in email rate limit. Do not repeatedly request reset messages. The development email-confirmation setting has not yet been changed; the user was asked to switch off Confirm email in the MathsBridge-Dev Email provider for development testing only.
- After the caregiver signs in, test authoritative privacy consent, caregiver dashboard, learner creation, pairing-code issue/redeem, four-digit learner PIN login, practice submission and caregiver progress.
- Complete responsive browser screenshot comparison against S2, S3, S10, S11, S12 and M1. User screenshots confirm several routes render, but automated screenshot comparison is not yet complete.
- S10 editable language/instruction-mode preferences remain out of v1 scope because the approved PRD does not define ownership, options or persistence. Do not add editable controls without an approved product change.

## Visual and product acceptance notes

- S2 signup contains guardian attestation and explicit privacy acceptance; visual density/header treatment still needs comparison.
- S3 learner overview hierarchy and latest-topic context are implemented; screenshot comparison remains outstanding.
- S10 supports email changes and privacy information; editable language/instruction preferences are excluded pending an approved PRD change.
- S11 login and recovery navigation are implemented; visual comparison remains outstanding.
- S12 has a dedicated privacy-safe password-reset flow; visual comparison remains outstanding.
- M1 logout confirmation/cancel behavior is implemented and tested; visual comparison remains outstanding.

## Safety and release gates

- PR #7 and PR #8 remain open, draft and unmerged.
- No production deployment has been performed.
- The development backend is separate from production; avoid production database changes.
- Keep learner PIN protection and server-authoritative caregiver consent checks intact.
- Caregiver account deletion and learner-data deletion remain out of scope until retention, ownership and safeguarding policy is approved.
- Starter content must not be published before qualified Sepedi and Mathematics/CAPS review.
- Do not claim final visual acceptance or production readiness until the remaining manual journey and product gates are complete.


## Additional development security hardening — 2 Dec 2026

- Added migration `20261202140000_restrict_internal_function_execution.sql` to revoke browser-role execution of internal caregiver/event-trigger helpers and pin `private.current_learner_id()` to an empty search path.
- Applied the migration to MathsBridge-Dev and verified that anon/authenticated cannot execute either internal helper, the learner helper has a pinned search path, and authenticated caregivers can still call the privacy-consent RPC.
- Extended `supabase/tests/security_assertions.sql` with regression assertions for those permissions and the pinned search path.
- Supabase security findings reduced: browser-executable internal helper warnings are cleared. Remaining warnings are (1) leaked-password protection disabled (Auth dashboard setting) and (2) the authenticated SECURITY DEFINER consent RPC, which is intentionally callable by a signed-in caregiver and enforces the current notice version plus guardian attestation.
- CI for the new migration and assertions is running on the updated Phase 3 branch. Do not treat the hosted development change as production deployment.


## 2026-12-02 CI migration correction

- Latest CI exposed a clean-database migration failure: `public.rls_auto_enable()` existed in the hosted development schema but is not created by any repository migration.
- Updated `20261202140000_restrict_internal_function_execution.sql` so clean installs do not depend on that legacy schema object; when the optional legacy helper exists in an older development database, the migration revokes browser-role execution from it.
- Updated `supabase/tests/security_assertions.sql` to validate the optional helper only when it exists, while continuing to require that `public.handle_new_caregiver()` is not executable by browser roles and remains executable by the database owner.
- The latest application CI job passed. The preceding database job failed on the missing optional helper before migrations/tests could complete. The corrected files are committed to the PR #8 branch; a fresh full CI result for the corrected head is still pending and must be checked before claiming database validation passes.


## 2026-12-02 final verification checkpoint

- Corrected clean-database compatibility for the optional legacy `public.rls_auto_enable()` helper and its regression assertion.
- Latest PR #8 head `b9c564c7eb09db0101881b19a2415a63872e8c7d` passed both GitHub Actions jobs in [run 46897714324](https://github.com/Bao992/MathsBridge/actions/runs/46897714324): `Verify database migrations and security` and `Verify application`.
- Latest Vercel preview `https://mathsbridge-rmmq4qscc-bao-kekana-s-projects.vercel.app` is READY. HTTP route checks returned 200 for `/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver`, `/caregiver/settings`, and `/auth/callback`. These are route-serving checks, not end-to-end authenticated browser tests.
- PR #7 and PR #8 remain open, draft, and unmerged. No production deployment or production database change was made.
- Remaining hosted development Auth warnings: leaked-password protection is disabled; `public.mb_accept_privacy_notice(text, boolean)` is SECURITY DEFINER and executable by authenticated users by design because the signed-in caregiver must submit an attested consent receipt. Keep the RPC's internal validation and ownership checks; do not revoke it without replacing the consent flow.
- Caregiver password recovery still needs one successful end-to-end test after the Supabase email rate limit clears. The reset request redirects to the app's `/reset-password` route; the reset handler accepts only a recovery token and updates the password through Supabase Auth. Do not repeatedly request emails while rate-limited.
