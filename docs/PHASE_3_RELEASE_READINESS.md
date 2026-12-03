# Phase 3 Release Readiness and External Review Pack

Last updated: 2026-12-03

## Current engineering evidence

- Phase 3 branch: `phase3/learner-overview-acceptance`.
- Latest documented head: `c617343c5f9904a3f73b93a68eee4d293528a319`.
- GitHub Actions run [47020455975](https://github.com/Bao992/MathsBridge/actions/runs/47020455975) completed successfully on that exact head.
- PR #7 and PR #8 remain open draft pull requests. No merge or production deployment is authorised by this checklist.
- Development curriculum inventory was queried read-only on 2026-12-03: 14 topics, 14 lessons, 91 practice questions and 14 home activities across Grades 4–7. All 14 topics are Draft.

## Acceptance evidence still required

### A. Learner practice to caregiver progress

Use a dedicated test caregiver and learner in the development environment, with approved test content only.

1. Record the learner's baseline topic and overall progress values in the caregiver dashboard.
2. Sign in as the learner and complete one known-correct practice question.
3. Confirm the attempt is recorded once and feedback matches the answer.
4. Return to caregiver view and refresh the learner's progress.
5. Confirm the overall attempt count, correct count, accuracy and last-activity timestamp update as expected.
6. Confirm the corresponding topic-level values update and are scoped to the correct learner.
7. Repeat with a known-incorrect answer and verify correct/incorrect counts and accuracy.
8. Confirm retrying a failed network request reuses the original idempotency key and does not duplicate an attempt.
9. Confirm a second learner and an unrelated caregiver cannot see this learner's records.

Record test date, environment, learner test ID (not learner name), before/after values, screenshots with personal data masked, and pass/fail for every step. Do not use real children's personal data for test evidence.

### B. Sepedi and CAPS content review

Every topic, lesson, question, worked example and home activity must be reviewed by qualified reviewers before publication.

Reviewer checks:
- Sepedi spelling, grammar, idiomatic phrasing and age-appropriate vocabulary.
- Mathematical correctness and consistency of terminology.
- CAPS alignment for the stated grade, term and topic.
- Worked-example steps are complete and understandable.
- Question wording is unambiguous; answer keys and explanations are correct.
- Difficulty and scaffolding are appropriate for Grades 4–7.
- Home activities are safe, practical, accessible and do not require costly materials.
- Translation preserves mathematical meaning rather than translating word-for-word.
- Any culturally specific example is respectful and locally understandable.

For each content item, record item ID, grade, reviewer role/qualification, review date, outcome, corrections required and approval reference. Keep content Draft until both language and subject/curriculum review are signed off.

### C. Safeguarding and security sign-off

- Review caregiver age/guardian attestation and privacy-notice consent wording and evidence.
- Confirm learner identifiers and PINs are not exposed in URLs, logs, analytics or client-visible errors.
- Verify PIN reset invalidates previous learner sessions and unlinking revokes access.
- Test caregiver/learner isolation, authorization boundaries and rate limits.
- Review retention, deletion, incident response and support escalation procedures for learner data.
- Confirm the privacy notice, consent wording and data-handling process have appropriate legal/privacy review.
- Resolve or formally accept the Supabase leaked-password-protection warning. Current development advisor reports this control is disabled.
- Review the authenticated SECURITY DEFINER consent RPC as an intentional API surface; retain the body-level identity, version and guardian-attestation checks and least-privilege grants.
- Re-run security advisors and attach the dated results to the release record.

### D. Hosted-preview visual acceptance

Compare the implemented desktop and mobile layouts with approved references S2, S3, S10, S11, S12 and M1.

For each reference, record:
- Viewport and browser.
- Screenshot of the matching route and state.
- Differences in layout, spacing, typography, colour, hierarchy and responsive behaviour.
- Severity and owner of any issue.
- Retest evidence after correction.

Authenticated preview testing must use an authorised account through the normal Vercel access flow. Do not bypass deployment protection or share credentials.

## Development migration-history reconciliation (read-only findings)

The development database migration ledger contains duplicate logical entries for:
- `seed_grade4_division_draft`: versions `20261203010936` and `20261203011900`.
- `seed_grade4_patterns_draft`: versions `20261203011026` and `20261203011928`.

The current Phase 3 branch contains canonical migration files:
- `20261203013000_seed_grade4_division_draft.sql`
- `20261203013500_seed_grade4_patterns_draft.sql`

This is a provenance discrepancy, not proof that duplicate content exists. A read-only content inventory previously found one logical content set per topic. Do not delete migration ledger rows, manually edit migration history, or replay seed scripts against the shared database.

Controlled reconciliation procedure:
1. Freeze ad hoc migration/seed execution against the shared development project.
2. Compare each historical ledger entry's SQL/source, commit and deployment provenance with the canonical branch migration files.
3. Compare stable topic/lesson/question/activity identifiers and row counts, including duplicate-key and orphan checks.
4. Have the database owner review and approve a written reconciliation plan.
5. Reconcile only through a reviewed, auditable migration procedure in a disposable clone first.
6. Verify the clone's schema, content counts, constraints and migration status.
7. Apply to shared development only after explicit approval and a recorded backup/rollback plan.
8. Re-run the complete database CI suite and retain before/after evidence.

No migration-history repair has been performed.

## Current advisor findings (development project)

- `auth_leaked_password_protection`: WARN; disabled.
- `authenticated_security_definer_function_executable`: WARN for `public.mb_accept_privacy_notice(text, boolean)`. This function is intentionally callable by authenticated caregivers; preserve its strict body checks and document the exception.
- Three INFO unused-index notices were returned for attempts and lesson-feedback indexes. Do not drop indexes without query-plan and workload evidence.

## Release decision

**Not ready for production release.** Release remains blocked on practice-to-progress acceptance, qualified Sepedi/CAPS review, safeguarding/security sign-off, authenticated visual acceptance, and controlled migration-provenance reconciliation. Curriculum publication, production changes, PR merges and production deployment require their own explicit approvals.


## Latest exact-head evidence — 2026-12-03

- Current PR #8 head: `769b1bcaeccb26a2177699f27f60a98943eb257d`.
- GitHub Actions run [47022233361](https://github.com/Bao992/MathsBridge/actions/runs/47022233361) completed successfully on that exact head. Both application and database migration/security jobs passed.
- Application verification passed dependency audit summary, lint, TypeScript, unit tests (including the learner-practice-to-caregiver-progress acceptance test), and production build.
- Database verification passed clean isolated migration replay, security assertions, Auth confirmation/recovery/secure email-change checks, concurrent idempotent submissions, concurrent topic archive/learner-read checks, and isolated database shutdown.
- Exact-head Vercel preview is READY: https://mathsbridge-ha3n2fdn1-bao-kekana-s-projects.vercel.app.
- Hosted delivery checks returned HTTP 200 for the root, login, learner and caregiver SPA routes, plus the JavaScript and CSS bundles. This is not authenticated browser acceptance, practice execution against hosted data, or visual sign-off.
- No unresolved Vercel toolbar feedback threads were found for the Phase 3 branch.
- PR #7 and PR #8 remain open, draft and unmerged. No production deployment, production database mutation, curriculum publication, migration-ledger repair or PR merge occurred.

### Release gate clarification

The new learner-to-caregiver progress test is an automated component integration test using mocked API responses and state. It verifies the UI hand-off and displayed metrics, but it is not a real authenticated hosted practice attempt. The practice/progress acceptance protocol in section A remains open and must be completed using reviewed test content; do not publish the current Draft curriculum merely to run this test.


## Latest exact-head verification — 2026-12-03 (ac1efd1)

- Current PR #8 head: `ac1efd1f36ebd9f8e75371b317920ffcb7eef630`.
- GitHub Actions run [47022861278](https://github.com/Bao992/MathsBridge/actions/runs/47022861278) completed successfully on that exact head. Both application and database migration/security jobs passed.
- The exact-head Vercel preview is READY: https://mathsbridge-565c51oz9-bao-kekana-s-projects.vercel.app (deployment `dpl_21VFwujHihDxXm2kq5Qw4RrGNdDa`).
- Hosted delivery checks returned HTTP 200 for `/`, `/login`, `/learner`, `/caregiver`, `/settings`, and `/auth/callback`. The JavaScript bundle (274,504 bytes) and CSS bundle (30,513 bytes) also returned HTTP 200 with the expected content types.
- Vercel reported no runtime error clusters in the preceding 24 hours and no unresolved toolbar feedback threads for this branch.
- These checks establish deployment readiness, SPA entry delivery and asset delivery only. They do not establish authenticated browser acceptance, a real hosted practice submission, caregiver progress recalculation, or screenshot-based visual acceptance.
- PR #7 and PR #8 remain open, draft and unmerged. No production deployment or database mutation, curriculum publication, migration-ledger repair, or PR merge occurred.
- Remaining release gates: authenticated practice-to-caregiver progress acceptance using approved test content; screenshot comparison against S2, S3, S10, S11, S12 and M1; qualified Sepedi and Mathematics/CAPS review; leaked-password protection resolution; final safeguarding/security sign-off; and controlled development migration-provenance reconciliation.


## Authenticated learner browser acceptance — 2026-12-03

- The owner completed a real browser login in the exact-head preview using an existing Grade 4 test learner and a caregiver-reset PIN. The learner dashboard rendered the learner greeting, Grade 4 Mathematics context, progress area and topic area. This verifies the hosted learner sign-in path through dashboard rendering.
- The learner dashboard displayed: no lessons are available for this grade yet. This is expected while Grade 4 curriculum topics remain Draft; it is a content publication gate, not a learner-authentication failure.
- No lesson/practice submission or caregiver progress update was verified in this browser session. Do not publish Draft content solely to force this acceptance test. Continue only after qualified Mathematics/CAPS and Sepedi review, followed by approval of a controlled test-content publication or a safe non-production test fixture.
- CI retry [47023561215](https://github.com/Bao992/MathsBridge/actions/runs/47023561215) completed successfully on commit `da245f75c2472f503297068f4a24a449690ec94f`; both application and database migration/security jobs passed.


## Caregiver dashboard browser acceptance — 2026-12-03

- The owner reopened the exact-head preview caregiver route after authenticating the Grade 4 test learner. The caregiver dashboard loaded in the existing caregiver session and showed the linked learner `Pairing Acceptance Test` with status `Ready to begin`.
- The caregiver dashboard showed no topic activity and no practice yet for that learner. This is consistent with the learner dashboard's empty topic state while Grade 4 topics remain Draft.
- Combined browser evidence: caregiver session visible; learner sign-in succeeds; learner dashboard renders; learner session survives refresh; caregiver dashboard continues to display the linked test learner. Real lesson access, practice submission, and caregiver progress updates after a real attempt remain unverified because there are no published Grade 4 lessons.
- CI for the documentation commit containing the learner acceptance record passed on exact head `398a648a05b57b905daf79ca6680c67ec6f8cd8f`: run [47027319179](https://github.com/Bao992/MathsBridge/actions/runs/47027319179), with both application and database migration/security jobs successful.
- PR #8 remains open and draft, stacked on PR #7. No PR merge, production deployment, curriculum publication, or production database mutation was performed.


## Latest owner browser and CI acceptance — 2026-12-03

- PR #8 head `4d5c5c290a32927d4668112d6f856b02c13bffab` passed GitHub Actions run [47030513056](https://github.com/Bao992/MathsBridge/actions/runs/47030513056): application checks and isolated database migration/security checks both succeeded.
- The database verification includes a disposable synthetic published fixture and real database-function calls for one correct and one incorrect practice answer. It asserts learner and caregiver topic progress both return 2 attempts, 1 correct, 50% accuracy. The fixture is automatically removed after the test.
- The owner verified hosted caregiver access, learner sign-in, learner dashboard rendering and refresh persistence, and caregiver visibility of the linked learner. Screenshots show the learner catalogue empty because Grade 4 topics remain Draft.
- Do not interpret the CI database test as proof of the complete hosted UI practice flow. A real hosted practice attempt and subsequent caregiver UI refresh remain outstanding until reviewed test content is approved for a safe non-production environment.
- Current owner-opened preview: https://mathsbridge-gtwdhf1rg-bao-kekana-s-projects.vercel.app
- PR #7 and PR #8 remain open, draft and unmerged. This acceptance record does not authorise production deployment, publication of curriculum, production data changes, migration-history edits, or PR merge.


## Submission execution update — 2026-12-03

- The previous PR #8 head `a312968cd86fd8641780b6e754f46b3fbb30ac42` passed [GitHub Actions run 47031820093](https://github.com/Bao992/MathsBridge/actions/runs/47031820093), with both required jobs successful.
- The engineering handoff and Phase 3 progress record have been updated to reflect that verified result and to distinguish engineering submission from production release.
- Subsequent documentation-only commits are being validated separately. Do not assume their CI is green until the relevant run completes.
- No release gates in this document are waived by the successful CI. Production remains not ready pending the outstanding acceptance, content, security/safeguarding and migration-provenance work described above.


## Latest consent-flow regression verification — 2026-12-03

- PR #8 head `92341ef9cf27e777d1c18ccc725377b1a442b115` passed [GitHub Actions run 47034071613](https://github.com/Bao992/MathsBridge/actions/runs/47034071613); both application verification and database migration/security verification passed.
- The immediate-signup caregiver acceptance test now waits for the asynchronous server consent-status check. The test still requires signup to precede the server-recorded consent write; the production consent gate was not relaxed.
- This closes the CI regression introduced by the earlier test's timing assumption. It does not close the separate hosted lesson/practice acceptance gate, because all development curriculum topics remain Draft pending qualified review.
- PR #7 and PR #8 remain open, draft and unmerged. No production release, curriculum publication, migration-ledger repair or production data change was performed.


## Development environment security and content audit — 2026-12-03

A read-only check of the active MathsBridge-Dev Supabase project confirmed the current curriculum inventory: 14 Draft topics, 14 Draft lessons, 91 Draft practice questions and 14 Draft home activities. No content was published or modified.

The Supabase security check still reports leaked-password protection disabled. This remains an open security readiness item. It also reports the authenticated SECURITY DEFINER consent RPC; this is an intentional, narrowly scoped browser-callable endpoint, with dedicated SQL assertions for caller identity, notice version, guardian attestation, private receipt storage and pinned empty search_path. Do not remove it without replacing the consent flow. The performance check returned no warning-level findings.

The shared development migration ledger still contains duplicate logical entries for `seed_grade4_division_draft` and `seed_grade4_patterns_draft`. Their provenance requires a controlled reconciliation plan. No migration ledger or history was changed during this audit.


## Static responsive and accessibility evidence review — 2026-12-03

Reviewed the current branch source for the caregiver/account experience and welcome screen. This is a source-level inspection only; it is not a substitute for rendered visual comparison against S2, S3, S10, S11, S12 and M1.

Source evidence observed:
- Account layouts use fluid card widths and clamped padding; desktop-specific caregiver layout begins at 760px and the narrow-screen layout at 560px.
- At narrow widths, caregiver toolbar stacks vertically, learner creation becomes one column, learner controls and inputs expand to available width, and confirmation-dialog actions can wrap.
- Pairing identifiers use overflow wrapping; learner context cards use responsive auto-fit columns and switch to two columns on narrow screens.
- Keyboard focus-visible outlines are defined for primary account controls and learner creation controls; practice answer controls also expose focus-visible styling.
- Reduced-motion preferences are respected in both account and welcome page styles.
- Component tests cover account navigation, caregiver consent, learner practice, retries, invalid sessions, and progress refresh. The test suite does not establish screenshot-level pixel parity or a full assistive-technology audit.

Open visual/accessibility gates:
- Render and compare all six approved references at the intended desktop/mobile viewport sizes.
- Verify actual keyboard traversal, focus order, screen-reader names/announcements, zoom/reflow, and contrast in a browser.
- Record screenshots and any discrepancies before claiming visual acceptance.

No CSS or application behavior was changed as part of this source review. No visual acceptance sign-off is claimed.


## Language preference capability check — 2026-12-03

A source-level review of `src/pages/WelcomePage.tsx`, `src/pages/AccountPages.tsx` and `src/app/App.tsx` found that the welcome and account screens display static “Sepedi + English” labels, but there is no interactive language selector, locale state, translation catalogue, or persisted language preference in the reviewed application entry points. The visible language pill is descriptive, not a functioning control.

This is a product capability gap, not a verified defect in the existing account lifecycle. Do not claim that users can switch or persist their preferred language. Before implementing it, the product owner should confirm the initial supported UI languages, translation ownership/review process, and whether the preference should apply to caregiver screens, learner instruction, or both. Sepedi curriculum and instructional translations still require qualified review.



## Latest exact-head engineering status — 2026-12-03

This section supersedes earlier statements that describe CI as pending. It does not waive any human acceptance or release gate.

- PR #8 exact head: `b36375cc256b0a52d80a5529f0044abd6eb19aad`. GitHub Actions [run 47052316796](https://github.com/Bao992/MathsBridge/actions/runs/47052316796) completed successfully; both application verification and database migrations/security verification passed.
- Exact-head Vercel Preview is READY: https://mathsbridge-19phk2vaq-bao-kekana-s-projects.vercel.app (deployment `dpl_6GfjQeBR5R4AhTy2yTqN9aGPWssK`). Preview only, not Production.
- PR #7 exact head `8046eaa24da9553bd7fb2a105f3bf808220d4ab8` has successful application and database/security checks in runs [46961064637](https://github.com/Bao992/MathsBridge/actions/runs/46961064637) and [46961052313](https://github.com/Bao992/MathsBridge/actions/runs/46961052313).
- PR #7 and PR #8 remain open, Draft and unmerged. PR #8 is stacked on PR #7.
- Automated CI and Preview readiness do not establish authenticated screenshot parity, assistive-technology acceptance, qualified Sepedi and Mathematics/CAPS approval, or a real hosted lesson/practice/caregiver-refresh journey using reviewed content.
- Curriculum remains Draft; leaked-password protection remains disabled; shared development migration-provenance reconciliation remains outstanding. The authenticated SECURITY DEFINER consent RPC warning remains a documented intentional endpoint with security assertions.
- No PR merge, production deployment, curriculum publication, production data change, Auth setting change, or migration-ledger repair has been performed.

**Decision:** engineering CI evidence is complete for the two recorded PR heads. Production release remains **not ready** until the acceptance and governance gates above are completed and approved.


## Latest documentation-head verification — 2026-12-03 (b923481)

- The current PR #8 head is `b92348131b42767b7e2f9d43bfdac07c8ec7545f`, which includes this release-readiness evidence refresh.
- GitHub Actions run [47053078089](https://github.com/Bao992/MathsBridge/actions/runs/47053078089) completed successfully on this exact head. Both required jobs passed:
  - Verify application: dependency audit summary, lint, TypeScript, unit tests and production bundle build.
  - Verify database migrations and security: clean isolated migration replay, database security assertions, Auth confirmation/recovery/secure email-change checks, concurrent idempotent answer submissions, concurrent topic archive/learner reads, and the disposable published-fixture practice/caregiver-progress assertions.
- The Vercel commit status for this head is `success`. This confirms the Vercel check completed successfully; it does not replace authenticated browser or visual acceptance.
- PR #7 remains open, Draft and unmerged at `8046eaa24da9553bd7fb2a105f3bf808220d4ab8`. PR #8 remains open, Draft and unmerged. No merge or production deployment has occurred.
- This documentation update closes the pending-CI item for commit `b923481` only. It does not close the hosted practice-to-caregiver UI journey, six-reference visual comparison, qualified Sepedi/CAPS review, leaked-password-protection resolution, safeguarding/security sign-off, or controlled shared-development migration-provenance reconciliation.

**Release decision remains: not ready for production.** Keep curriculum Draft and preserve all release controls until the outstanding acceptance and governance gates are explicitly completed and approved.


## Live development security and migration audit — 2026-12-03 (read-only)

A fresh read-only inspection of the active `MathsBridge-Dev` Supabase project (`dffcsmeewndzatxhfort`) confirmed the following:

- Supabase Auth leaked-password protection is disabled. This remains a real security-hardening blocker and must be enabled and verified in the Auth security settings before production approval.
- The Supabase advisor reports RLS disabled on `private.api_rate_limits` and `private.caregiver_consent_receipts`. The advisor wording says these are exposed to browser roles, but direct catalog checks do **not** support that exposure claim in the current configuration: repository `supabase/config.toml` exposes only `public` and `graphql_public`; both private tables have owner-only ACLs; `anon` and `authenticated` have no SELECT/INSERT/UPDATE/DELETE privileges on either table. The `private` schema grants `USAGE` to `authenticated`, but no table privileges. Therefore the current evidence does not show direct Data API access to these tables. RLS remains desirable defense-in-depth, but do not apply the advisor's generic SQL without reviewing the service-side access model and validating the consent and rate-limit functions afterward.
- `public.mb_accept_privacy_notice(text,boolean)` is the one intentionally authenticated-callable SECURITY DEFINER function. Direct inspection confirms it derives the caregiver from `auth.uid()`, pins an empty `search_path`, requires the exact current notice version and explicit guardian attestation, updates only that caregiver's profile, and writes the receipt into the private schema. `anon` cannot execute it. Preserve this endpoint unless an equivalent secure consent workflow replaces it.
- `private.mb_consume_rate_limit(text,integer,integer)` is SECURITY DEFINER, owned by `postgres`, and executable by `service_role` only; neither browser role can execute it.
- The live migration listing still contains duplicate logical entries for `seed_grade4_division_draft` and `seed_grade4_patterns_draft` under two version identifiers each. This remains a migration provenance reconciliation task. No migration history was changed.
- Live content inventory remains 14 topics, 14 lessons, 91 practice questions and 14 home activities. All curriculum records remain Draft. No content or learner data was modified.

All checks above were read-only. No Auth setting, grants, RLS policy, table, migration ledger, curriculum record, or production resource was changed.

**Updated security assessment:** the private-table RLS advisor warning is not evidence of current browser-role table access under the inspected ACL/schema configuration. Leaked-password protection remains disabled and is a confirmed outstanding security item. Migration provenance remains unresolved. Production release remains **not ready**.


## Supabase Free-plan password-hardening limitation — 2026-12-03

A read-only check of the Supabase organisation confirms that `Bao992's Org` is on the **Free** plan and the active `MathsBridge-Dev` project is healthy. Supabase documents leaked-password protection as a Pro-plan-and-above feature. This explains why the dashboard control cannot be retained on this organisation's current plan; repeated attempts to toggle it are not a useful remediation.

Actions and boundaries:
- Do not keep retrying the leaked-password toggle while the organisation remains on Free.
- No plan upgrade, billing change, or Auth configuration change was made.
- Do not claim breached-password screening is enabled. Keep this as an explicit release limitation and obtain a plan/mitigation decision before production approval.
- A client-side password-length check alone is not a substitute for server-side Auth enforcement because it can be bypassed. Do not represent it as a security fix.
- Before production, verify the project's effective server-side minimum password length and supported password requirements through the supported Supabase Auth configuration path, test signup/password-change enforcement, and document the resulting policy. Any change to the shared Auth configuration requires explicit owner approval.
- Until the above is verified and the leaked-password protection limitation is formally accepted or removed by an approved plan change, final safeguarding/security sign-off remains open.

This update records the verified plan limitation only. It changes no Auth settings, database objects, user accounts, migration history, curriculum, or production resources.


### Local development password baseline implemented — 2026-12-03

The repository's local Supabase Auth configuration now requires a minimum of 12 characters and the `lower_upper_letters_digits_symbols` password policy. The caregiver signup form applies the same minimum and composition checks and displays the requirement before submission. This strengthens local development and the signup experience.

Important scope limitation: changing `supabase/config.toml` does not by itself change the already-hosted Supabase project's Auth settings. The hosted MathsBridge-Dev project remains on the Free plan, and its effective server-side password policy has not been changed or independently verified by this repository update. Client-side validation is bypassable and is not a substitute for hosted server-side enforcement. Do not claim the hosted project now enforces this stronger policy until it has been verified through the supported Auth configuration path.

No hosted Auth settings, plan, billing, users, database objects, production resources, curriculum, or migration history were changed.


## Source-level accessibility review — 2026-12-03

A targeted source inspection was completed for the welcome, caregiver account, learner access, and shared account styles. This is a code review only; no browser, screen-reader, keyboard-only, or automated accessibility run was performed.

### Positive evidence in source

- Welcome content has a single primary heading, a named account-access navigation region, a labelled home link, and decorative SVG artwork marked hidden from assistive technology.
- Account form controls are generally nested inside visible `label` elements, providing programmatic names without relying only on placeholders. Password fields use appropriate autocomplete tokens; email fields use `type="email"`.
- The welcome and account styles include visible focus outlines, and reduced-motion preferences are respected.
- Offline, error, and several asynchronous status messages use `role="status"` or `role="alert".
- Learner-management details use the native `details/summary` disclosure pattern.

### Confirmed keyboard-accessibility gap to fix

The caregiver logout confirmation is rendered with `role="dialog"` and `aria-modal="true"`, but the inspected implementation does not move focus into the dialog, constrain Tab/Shift+Tab navigation within it, handle Escape, or restore focus to the Logout trigger when it closes. The current test verifies that the dialog appears and that Cancel preserves the session, but does not verify keyboard focus behavior. Treat this as an outstanding accessibility acceptance item before sign-off. A fix should add predictable initial focus, focus containment, Escape-to-cancel, and focus restoration, with tests for each behavior.

### Verification still required

- Run keyboard-only checks across welcome, signup, login, recovery, caregiver dashboard, learner sign-in, practice, and settings.
- Verify the logout dialog behavior with keyboard and a screen reader after the focus-management fix.
- Check contrast, zoom/reflow, touch targets, and screen-reader announcements in an actual browser at approved desktop/mobile viewports.
- Complete screenshot comparison against the approved S2, S3, S10, S11, S12, and M1 references.

No source code, hosted settings, user data, curriculum, migration history, or production resources were changed by this review.


### Logout-dialog keyboard focus remediation — 2026-12-03

The source-level gap above has now been addressed on the Phase 3 learner-overview branch: opening the caregiver logout dialog moves focus to Cancel; Tab and Shift+Tab are contained within the dialog; Escape cancels; and closing the dialog restores focus to the Logout trigger. A focused component test covers initial focus, forward Tab wrapping, Escape cancellation, and focus restoration. The test stubs the caregiver dashboard's consent and empty-data responses so it exercises the actual modal rather than an incomplete loading state.

This is a source change and test addition, not yet a verified acceptance result. The current branch CI run must pass before treating the remediation as green; browser and screen-reader verification remain required.


## Exact-head acceptance update — 2026-12-03 (293ac2f)

- The current PR #8 head `293ac2ff1a0b672c2c06f3c5993c270eacc51574` passed both required jobs in [GitHub Actions run 47058874725](https://github.com/Bao992/MathsBridge/actions/runs/47058874725). Application lint, TypeScript, unit tests and production build passed. The isolated database/security job also passed clean migration replay, security assertions, Auth confirmation/recovery/secure email-change flows, concurrency checks, disposable practice/caregiver-progress fixture assertions and clean shutdown.
- This successful run includes the caregiver logout-dialog keyboard-focus remediation and its component test. The code moves focus to Cancel on open, contains Tab/Shift+Tab, closes on Escape and restores focus to the Logout trigger.
- Exact-head Vercel Preview is READY: https://mathsbridge-ri59lcrcr-bao-kekana-s-projects.vercel.app. HTTP smoke checks returned 200 and the SPA shell for `/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver` and `/settings`.
- Runtime log query found no warning/error/fatal records for the selected 50-minute window; the 24-hour runtime-error query found no clusters. These bounded checks do not establish client-side behavior or accessibility conformance.
- PR #7 remains open/Draft at `8046eaa24da9553bd7fb2a105f3bf808220d4ab8`; its application and database/security checks have passed. PR #8 remains open/Draft at the exact head above. No review approvals have been submitted.

**Still required before acceptance:** authenticated browser walkthrough; keyboard-only and screen-reader verification; visual/responsive comparison against S2/S3/S10/S11/S12/M1; qualified Sepedi and Mathematics/CAPS review; hosted learner lesson/practice-to-caregiver-refresh journey with approved content; product-owner decision on persisted language preference/translation workflow; and final safeguarding/security sign-off. Leaked-password protection remains unavailable on the current Supabase Free plan; hosted server-side password policy still requires verification and owner decision. Duplicate logical migration-history entries still require controlled provenance reconciliation.

**Release decision:** automated CI is green for the exact PR #8 head; this does not constitute user acceptance or production approval. Keep PRs Draft/unmerged and curriculum Draft. No production release is authorised.


## Latest page-title accessibility improvement — 2026-12-03

- Welcome and account routes now set descriptive document titles rather than leaving the same generic `MathsBridge` title on every route.
- Added component assertions for the welcome-page title and caregiver signup title.
- Exact tested PR #8 code head: `d834acd49bba32453cccb1dce557797ca8e4cfb6`.
- Exact-head GitHub Actions run [47059952050](https://github.com/Bao992/MathsBridge/actions/runs/47059952050) completed successfully. Both application and database/security jobs passed.
- Exact tested Vercel Preview deployment `dpl_GuGBsk2TTm35CqqYyj5p8UZkRkEV` is READY: https://mathsbridge-f91ehaukp-bao-kekana-s-projects.vercel.app. Read-only HTTP smoke checks returned 200 for `/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver` and `/settings`.
- These checks confirm build/CI and SPA route availability, not authenticated browser behavior, page-title announcement in a screen reader, visual parity or full accessibility conformance.

No production deployment, merge, hosted Auth change, curriculum publication, production data mutation, billing change or migration-ledger repair occurred. PR #7 and PR #8 remain open, Draft and unmerged.


### Initial document metadata fallback — 2026-12-03

The HTML shell now provides the descriptive default title `MathsBridge | Understand Mathematics` and a concise page description before the React application hydrates. This avoids exposing only the generic `MathsBridge` title during initial load or when client-side startup fails. Route-specific React titles continue to replace the default after each screen mounts. The change is source-level metadata hardening; it does not replace browser, visual or screen-reader acceptance.


### Interactive Preview browser smoke check — 2026-12-03

A real Chromium session was opened against the current PR Preview using a temporary Vercel share link (the share token is not recorded here). Results:

- Browser loaded the home page successfully with HTTP 200 and title `MathsBridge | Understand Mathematics`; the visible desktop homepage was inspected at 1280×800.
- All eight routes returned HTTP 200: `/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver` and `/settings`.
- The account routes rendered their expected route-specific titles and main headings. `/caregiver` and `/settings` correctly resolved to the unauthenticated caregiver login screen (`Welcome back | MathsBridge`) in the absence of a session.
- Mobile layout check at 375×812 found no horizontal document overflow on any of the eight routes (`scrollWidth` matched viewport width).
- The signup, login, recovery, password-reset and learner-access screens each exposed a main landmark and one primary H1. The inspected interactive controls in those main regions had accessible names; no unnamed controls were detected.
- Keyboard Tab smoke check on login followed the home link, email field, password field, show-password checkbox, login button, forgot-password link and create-account link in that order.
- No application page errors or console errors were observed during the authenticated-by-share-link route sweep.

**Scope limits:** this was a limited unauthenticated browser smoke check, not full keyboard-only acceptance, screen-reader testing, visual comparison against approved design references, authenticated learner/caregiver workflows, or verification of logout-dialog focus behavior in a live session. Those gates remain open. Do not mark full accessibility acceptance complete.


### Narrow-phone responsive correction and design-reference comparison — 2026-12-03

- Expanded the responsive sweep to 40 combinations: eight SPA routes at 320, 375, 768, 1024 and 1280 CSS pixels. This found a 35px horizontal overflow at 320px on caregiver account routes, caused by the non-wrapping brand/grade-badge header.
- Fixed the narrow-screen account header with wrapping and right-aligned grade badge. The exact CSS fix commit is `ef757c09912cab6b7ef9fe53dc5e7880ed47ccdf`.
- Re-ran the full 40-combination matrix against the fix Preview: **40/40 passed**, with no horizontal document overflow. A 320px caregiver signup screenshot confirmed the badge stays within the viewport.
- Compared current signup, login and recovery screenshots at 487px against approved exports S2, S11 and S12 in `docs/designs/`. The implemented flows are present, but visible differences remain: the current signup includes expanded Privacy Notice and separate guardian/privacy acknowledgements; login/recovery use a simplified brand header; password visibility uses a labelled checkbox rather than the eye-control treatment in the references. Do not remove safeguarding/consent content merely to force visual parity; route these differences for product/design acceptance.
- S3 (authenticated learner overview), S10 (authenticated settings) and M1 (logout dialog) could not be compared against live authenticated screens because this browser session had no caregiver/learner account session. Their screenshot and live interaction acceptance remain open.
- Latest code head CI run [47062153536](https://github.com/Bao992/MathsBridge/actions/runs/47062153536) passed both application and database/security jobs. Preview for the CSS fix is READY: https://mathsbridge-rmewwkhsx-bao-kekana-s-projects.vercel.app.

This does not constitute screen-reader acceptance or full visual design sign-off. Keep those human gates open, along with authenticated workflows and the existing security/curriculum/release gates.


### Automated accessibility audit — 2026-12-03

Ran axe-core 4.10.3 against the exact current Preview using Chromium at a 1280×900 viewport, covering all eight public SPA routes: `/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver` and `/settings`. The route audit reported **zero axe violations on all eight routes**. The homepage returned one inconclusive/manual-review item: `.language-pill` used `aria-label` on a plain `span`, which is not a supported ARIA naming target. Removed the redundant label because the visible text `Sepedi + English` already provides its accessible name, and added a component test asserting that visible label. Fix commit `6f7296b11e1f8f0ad599db0c2dc448ea151677dc`; test commit `44c776db75f252f3dfe4c56e454877b50eb1a098`.

The axe audit is an automated DOM-level check only; it does not replace screen-reader testing, keyboard-only acceptance, contrast assessment in context, authenticated workflow review, or human accessibility sign-off. The latest two commits require fresh exact-head CI and Preview verification.


## Latest automated accessibility audit and exact-head verification — 2026-12-03

- On exact PR #8 head `86f52df4136b229857c13ca0d6dbdfee8c392bc7`, axe-core 4.10.3 was run against its READY Vercel Preview in Chromium at 1280×900 on all eight routes: `/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver`, `/settings`.
- All eight routes reported **zero axe violations and zero incomplete checks** (passes: 28, 32, 27, 26, 31, 25, 27, 27 respectively).
- The audit follow-up removed a redundant unsupported `aria-label` from the plain-text `.language-pill` span; visible `Sepedi + English` is its accessible name. A component assertion was added and its selector was narrowed to the header badge to avoid matching the same text in a second content location.
- Exact-head GitHub Actions run [47064158543](https://github.com/Bao992/MathsBridge/actions/runs/47064158543) passed both required jobs: **Verify application** and **Verify database migrations and security**.
- Exact-head Vercel Preview is READY: https://mathsbridge-er11lz3cp-bao-kekana-s-projects.vercel.app (deployment `dpl_78fBc3B51NUWY27dXFNbudSPrsK6`).

**Boundary:** axe is automated DOM-level evidence only. It does not replace manual keyboard-only testing, screen-reader testing, contrast review, authenticated learner/caregiver workflows, approved-design sign-off, or human accessibility approval. The outstanding release gates in this document remain open; this does not authorize merge or Production release.


## Latest exact-head browser and CI verification — 2026-12-03

- Documented branch head before this documentation refresh: `589dee533eb41e244433a29c2139e69d969076fe`.
- [GitHub Actions run 47064567275](https://github.com/Bao992/MathsBridge/actions/runs/47064567275) passed both required jobs: application verification and isolated database migration/security verification.
- The exact-head Vercel Preview is READY: https://mathsbridge-ugvnvxboq-bao-kekana-s-projects.vercel.app (Preview only).
- Chromium route audit: all eight public SPA routes returned HTTP 200, rendered a main landmark and primary H1, and axe-core 4.10.3 reported zero violations and zero incomplete checks on each route.
- Responsive matrix: eight routes × five widths (320, 375, 768, 1024, 1280 CSS px) = 40/40 passed without horizontal overflow.
- Tab-navigation smoke check on welcome, signup, login, recovery, reset-password and learner-access routes found no hidden focus targets. This does not establish complete keyboard-only acceptance, focus visibility in every state, screen-reader compatibility, or authenticated dialog/workflow behavior.
- PR #7 and PR #8 remain open, Draft and unmerged. No Production deployment or curriculum publication is authorised.

### Still open — do not mark accepted

1. Authenticated caregiver and learner workflow, including lesson → practice submission → caregiver progress refresh with reviewed test content. The database CI fixture is synthetic and does not replace hosted browser acceptance.
2. Full keyboard-only and screen-reader testing, including authenticated logout-dialog behavior.
3. Human visual/design comparison and approval against S2, S3, S10, S11, S12 and M1.
4. Qualified Sepedi-language and Mathematics/CAPS review; all curriculum remains Draft.
5. Safeguarding/security sign-off. Hosted leaked-password protection remains unavailable on the current Supabase Free plan; effective hosted server-side password policy remains to be verified or explicitly accepted by the product owner.
6. Product-owner decision on persisted language preference/translation workflow.
7. Controlled, auditable reconciliation of duplicate logical migration-history entries. Do not edit the shared migration ledger ad hoc.

**Release decision remains: not ready for Production.** These automated checks do not close the human, authenticated, content, safeguarding or governance gates above.
