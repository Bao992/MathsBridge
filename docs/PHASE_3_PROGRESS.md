# Phase 3 progress — caregiver authentication and learner overview

**Status:** Phase 3 implementation and automated validation are complete for the current scope. Basic responsive overflow checks are complete; authenticated caregiver acceptance and pixel-level visual comparison remain outstanding. PRs remain separate, open, draft and unmerged.

- PR #7 — caregiver authentication/profile shell: https://github.com/Bao992/MathsBridge/pull/7
- PR #8 — learner overview acceptance, stacked on PR #7: https://github.com/Bao992/MathsBridge/pull/8

## Implemented

- Caregiver signup with full name, email, password confirmation, adult/guardian attestation and explicit Privacy Notice acceptance.
- Email confirmation callback, caregiver login, session refresh, password recovery and password update.
- Caregiver dashboard/settings, linked learner management, logout confirmation and protected navigation.
- Server-authoritative consent checks and guardian attestation receipts.
- Secure email-change callback handling with confirmation on both addresses.
- Learner overview cards showing latest attempted topic, last activity and practice accuracy.
- Learner sign-in remains PIN-protected; PIN reset, unlink and profile ID controls are secondary.
- SPA fallback routing for direct navigation on Vercel.
- Database security hardening: browser-role execution revoked from the caregiver trigger helper; learner identity helper search path pinned; optional legacy `public.rls_auto_enable()` revoked when present without making clean installs depend on it.

## Automated validation

- Latest successful GitHub Actions run: [46905128080](https://github.com/Bao992/MathsBridge/actions/runs/46905128080), on documentation commit `4742545b397339df318c03b25056d92fda1f8c78`; both **Verify application** and **Verify database migrations and security** passed.
- Latest application-code CI validation: run `46904460877` on `6a2d269856aa6bb33ddb4e6fcc82d14b6339b6c8`; both required jobs passed. The later commits `4742545...` and `17fc1f...` are documentation-only; no workflow run was returned for the current docs head `17fc1f89a5cc25de5b6925d59da77e5d399b359b`.
- Independent local validation on the current PR #8 head `17fc1f89a5cc25de5b6925d59da77e5d399b359b`: `npm ci`, lint, TypeScript type-check, 76 tests across 12 files, and production build all passed; dependency audit reported zero vulnerabilities.
- Nine local Vite routes returned HTTP 200: `/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver`, `/settings`, and `/auth/callback`.
- These checks validate the tested code in local/isolated environments, not production certification. Do not describe the current docs head as having a fresh CI run.

## Development environment and preview

- Supabase project `MathsBridge-Dev` (`dffcsmeewndzatxhfort`) was rechecked on 2026-12-02 and is `ACTIVE_HEALTHY`.
- `learner-api` Edge Function is deployed and active. Smoke tests confirmed CORS preflight, unauthenticated caregiver rejection (401), and unknown-action rejection (404).
- Vercel project `mathsbridge` is linked to `Bao992/MathsBridge`.
- Latest checked preview deployment for current PR #8 head `17fc1f89a5cc25de5b6925d59da77e5d399b359b` (READY, preview target; not production): https://mathsbridge-bzglanxn0-bao-kekana-s-projects.vercel.app
- Stable preview alias used for Auth redirect allowlisting: https://mathsbridge-git-phase3-learner-ove-5be8a4-bao-kekana-s-projects.vercel.app
- Local route checks returned HTTP 200 for `/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver`, `/settings`, and `/auth/callback`. These were local Vite checks, not remote authenticated browser journeys.
- Remote preview requests were redirected to Vercel Authentication, so authenticated browser acceptance has not been completed. No pixel-level comparison against the supplied design references has been completed.
- Public Supabase URL and publishable/anon key are used in the browser. The service-role key must remain server-side only.
- No production deployment or production database change has been made.

## Manual acceptance still required

1. **Caregiver authentication:** One caregiver account in MathsBridge-Dev is confirmed, but the user's previous sign-in returned “Email or password is incorrect.” A password-reset attempt hit Supabase's built-in email rate limit. Redirect configuration has since been updated to the hosted preview, with `/reset-password` and `/auth/callback` allowlisted. After the rate limit clears, perform one fresh recovery request and complete reset → sign-in. Do not repeatedly request emails while rate-limited. Never ask the user to share passwords or token-bearing URLs.
2. **Authenticated caregiver journey:** Verify privacy consent, dashboard, learner creation, pairing-code issue/redeem, learner PIN login and caregiver progress after successful caregiver sign-in.
3. **Visual acceptance:** Compare remaining S2, S3, S10, S11, S12 and M1 references at desktop/mobile sizes. Route HTTP checks are not screenshot acceptance.
4. **Content approval:** Starter content requires qualified Sepedi and Mathematics/CAPS review before production.

## Product and safety boundaries

- Editable language/instruction-mode preferences remain outside v1 pending an approved PRD change.
- Do not add caregiver account deletion or learner-data deletion until retention, ownership and safeguarding policy is approved.
- Keep learner PIN protection and server-authoritative caregiver consent checks intact.
- The authenticated SECURITY DEFINER privacy-consent RPC is intentionally callable by signed-in caregivers; retain its validation and ownership checks.
- Leaked-password protection remains disabled in the development Auth settings and must be enabled and verified before production. The current security scan also reports the consent SECURITY DEFINER RPC as callable by authenticated users; this is intentional for the server-authoritative caregiver consent flow and must retain its validation and ownership checks.
- Do not merge either PR, deploy production, or modify production data without explicit authorization.
- Do not claim final visual acceptance or production readiness until the manual journeys and product gates above are complete.


## Acceptance update — 2026-12-03 (supersedes earlier pending-authentication notes)

### Confirmed manually in the hosted preview

The user completed the previously outstanding caregiver and learner acceptance sequence on the preview deployment:

- Caregiver account sign-in succeeded.
- Caregiver dashboard and Profile/Settings were opened successfully.
- Learner creation and pairing-code generation completed for a Grade 4 test learner.
- Learner pairing and four-digit PIN sign-in succeeded.
- Learner dashboard opened with the expected learner identity and grade.
- Refreshing the learner dashboard retained the learner session.
- Caregiver PIN reset succeeded and the learner's current session was revoked, with the confirmation message displayed.
- The learner then signed in again and returned to the expected learner dashboard.
- The learner overview correctly reports no lessons available for Grade 4. This is expected while Grade 4 lesson content remains Draft; the interface does not expose unpublished lessons.

These steps verify the main caregiver-to-learner pairing lifecycle in the hosted preview. They do not yet verify an actual practice attempt or learner progress calculation from completed work.

### Current automated and deployment verification

- PR #8 head: `e6e9186ecb7d875c1046473bec8e925cf2319075`.
- GitHub Actions run [46989415720](https://github.com/Bao992/MathsBridge/actions/runs/46989415720) passed both **Verify application** and **Verify database migrations and security** for that exact head.
- The Vercel preview for that exact commit is READY: https://mathsbridge-n4ah0xcf2-bao-kekana-s-projects.vercel.app
- Remote SPA route smoke checks returned HTTP 200 for `/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver`, `/settings`, and `/auth/callback`. These checks confirm route delivery, not complete UI or authentication behavior.
- PR #8 remains open and draft. No merge, production deployment, or production database mutation has occurred.

### Remaining release gates

1. Complete visual comparison of S2, S3, S10, S11, S12 and M1 at the approved desktop and mobile reference sizes. The user screenshots confirm several real journeys, but do not constitute a full pixel-level responsive audit.
2. Verify practice submission and caregiver progress reporting with reviewed, appropriately published test content. Do not publish current Draft content just to complete this test.
3. Obtain qualified Mathematics/CAPS and Sepedi language review before curriculum publication.
4. Enable and verify Supabase Auth leaked-password protection before production.
5. Complete final security and safeguarding review. Account deletion/data-retention workflows remain out of scope until policy is approved.

The earlier notes above describing caregiver sign-in and the pairing journey as still outstanding are superseded by this dated update. All production, merge, and curriculum-publication gates remain unchanged.


## Follow-up acceptance work — 2026-12-03

### Responsive source review (not visual sign-off)

Reviewed the current `src/pages/AccountPages.css` and the account-page JSX structure on the PR branch.

- Authentication cards retain a narrow max-width and use fluid `clamp()` sizing for padding and headings.
- Caregiver workspace expands to a 920px maximum and uses a wider desktop learner-creation grid at 760px and above.
- At 560px and below, the learner-creation grid collapses to one column, caregiver toolbar controls wrap, learner controls become full-width, and the progress cards adjust alignment.
- Learner context uses an auto-fit grid with a two-column mobile override; primary learner action becomes full-width on small screens.
- Focus-visible treatments are present for key form and action controls, and reduced-motion preferences are respected.

This is a source-level responsive review only. It does **not** establish screenshot-based visual acceptance at S2, S3, S10, S11, S12 or M1. The available remote desktop could be reopened, but its Chromium launcher is a Snap stub and Chromium is not installed in that environment. No browser screenshot or pixel comparison was therefore claimed. The authenticated visual pass still requires a functioning browser session and the approved design-reference images.

### Migration-ledger reconciliation finding

A read-only query of MathsBridge-Dev showed the Grade 4 Division and Grade 4 Patterns logical seed migrations recorded under earlier version stamps (`20261203011900` and `20261203011928`) as well as the current branch's migration stamps (`20261203013000` and `20261203013500`). Content inspection found one Draft lesson, one home activity and the expected question set per queried topic. The exact current PR head's clean-database migration CI passed.

No migration history was rewritten and no seed migration was replayed against the shared development database. Treat this as environment provenance/history drift to reconcile with a controlled, reviewed migration-ledger procedure; do not delete rows from `supabase_migrations.schema_migrations` or rerun seed scripts as an ad hoc repair.

### Current boundary

No production changes, PR merge, draft publication, Auth configuration change, or migration-ledger repair was performed. Continue to require authenticated visual acceptance, approved curriculum review, practice/progress verification using approved content, and final security/safeguarding sign-off.


## Follow-up verification and caregiver session-expiry fix — 2026-12-03

- Updated the README to reflect the manually verified hosted-preview caregiver-to-learner lifecycle and the current draft/release boundaries.
- Code review found that password sign-in stored `expires_at` without calculating a fallback when the Supabase GoTrue response supplied only `expires_in`. The session refresh helper treats a missing expiry as indefinitely valid, which could leave an expired caregiver access token unrefreshed.
- Fixed `src/app/auth.ts` to calculate an absolute expiry from `expires_in` (with a one-hour fallback), matching the signup token handling. Added a regression test in `tests/unit/auth-lifecycle.test.ts` for the `expires_in`-only response.
- Latest exact-head commit: `f1125e4af40bba620b32d363d0bdeeae412b4de5`.
- GitHub Actions run [47016084510](https://github.com/Bao992/MathsBridge/actions/runs/47016084510) passed both jobs: application verification and database migration/security verification. This includes dependency audit, lint, TypeScript, unit tests (including the new expiry regression test), production build, clean migration application, security assertions, Auth email-flow tests and database concurrency tests.
- Exact-head Vercel preview is READY: https://mathsbridge-phjax6tl4-bao-kekana-s-projects.vercel.app. The nine SPA routes `/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver`, `/settings` and `/auth/callback` all returned HTTP 200. The current JS and CSS bundle assets also returned HTTP 200 with their expected content types.
- Read-only MathsBridge-Dev curriculum inventory: 14 Draft topics, 14 lessons, 91 practice questions and 14 home activities across Grades 4–7. No queried topic is Published. Do not expose or publish these drafts until qualified Sepedi and Mathematics/CAPS review.
- Supabase security scan still reports leaked-password protection disabled and the authenticated `public.mb_accept_privacy_notice(text, boolean)` SECURITY DEFINER function. The latter is intentionally used for server-authoritative caregiver consent and must retain its current identity/version/guardian-attestation checks. The leaked-password setting remains unavailable on the current plan and must be resolved before production.
- PR #8 remains open and draft, stacked on PR #7. No merge, production deployment, production database mutation, Auth setting change or curriculum publication has occurred.


## Follow-up CI and preview confirmation — 2026-12-03

- The documentation-only PR head `4c250f732999e68b09475e428b9a1137cdebd473` completed GitHub Actions run [47016420706](https://github.com/Bao992/MathsBridge/actions/runs/47016420706) successfully. Both application and database migration/security jobs passed.
- The application job passed dependency audit, lint, TypeScript type-check, unit tests and production build. The isolated database job started a clean Supabase instance, applied every migration, passed database security assertions, verified Auth confirmation/recovery/secure email-change messages, and passed concurrent idempotent submission and topic archive/learner-read checks.
- The exact documentation-head Vercel preview is READY: https://mathsbridge-3p6k2i4p0-bao-kekana-s-projects.vercel.app. All nine SPA entry routes returned HTTP 200 across the current preview and its immediately preceding code-identical preview; the root, caregiver and learner routes were checked on the current deployment, and the other six routes were also checked on that same deployment.
- These HTTP checks establish static SPA entry delivery only. They do not replace an authenticated browser journey, runtime interaction testing, or screenshot-based design comparison.
- PR #8 remains open, draft and unmerged, and remains stacked on PR #7. No production deployment or database mutation, curriculum publication, or migration-ledger repair was performed.


## Security-boundary regression and local browser smoke check — 2026-12-03

- Read-only audit of all public-schema `SECURITY DEFINER` functions in MathsBridge-Dev found that the only function executable by `authenticated` is the intentionally exposed `public.mb_accept_privacy_notice(text,boolean)`. No listed public-schema definer function is executable by `anon`; the internal learner and caregiver functions are restricted to `service_role` or database-owned trigger paths. All inspected functions pin an explicit `search_path`.
- Inspected the live consent RPC definition: it derives the caregiver from `auth.uid()`, requires the exact current notice version, requires explicit guardian attestation, updates only the row whose caregiver ID matches the caller, and writes a receipt to the private consent table. The linter warning is retained as a documented intentional API boundary, not dismissed as harmless without review.
- Strengthened `supabase/tests/security_assertions.sql` to assert the consent RPC remains SECURITY DEFINER with an empty search path, is executable by authenticated caregivers but not anon, and retains caller identity, notice-version, guardian-attestation and caregiver-row ownership checks. The exact assertion block was also executed read-only against MathsBridge-Dev and passed.
- GitHub Actions run [47017217322](https://github.com/Bao992/MathsBridge/actions/runs/47017217322) passed both jobs on commit `7e81a540a53a3fa189de96ab97e2ea1db6fcb420`: application audit/lint/type-check/unit tests/build and the full isolated Supabase migration/security/Auth/concurrency suite, including the strengthened assertion.
- A fresh local checkout of that exact branch head was built successfully. Chromium browser smoke checks rendered the home and caregiver login screens at desktop size and the login screen at a 390px mobile screenshot width. Additional layout probes showed no horizontal overflow at 560, 768, 1024 and 1280 CSS-pixel viewports; this local unauthenticated check is not a substitute for authenticated learner/caregiver journey testing or pixel-level comparison to the approved design references. The headless browser's minimum layout viewport clamped the 360/390 probe run to 500px, so those two widths are not counted as measured overflow passes.
- The hosted Vercel preview is protected by Vercel Authentication and redirected the browser to Vercel login. No credentials or protection bypass were attempted. Browser-level acceptance against the hosted preview therefore remains dependent on an authorised reviewer session.
- Current Supabase advisor warnings remain: leaked-password protection disabled on the current plan, and the intentional authenticated consent SECURITY DEFINER RPC. No Auth setting change, production mutation, merge, curriculum publication, or migration-ledger repair was performed.


## Latest exact-head verification — 2026-12-03

- Current PR #8 head at the time of this verification: `983afdd747dbebc89474c8828718b1f6f63865b9`.
- GitHub Actions run [47017707878](https://github.com/Bao992/MathsBridge/actions/runs/47017707878) passed both required jobs on that exact commit.
- Application verification passed dependency audit summary, lint, TypeScript type-check, unit tests and production build.
- Database verification passed clean isolated Supabase startup, application of every migration, database security assertions (including body-specific caregiver-consent RPC checks), Auth confirmation/recovery/secure email-change email tests, concurrent idempotent answer-submission tests, concurrent topic archive/learner-read tests, and database shutdown.
- The exact-head Vercel preview is READY: https://mathsbridge-fzc8qdx20-bao-kekana-s-projects.vercel.app. All nine SPA routes and the current JS/CSS assets were previously checked for successful HTTP delivery. The hosted preview remains protected by Vercel Authentication; route delivery does not establish authenticated UI acceptance.
- No unresolved Vercel toolbar feedback threads were found for the Phase 3 branch.
- PR #7 and PR #8 remain open, draft and unmerged. PR #8 remains stacked on PR #7.
- The successful automated run closes the previously pending CI gate. It does not close the remaining manual visual acceptance, approved-content practice/progress verification, qualified Sepedi and Mathematics/CAPS review, leaked-password protection, final safeguarding/security review, or development migration-provenance reconciliation.
- No production deployment or production database mutation, curriculum publication, migration-ledger repair, or PR merge was performed.



## Latest exact-head verification and origin-policy fix — 2026-12-03

- Current PR #8 head: `650c762fde67de9b217381b35106ef8fab216095`.
- GitHub Actions run [47019938204](https://github.com/Bao992/MathsBridge/actions/runs/47019938204) completed successfully on that exact head.
- Application verification passed dependency audit, lint, TypeScript type-check, unit tests (including learner API origin-policy regression tests), and production build.
- Database verification passed isolated Supabase startup, clean application of every migration, database security assertions, Auth confirmation/recovery/secure email-change email checks, concurrent idempotent answer submissions, concurrent topic archive/learner reads, and clean database shutdown.
- The learner API origin guard was corrected so response helpers are initialized before rejecting untrusted origins. The origin allowlist was extracted into a pure helper with regression tests. A follow-up integration correction passes the configured canonical `APP_ORIGIN` to the shared CORS-header builder so the same allowlist is enforced when constructing response headers.
- PR #8 remains open and draft. The branch has not been merged. This CI result does not complete the manual release gates listed below.
- Outstanding release work remains: screenshot comparison against approved design references; practice/progress verification using reviewed test content; qualified Sepedi and Mathematics/CAPS review; leaked-password protection availability and configuration before production; final safeguarding/security sign-off; and controlled reconciliation of shared development migration-history provenance.
- No production deployment, production database mutation, curriculum publication, migration-ledger repair, or PR merge was performed.


## Exact-head CI and hosted preview confirmation — 2026-12-03 (latest)

- Current PR #8 head: `769b1bcaeccb26a2177699f27f60a98943eb257d`.
- GitHub Actions run [47022233361](https://github.com/Bao992/MathsBridge/actions/runs/47022233361) completed successfully on that exact commit. Both required jobs passed.
- Application job: dependency audit summary, lint, TypeScript type-check, unit tests (including the learner-practice-to-caregiver-progress acceptance test), and production bundle build all passed.
- Database job: clean isolated Supabase startup, all migrations applied, security assertions, Auth confirmation/recovery/secure email-change email checks, concurrent idempotent answer submissions, concurrent topic archive/learner reads, and database shutdown all passed.
- Exact-head Vercel preview deployment is READY: https://mathsbridge-ha3n2fdn1-bao-kekana-s-projects.vercel.app. It targets the preview environment and corresponds to the exact PR #8 head above.
- Hosted delivery checks on that deployment returned HTTP 200 for `/`, `/login`, `/learner` and `/caregiver`; the JavaScript and CSS bundle assets also returned HTTP 200. These checks establish static SPA entry and asset delivery only. They do not establish authenticated runtime journeys or screenshot-based visual acceptance.
- No unresolved Vercel toolbar feedback threads were found for the Phase 3 branch.
- PR #7 and PR #8 remain open, draft and unmerged. PR #8 remains stacked on PR #7.
- Remaining gates are unchanged: authenticated visual acceptance; practice/progress verification with reviewed test content; qualified Sepedi and Mathematics/CAPS review; leaked-password protection resolution before production; final safeguarding/security sign-off; and controlled development migration-provenance reconciliation.
- No production deployment or production database mutation, curriculum publication, migration-ledger repair, or PR merge was performed.


## Latest exact-head CI and hosted preview verification — 2026-12-03

- Current PR #8 head: `ac1efd1f36ebd9f8e75371b317920ffcb7eef630`.
- GitHub Actions run [47022861278](https://github.com/Bao992/MathsBridge/actions/runs/47022861278) completed successfully on that exact head; both required jobs passed.
- Exact-head Vercel preview is READY: https://mathsbridge-565c51oz9-bao-kekana-s-projects.vercel.app.
- Hosted SPA entry routes `/`, `/login`, `/learner`, `/caregiver`, `/settings` and `/auth/callback` returned HTTP 200. The current JavaScript and CSS assets also returned HTTP 200 with expected content types.
- Vercel reported no runtime error clusters in the preceding 24 hours and no unresolved toolbar feedback threads for this branch.
- This is delivery-level verification, not an authenticated browser journey or real hosted practice/progress acceptance. Screenshot-based comparison against S2, S3, S10, S11, S12 and M1 remains outstanding.
- PR #7 and PR #8 remain open, draft and unmerged. No production deployment, production database mutation, curriculum publication, migration-ledger repair or PR merge occurred.


## Latest Phase 3 owner acceptance and practice/progress verification — 2026-12-03

- Current branch head before this evidence update: `4d5c5c290a32927d4668112d6f856b02c13bffab`.
- GitHub Actions run [47030513056](https://github.com/Bao992/MathsBridge/actions/runs/47030513056) completed successfully on that exact PR #8 head. Application verification and database migration/security verification both passed.
- The database job now runs `supabase/tests/practice_progress_acceptance.sh` against the disposable CI Supabase database. It creates a synthetic, CI-only published fixture, submits one correct and one incorrect answer through `mb_submit_answer`, and asserts that both learner and linked-caregiver topic progress report 2 attempts, 1 correct, and 50% accuracy. The fixture is cleaned up automatically and is not deployed to learner-facing environments.
- Owner browser acceptance on the Vercel preview: caregiver dashboard loads with the linked Grade 4 learner; learner sign-in succeeds; learner dashboard renders and remains available after refresh; caregiver dashboard shows linked learner progress at zero attempts.
- The learner catalogue currently says no lessons are available for this grade because all Grade 4 topics remain Draft. Therefore a real hosted learner UI practice attempt and resulting caregiver dashboard refresh remain blocked by the intentional curriculum review/publication gate.
- This separates the evidence accurately: database RPC and learner/caregiver progress calculation are now exercised end-to-end in isolated CI; the browser-level lesson/practice journey against reviewed hosted content is not yet verified.
- Current exact-head preview opened by the owner: `https://mathsbridge-gtwdhf1rg-bao-kekana-s-projects.vercel.app`. The owner provided screenshots of the welcome page, learner pairing/login, learner dashboard and caregiver dashboard.
- PR #7 and PR #8 remain open and draft. No merge, production deployment, production data mutation, curriculum publication, or migration-ledger repair was performed.


## Submission execution update — 2026-12-03

- The latest PR #8 implementation/documentation head before this update, `a312968cd86fd8641780b6e754f46b3fbb30ac42`, passed GitHub Actions run [47031820093](https://github.com/Bao992/MathsBridge/actions/runs/47031820093). Both application verification and database migrations/security verification completed successfully.
- The engineering handoff at `docs/PHASE_3_SUBMISSION_HANDOFF.md` was corrected to record that exact successful run and no longer describes its CI as pending.
- This progress-document update is a documentation-only commit. Its own CI run is [47033301492](https://github.com/Bao992/MathsBridge/actions/runs/47033301492) and was queued when recorded; verify its final result before treating this newest documentation head as CI-verified.
- This update does not close the remaining product/release gates listed above. In particular, visual reference comparison, qualified Sepedi and Mathematics/CAPS review, hosted practice-to-caregiver progress acceptance using reviewed test content, final safeguarding/security sign-off and controlled development migration-provenance reconciliation remain open.
- PR #7 and PR #8 remain open, draft and unmerged. No production deployment, production data mutation, curriculum publication or migration-ledger repair was performed.


## Latest consent-flow regression verification — 2026-12-03

- PR #8 head `92341ef9cf27e777d1c18ccc725377b1a442b115` passed GitHub Actions run [47034071613](https://github.com/Bao992/MathsBridge/actions/runs/47034071613). Both Verify application and Verify database migrations and security completed successfully.
- The application regression test now waits for the asynchronous caregiver consent-status request after immediate signup, while retaining the required signup → consent-write ordering assertion. No consent enforcement or server-side authorization was weakened.
- The isolated database migration/security job also passed on this exact head.
- PR #8 remains open and draft. No merge, production deployment, production data mutation, curriculum publication or migration-ledger repair was performed.
- Remaining product/release gates are unchanged: reviewed test content for hosted lesson/practice acceptance, visual reference comparison, qualified Sepedi and Mathematics/CAPS review, final safeguarding/security sign-off and controlled migration-provenance reconciliation.


## Development security and curriculum gate audit — 2026-12-03

- Read-only inspection of active Supabase development project `dffcsmeewndzatxhfort` confirmed 14 topics, 14 lessons, 91 practice questions and 14 home activities; every record remains Draft. No curriculum status was changed.
- Supabase security issue check reports leaked-password protection disabled (warning). This remains an open production-readiness item; it was not enabled or bypassed.
- The only reported authenticated SECURITY DEFINER warning is `public.mb_accept_privacy_notice(text, boolean)`. It is an intentional browser-callable consent endpoint, constrained to the authenticated caregiver, exact notice version and guardian attestation; the security assertion suite checks its pinned empty search_path and private receipt protections. Do not revoke this endpoint without replacing its intended flow.
- Supabase performance issue check returned no findings at warning severity.
- The live development migration ledger still has duplicate logical seed entries: `seed_grade4_division_draft` at versions `20261203010936` and `20261203011900`, and `seed_grade4_patterns_draft` at `20261203011026` and `20261203011928`. This is recorded for controlled provenance reconciliation only; no ledger or migration file was altered.
- This was a read-only audit. It does not close qualified content review, safeguarding sign-off, visual acceptance or hosted practice acceptance.


## Latest verification refresh — 2026-12-03

- Current PR #8 head: `681e42c6a2ce78607dd66d12412ac918a87fb26a`.
- [GitHub Actions run 47036019807](https://github.com/Bao992/MathsBridge/actions/runs/47036019807) completed successfully on this exact commit. Both **Verify application** and **Verify database migrations and security** passed.
- Vercel preview deployment for the same commit is READY: https://mathsbridge-a823298cc-bao-kekana-s-projects.vercel.app (deployment `dpl_EZ7whMqQcaqowbZjUXneoWvo8R5U`). This is a Preview deployment, not Production.
- A source-level responsive/accessibility inspection is recorded in `docs/PHASE_3_RELEASE_READINESS.md`. It confirms responsive CSS patterns, focus-visible rules and reduced-motion support, but does not establish screenshot parity or assistive-technology acceptance.
- Authenticated visual comparison against S2, S3, S10, S11, S12 and M1 remains outstanding. A full browser accessibility audit and hosted lesson → practice → caregiver-refresh journey also remain outstanding.
- PR #7 and PR #8 remain open, Draft and unmerged. No merge, production deployment, curriculum publication, production data mutation or migration-ledger repair was performed.


## Latest exact-head engineering verification — 2026-12-03 (`6ce95a0`)

- Current PR #8 head `6ce95a07327b24ee09c441a3be82b9ba808d89e0` passed GitHub Actions run [47053487870](https://github.com/Bao992/MathsBridge/actions/runs/47053487870). Both required jobs completed successfully.
- Application verification passed dependency audit summary, lint, TypeScript type-check, unit tests and production bundle build.
- Database/security verification passed isolated Supabase startup, clean replay of every migration, database security assertions, Auth confirmation/recovery/secure email-change checks, concurrent idempotent answer submissions, concurrent topic archive/learner reads, and disposable published-fixture practice/caregiver-progress assertions. The isolated database shut down successfully.
- Exact-head Vercel Preview is READY: https://mathsbridge-h2wzrmquf-bao-kekana-s-projects.vercel.app (deployment `dpl_ALXoxdxth7ntdpcFnVg8SmBhEFkX`). Preview only; not Production.
- This closes automated engineering CI for this exact PR #8 head. It does not establish a real hosted UI practice attempt with approved curriculum, screenshot parity, or assistive-technology acceptance.
- Remaining gates: authenticated visual/responsive comparison against S2/S3/S10/S11/S12/M1; qualified Sepedi and Mathematics/CAPS review; product-owner decision on persisted language preference/translation workflow; leaked-password-protection resolution and final safeguarding/security sign-off; controlled shared-development migration-provenance reconciliation.
- PR #7 and PR #8 remain open, Draft and unmerged. No production deployment, curriculum publication, production-data mutation, Auth setting change or migration-ledger repair has occurred.


## Latest exact-head verification — 2026-12-03 (8dbb58f)

- Current PR #8 head: `8dbb58fbd86091ff8c6ffb41c68897e6428a6a60`.
- GitHub Actions [run 47056160622](https://github.com/Bao992/MathsBridge/actions/runs/47056160622) completed successfully on this exact head. Both required jobs passed.
- Application job: dependency audit summary, lint, TypeScript type-check, unit tests and production bundle build all passed.
- Database/security job: isolated Supabase startup, clean replay of every migration, database security assertions, Auth confirmation/recovery/secure email-change checks, concurrent idempotent answer submissions, concurrent topic archive/learner reads, disposable published-fixture practice/caregiver-progress assertions and clean shutdown all passed.
- Exact-head Vercel Preview is READY: https://mathsbridge-joyk4nokr-bao-kekana-s-projects.vercel.app (deployment `dpl_4SikymaN2Sa6toELpx96AGNH19sE`). Preview only; not Production.
- The latest test-only change replaced three weak signup fixture passwords with values meeting the implemented 12-character mixed-character policy; no validation or security check was weakened.
- Automated engineering verification is green. This does not resolve hosted leaked-password protection, which remains disabled on the current Supabase Free plan. Local config/client validation does not establish hosted server-side enforcement.
- Remaining gates: authenticated visual/responsive comparison against S2/S3/S10/S11/S12/M1; qualified Sepedi and Mathematics/CAPS review; hosted lesson/practice-to-caregiver-refresh acceptance using reviewed content; language-preference/translation-workflow decision; safeguarding/security sign-off; and controlled shared-development migration-provenance reconciliation.
- PR #7 and PR #8 remain open, Draft and unmerged. No Production deployment, curriculum publication, production-data mutation, hosted Auth configuration/plan change, or migration-ledger repair has occurred.


## Phase 3 independent-work completion update — 2026-12-03

The owner authorised all Phase 3 tasks that do not require their personal participation or external human qualifications, including applying the remaining content-gap migration to MathsBridge-Dev only.

- Applied `20261203021000_close_curriculum_review_gaps.sql` to MathsBridge-Dev only. Hosted migration history records `20261203102114_close_curriculum_review_gaps`.
- Grade 5 fractions worked examples now include comparing unlike denominators with equivalent fractions and same-denominator mixed-number addition/subtraction.
- Grade 4 quadrilateral question now explicitly describes a closed shape.
- Verified both updates on the hosted Dev database. All content remains Draft; zero topics Published; zero real reviewer approvals; no production changes.
- Ran read-only structural checks: 91/91 questions have four options, correct answer present in options, non-empty question and explanation; 14/14 lessons have worked examples and English terms; 14/14 home activities have title, materials and steps.
- Created `docs/PHASE_3_REVIEWER_PACK.md` with the topic inventory, independent-review requirements, discipline-specific checklists, per-topic sign-off templates, source references and release safeguards.
- Updated `docs/CURRICULUM_REVIEW_QUEUE.md` with deployment evidence, structural QA, current 2027 source findings and remaining external dependencies.

### What remains blocked by external people or source access

1. The exact Circular S19 of 2026 and amended Grade 6/7 2027 ATP files were not available through the public DBE circular index during this session. SAOU reports the amendments and lists member-only access to amended plans. The 2027 ATP listings for Grades 4–7 are known, but their exact page/week/hour/assessment contents were not extractable for full reconciliation here.
2. Qualified Mathematics/CAPS reviewer must independently moderate all 14 lessons, worked examples, 91 questions, answer keys, distractors, explanations, home activities and 2027 scope.
3. Qualified Sepedi reviewer must complete/review all 14 lesson Sepedi fields and approve the final conceptual equivalence and terminology.
4. Genuine approvals must be recorded by two different reviewers per lesson, tied to the exact final content fingerprint.

The remaining items are not software tasks that can be truthfully completed by an AI agent. No reviewer identities or approvals were fabricated, and no content was published.

**Current Phase 3 status:** the Dev technical publication gate and content-gap migration are deployed and verified; the automated structural QA and reviewer handoff are prepared. Phase 3 curriculum readiness remains blocked by the authoritative 2027 source files and independent qualified human moderation. Production release remains unapproved.


## AI-assisted curriculum audit and prototype-status disclosure — 2026-12-03

- Added [AI-assisted curriculum audit](PHASE_3_AI_ASSISTED_AUDIT.md), covering all 14 topics and 91 question records, arithmetic/key checks, grade-scope cautions, glossary and the 2027 ATP source limitations.
- Added development migrations `20261203030000_add_ai_assisted_sepedi_drafts.sql` and `20261203031000_remove_grade4_shape_scope_overreach.sql`. Both were applied to MathsBridge-Dev only. All 14 Sepedi lesson-explanation fields now contain AI-assisted, explicitly unverified drafts. The Grade 4 2-D-shapes worked example no longer introduces regular/irregular polygon classification beyond the stated scope.
- Added a visible prototype-status notice to the welcome page and a component test asserting that the unverified content and moderation limitations are disclosed.
- Hosted recheck: 14 Draft topics, 14 Draft lessons, 91 Draft questions, 14 Draft activities, 14 AI-assisted Sepedi explanation drafts, zero remaining translation placeholders, zero approvals and zero Published topics. All 91 questions have four options and contain their configured correct answer; no question or activity has missing required fields.
- Re-ran `supabase/tests/publication_gate_behavior.sql` and `supabase/tests/security_assertions.sql` against MathsBridge-Dev; both completed without assertion errors. The disposable publication fixture rolled back. The dual-review publication gate remains intact.
- The latest security advisor still reports the known private approval-table RLS-without-policy informational finding (intentional service-role-only access), the authenticated caregiver-consent SECURITY DEFINER warning (intentional endpoint with identity/version/guardian-attestation checks), and leaked-password protection disabled. The last item remains a pre-production configuration action; no Auth setting was changed.
- 2027 ATP page listings are public for Grades 4–7, but the embedded ATP PDFs and the amended Grade 6/7 documents under Circular S19 of 2026 were not retrievable page-by-page in this session. Exact 2027 term/week/hour/assessment reconciliation therefore remains incomplete and is not claimed as complete.
- The current schema has one Sepedi lesson-explanation field. Worked examples and practice question stems/options/feedback remain English-only; complete bilingual assessment coverage would require a separate schema/UI change.
- All content remains Draft. No qualified Mathematics/CAPS or Sepedi approvals were created. No Production database, deployment or content changes were made. PR #8 remains open and unmerged.


## Bilingual learner interface engineering update — 2026-12-03

- Added bilingual storage columns for topic titles/descriptions, lesson worked examples, question stems/options/feedback, and home-activity titles/materials/steps on MathsBridge-Dev.
- Extended the lesson content SHA-256 fingerprint to include all bilingual fields. Any subsequent edits to those fields therefore invalidate previously recorded review fingerprints.
- Added a database publication trigger that rejects publication while any required Sepedi topic, worked-example, question, option, feedback or home-activity field is missing or structurally incomplete.
- Extended the trusted learner lesson/question RPCs to return the Sepedi fields without returning the correct answer to the learner API.
- Kept scoring tied to the canonical English option value. Sepedi option labels are display-only and are aligned by array position; answer submission and idempotency still use the canonical option value.
- Extended answer feedback and learner home-activity RPCs to return Sepedi fields.
- Added a persistent English/Sepedi learner selector. Switching language does not reset the selected topic, lesson, current question, chosen answer, submission key or attempt state.
- Deployed learner-api version 4 to MathsBridge-Dev. No Production project was changed.
- Added a component test for switching language while an answer is selected and verifying that the canonical answer identifier is submitted.

**Important remaining limitation:** the new Sepedi fields have been added to the schema and API, but the current hosted inventory shows 0/91 translated question stems, 0/91 translated option sets, 0/91 translated feedback explanations, 0/14 translated worked examples, and 0/14 translated home activities. The interface safely falls back to English for fields not yet translated. This work therefore does not yet satisfy full bilingual content coverage and Phase 3 must not be marked complete.

All content remains Draft; no approvals or publication were created. Exact 2027 ATP reconciliation and independent Mathematics/CAPS and Sepedi review remain separate release gates.


## Verification checkpoint — 2026-12-03

- Latest branch head: `613ff9150802c6b8c43adf5a3b3725e5cf32cc1c`.
- Application CI on this exact head passed lint, TypeScript type-check, unit tests and production build.
- Database/security CI is still running its isolated Supabase startup and clean migration replay.
- The bilingual fingerprint-change and incomplete-Sepedi publication-block behavior were also tested directly against MathsBridge-Dev inside a rollback transaction; both assertions passed.
- Vercel could not create a deployment for this head because the team hit its daily API deployment limit (retry after 24 hours). Existing preview deployment is stale and is not final preview verification.
- Bilingual schema, trusted API and learner language switching are implemented. Canonical option values remain the scoring identifiers; answer result feedback changes language without losing the attempt.
- **Curriculum content remains incomplete:** current hosted counts are 0/91 Sepedi question stems, 0/91 Sepedi option sets, 0/91 Sepedi feedback explanations, 0/14 Sepedi worked examples, and 0/14 Sepedi home activities. All content remains Draft.
- Phase 3 is not closed. Do not move to final acceptance or Phase 4 until translation content is populated, CI database replay is green, and a current preview can be deployed and checked.
