# MathsBridge Phase 3 — Engineering Submission Handoff

**Date:** 3 December 2026  
**Repository:** https://github.com/Bao992/MathsBridge  
**Phase 3 branch:** `phase3/learner-overview-acceptance`  
**Submission scope:** Engineering implementation and verification handoff; not a production-release approval.

## Executive summary

Phase 3 delivers the caregiver authentication and profile experience, learner pairing/access lifecycle, and caregiver-facing learner overview. The current PR #8 head passed the application and isolated database migration/security CI jobs. The hosted development preview has been used to verify caregiver dashboard access, learner sign-in, learner dashboard rendering and learner session persistence after refresh.

The database CI suite now also exercises correct and incorrect practice submissions through the database RPCs using a disposable synthetic fixture. It verifies that learner and linked-caregiver topic progress both report two attempts, one correct answer and 50% accuracy. The fixture is automatically removed and is never published to a learner-facing environment.

**Important boundary:** this is an engineering submission, not a declaration that MathsBridge is ready for production. The learner UI currently shows no Grade 4 lessons because curriculum remains Draft pending qualified Sepedi and Mathematics/CAPS review. Therefore the complete hosted browser journey from lesson selection through practice submission to caregiver dashboard refresh has not yet been verified.

## Pull requests

- [PR #7 — caregiver authentication and profile shell](https://github.com/Bao992/MathsBridge/pull/7)
- [PR #8 — learner overview card and acceptance](https://github.com/Bao992/MathsBridge/pull/8), stacked on PR #7

Both PRs are open, Draft and unmerged. No review submissions or inline review threads were found at the time this handoff was prepared.

## Verified implementation

- Caregiver registration, email confirmation, login, password recovery and session handling.
- Explicit adult/guardian attestation and server-authoritative Privacy Notice acceptance.
- Caregiver dashboard, settings, linked learner creation and management.
- Learner pairing, PIN login, PIN reset and unlink/session revocation controls.
- Caregiver learner overview with latest topic, last activity and practice accuracy.
- Learner topic/lesson/practice workspace and server-side answer submission/progress functions.
- SPA fallback routing for direct Vercel preview navigation.
- Database access-control hardening and learner API origin restrictions.

## Verification evidence

### Automated CI

- Latest PR #8 head at this handoff refresh: `4497e6d747b80c3a1a59cc84992aa9c05f879f10`.
- [GitHub Actions run 47036544141](https://github.com/Bao992/MathsBridge/actions/runs/47036544141) is validating that exact head. The application verification job has passed; the isolated database migration/security job is still running. Do not describe this commit as fully CI-green until both jobs complete successfully.
- The immediately preceding fully verified head, `681e42c6a2ce78607dd66d12412ac918a87fb26a`, passed both required jobs in [run 47036019807](https://github.com/Bao992/MathsBridge/actions/runs/47036019807).
- Application checks include dependency audit, lint, TypeScript, unit tests and production build. Database checks include clean isolated migration replay, security assertions, Auth email-flow checks, concurrency checks and the disposable practice/progress acceptance fixture.

### Hosted development preview

The owner previously verified caregiver access, learner sign-in, learner dashboard rendering and refresh persistence using the hosted development preview. Those observations do not establish the full lesson → practice → caregiver refresh flow; curriculum remains Draft and the hosted practice acceptance gate remains open.

Latest documentation-only preview for commit `4497e6d747b80c3a1a59cc84992aa9c05f879f10` is building at: https://mathsbridge-ea4f6x559-bao-kekana-s-projects.vercel.app. This is a Preview deployment, not Production. Do not claim it is READY until the deployment state confirms that.

## Curriculum safety

The development inventory contains 14 topics, 14 lessons, 91 practice questions and 14 home activities across Grades 4–7. All topics remain Draft. They must not be published until qualified Sepedi and Mathematics/CAPS reviewers approve the content and the owner approves a controlled publication plan.

The synthetic CI fixture is test data only. It is not part of the learner curriculum and is automatically cleaned up.

## Release decision

**Engineering handoff: in progress.** The immediately preceding code head passed both CI jobs. On the current PR #8 head, application verification has passed while database migration/security verification remains in progress. The engineering handoff must not be marked fully verified until that job passes.

**Production release: not approved.** External content review, safeguarding/security sign-off, responsive visual acceptance, hosted practice acceptance, language preference capability/translation decisions and migration-provenance reconciliation remain open. PR merges, production deployment, production data changes and curriculum publication are separate approval gates.

## Relevant records

- [Phase 3 progress](PHASE_3_PROGRESS.md)
- [Phase 3 release readiness and external review pack](PHASE_3_RELEASE_READINESS.md)
- [PR #7](https://github.com/Bao992/MathsBridge/pull/7)
- [PR #8](https://github.com/Bao992/MathsBridge/pull/8)
- [Latest completed application and database CI](https://github.com/Bao992/MathsBridge/actions/runs/47034071613)


## Latest verification refresh — 2026-12-03

- Current PR #8 head: `681e42c6a2ce78607dd66d12412ac918a87fb26a`.
- [GitHub Actions run 47036019807](https://github.com/Bao992/MathsBridge/actions/runs/47036019807) completed successfully on this exact commit. Both **Verify application** and **Verify database migrations and security** passed.
- Vercel preview deployment for the same commit is READY: https://mathsbridge-a823298cc-bao-kekana-s-projects.vercel.app (deployment `dpl_EZ7whMqQcaqowbZjUXneoWvo8R5U`). This is a Preview deployment, not Production.
- A source-level responsive/accessibility inspection is recorded in `docs/PHASE_3_RELEASE_READINESS.md`. It confirms responsive CSS patterns, focus-visible rules and reduced-motion support, but does not establish screenshot parity or assistive-technology acceptance.
- Authenticated visual comparison against S2, S3, S10, S11, S12 and M1 remains outstanding. A full browser accessibility audit and hosted lesson → practice → caregiver-refresh journey also remain outstanding.
- PR #7 and PR #8 remain open, Draft and unmerged. No merge, production deployment, curriculum publication, production data mutation or migration-ledger repair was performed.


## Submission verification — supersedes earlier pending-CI notes (2026-12-03)

The earlier verification snapshots above are historical. The current state is:

- Current PR #8 head: `1a22bceb53c506de10e946cfdd6933ecbfd5f275`.
- [GitHub Actions run 47036732178](https://github.com/Bao992/MathsBridge/actions/runs/47036732178) completed successfully on that exact head.
- **Verify application: passed.**
- **Verify database migrations and security: passed.**
- Vercel preview for that exact head is **READY**: https://mathsbridge-9oum5oksb-bao-kekana-s-projects.vercel.app (deployment `dpl_6Ri529z3DXkJU9MuLxA22VscBDs1`). Preview only, not production.
- PR #7 and PR #8 remain open, Draft and unmerged. PR #8 is stacked on PR #7.
- This closes the pending automated-CI gate for the current PR #8 head. It does not close the manual visual, curriculum, hosted practice, safeguarding/security or migration-provenance gates listed above.
- No production deployment, production data mutation, curriculum publication or migration-ledger repair has been performed.

**Engineering submission status:** implementation and automated CI evidence are ready to submit with the outstanding acceptance gates explicitly disclosed. **Production release status:** not approved.


## Latest exact-head verification — 2026-12-03 (commit 0203b0b)

- Current PR #8 head: `0203b0bc9a0a905960f4ff2ba62515abc9880434`.
- GitHub Actions run [47037509574](https://github.com/Bao992/MathsBridge/actions/runs/47037509574) completed successfully on this exact commit. **Verify application** and **Verify database migrations and security** both passed.
- The Vercel Preview deployment for this exact commit is READY: https://mathsbridge-mwb49zlr2-bao-kekana-s-projects.vercel.app (deployment `dpl_2ne6cEoswYbLDc9n4bT3ZVNKTYkg`). This is not Production.
- PR #8 remains open, Draft and unmerged, stacked on PR #7. The PR description has been refreshed with this exact evidence and outstanding gates.
- This closes the automated CI gate for this exact commit. It does not close authenticated screenshot comparison, qualified Sepedi and Mathematics/CAPS review, hosted browser practice-to-caregiver refresh using approved content, final safeguarding/security sign-off, or controlled development migration-provenance reconciliation.
- Curriculum remains Draft; leaked-password protection remains disabled; the shared development migration ledger requires controlled provenance review. No curriculum was published and no migration history was changed.
- No PR merge, production deployment, production-data mutation, curriculum publication, or migration-ledger repair was performed.

**Current decision:** engineering verification evidence is suitable for submission with the open acceptance gates explicitly disclosed. **Production release remains not approved.**


## Current exact-head status — 2026-12-03 (supersedes all earlier snapshots above)

- Current PR #8 head: `1a60fd264e6d992ced07cd9a125dd9d4f4aba315`.
- GitHub Actions run [47050497275](https://github.com/Bao992/MathsBridge/actions/runs/47050497275) completed successfully on this exact commit. Both required jobs passed: **Verify application** and **Verify database migrations and security**.
- The exact-head Vercel Preview is READY: https://mathsbridge-7x6zwg75b-bao-kekana-s-projects.vercel.app (deployment `dpl_Ex6r19WF9NB9N9UBP26qvwCL3DDy`). Preview only; not Production.
- A non-authenticated HTTP check returned the SPA shell successfully for /, /login, /sign-up, /forgot-password, /caregiver, /learner, /settings and /auth/callback. This confirms SPA fallback responses only; it does not verify authenticated rendering or interaction on those routes.
- The preview stylesheet was retrieved successfully and contains responsive breakpoints and reduced-motion rules. Source-level evidence and automated tests do not constitute screenshot parity or a browser accessibility audit.
- Authenticated visual comparison against S2, S3, S10, S11, S12 and M1 remains open. Hosted learner lesson-to-practice-to-caregiver-refresh acceptance using approved content remains open; curriculum is still Draft.
- Qualified Sepedi and Mathematics/CAPS review, safeguarding/security sign-off, and controlled review of development migration-provenance drift remain open. Supabase leaked-password protection remains disabled.
- PR #7 and PR #8 remain open, Draft and unmerged. No merge, production deployment, curriculum publication, production-data change or migration-ledger repair has been performed.

**Current decision:** the exact PR #8 head has green automated engineering verification and a READY Preview. Engineering handoff may be submitted with the above acceptance gates disclosed. **Production release is not approved.**

## Current exact-head handoff — 2026-12-03 (supersedes earlier snapshots)

- PR #8 head: `683e7a073dc7ce7e6413d04bde35444909dce93a`.
- [GitHub Actions run 47051820901](https://github.com/Bao992/MathsBridge/actions/runs/47051820901) completed successfully on this exact head. Both **Verify application** and **Verify database migrations and security** passed. The application checks include lint, TypeScript, unit tests and production bundle build. Database checks include clean migration replay, security assertions, Auth email flows, concurrency checks and the disposable practice-to-caregiver progress fixture.
- The exact-head Vercel Preview is **READY**: https://mathsbridge-fwn2wys1i-bao-kekana-s-projects.vercel.app (deployment `dpl_A5FawTV1FPFtaAhiGBJn2nAYyc2t`). Preview only; not Production.
- Non-authenticated HTTP requests to /, /login, /caregiver and /learner returned the Vite SPA shell with HTTP 200. This verifies route fallback and static entry response only; it does not verify authenticated page rendering, interactions, or visual parity.
- PR #7 and PR #8 remain open, Draft and unmerged. No merge, production deployment, curriculum publication, production data change or migration-ledger repair has occurred.
- Remaining acceptance gates: authenticated screenshot comparison against S2, S3, S10, S11, S12 and M1; qualified Sepedi and Mathematics/CAPS review; hosted learner lesson-to-practice-to-caregiver-refresh acceptance using approved content; safeguarding/security sign-off (Supabase leaked-password protection remains disabled); controlled development migration-provenance review; and product-owner decision on persisted language preference/translation workflow.

**Engineering submission:** automated verification and exact-head Preview evidence are ready to present with the outstanding acceptance gates disclosed. **Production release remains not approved.**


## Latest exact-head handoff — 2026-12-03 (`6ce95a0`)

- PR #8 head `6ce95a07327b24ee09c441a3be82b9ba808d89e0` passed [GitHub Actions run 47053487870](https://github.com/Bao992/MathsBridge/actions/runs/47053487870). Both application verification and database migration/security verification completed successfully on this exact head.
- Application checks: dependency audit summary, lint, TypeScript, unit tests and production build.
- Database checks: clean isolated migration replay, security assertions, Auth confirmation/recovery/secure email-change flows, concurrent idempotent submissions, concurrent topic archive/learner reads, disposable published-fixture practice/caregiver-progress assertions, and clean shutdown.
- Exact-head Vercel Preview is READY: https://mathsbridge-h2wzrmquf-bao-kekana-s-projects.vercel.app (deployment `dpl_ALXoxdxth7ntdpcFnVg8SmBhEFkX`). Preview only; not Production.
- CI fixtures validate database behavior but do not replace the hosted user-facing lesson/practice/caregiver-refresh journey with reviewed curriculum content. The learner catalogue remains empty while topics remain Draft.
- Remaining acceptance: authenticated screenshot/responsive comparison against S2/S3/S10/S11/S12/M1; qualified Sepedi and Mathematics/CAPS review; product-owner language-preference/translation-workflow decision; leaked-password-protection resolution and safeguarding/security sign-off; controlled shared-development migration-provenance reconciliation.
- PR #7 and PR #8 remain open, Draft and unmerged. No merge, production deployment, curriculum publication, production-data change, Auth setting change or migration-ledger repair has occurred.

**Current decision:** automated engineering verification is green for the exact PR #8 head and its Preview is READY. Engineering handoff may be submitted with the remaining acceptance gates explicitly disclosed. **Production release is not approved.**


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


### Latest keyboard-accessibility remediation Preview — 2026-12-03

- Current branch head: `1928e61e6d47cb2bfa1575727b717e822890df4c`.
- Caregiver logout dialog keyboard focus handling and its component test were added; details and remaining manual verification are in `docs/PHASE_3_RELEASE_READINESS.md`.
- Exact-head Vercel Preview deployment: `dpl_5Z7DE1oPZwC7Sk7MrWYgSZnS4exs`, READY, URL https://mathsbridge-fy8uv7qw7-bao-kekana-s-projects.vercel.app.
- Read-only route smoke checks returned HTTP 200 and the SPA root shell for `/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, and `/caregiver`.
- Exact-head CI run `47058208708`: application job passed; isolated database/security job is still running. Do not report overall CI green until that job completes.
- Preview smoke checks validate HTTP routing/static shell only. They do not prove browser hydration, modal keyboard interaction in a real browser, visual parity, or screen-reader behavior.

No Production deployment, hosted Auth change, curriculum publication, production data mutation, or migration-ledger change was made.


### Latest exact-head CI and Preview verification — 2026-12-03 (1d171be)

- PR #8 head `1d171be49ab405ba41cb0b871828c986ad83e86b` passed [GitHub Actions run 47058399636](https://github.com/Bao992/MathsBridge/actions/runs/47058399636). Both **Verify application** and **Verify database migrations and security** completed successfully.
- Application checks passed: dependency audit summary, lint, TypeScript type-check, unit tests and production build.
- Database/security checks passed: isolated Supabase startup, clean replay of every migration, database security assertions, Auth confirmation/recovery/secure email-change flows, concurrent idempotent submissions, concurrent topic archive/learner reads, disposable published-fixture practice/caregiver-progress assertions, and clean database shutdown.
- Exact-head Vercel Preview is READY: https://mathsbridge-jbhhxf0en-bao-kekana-s-projects.vercel.app (deployment `dpl_Epi5zTH1XpkPJBM9aBCPwGzXbSKt`). Preview only; not Production.
- Read-only HTTP smoke checks on this exact Preview returned HTTP 200 and the SPA root shell for `/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver` and `/settings`.
- Vercel runtime-log query for this deployment returned no warning/error/fatal records in the selected 50-minute window; the 24-hour runtime-error query returned no error clusters. These are bounded observability checks, not proof that all client-side flows work.
- PR #7 and PR #8 remain open, Draft and unmerged. No merge, Production deployment, curriculum publication, production-data change, hosted Auth setting/plan change or migration-ledger repair occurred.
- Remaining gates are unchanged: authenticated screenshot/responsive and keyboard/screen-reader acceptance; qualified Sepedi and Mathematics/CAPS review; hosted lesson/practice-to-caregiver-refresh acceptance using approved content; leaked-password-protection resolution and final safeguarding/security sign-off; product-owner language-preference/translation workflow decision; and controlled shared-development migration-provenance reconciliation.

**Current decision:** automated engineering verification is green for this exact PR #8 head and its Preview is READY. Engineering handoff may be submitted with the remaining acceptance gates explicitly disclosed. **Production release is not approved.**


## Exact-head CI completion and acceptance boundary — 2026-12-03 (293ac2f)

The current PR #8 head `293ac2ff1a0b672c2c06f3c5993c270eacc51574` passed both required jobs in [GitHub Actions run 47058874725](https://github.com/Bao992/MathsBridge/actions/runs/47058874725). Application lint, TypeScript, unit tests and production build passed. Database/security checks passed clean migration replay, security assertions, Auth confirmation/recovery/secure email-change flows, concurrency tests, disposable published-fixture practice/caregiver-progress assertions and clean shutdown. This exact-head run includes the logout-dialog focus remediation and its keyboard-focus component test.

The exact-head Vercel Preview is READY: https://mathsbridge-ri59lcrcr-bao-kekana-s-projects.vercel.app. Eight route smoke checks returned HTTP 200 and the SPA shell. Runtime log/error queries found no warning/error/fatal records in the selected 50-minute window and no runtime error clusters in 24 hours. These checks are bounded and do not prove authenticated browser behavior, visual parity, keyboard-only operation or screen-reader conformance.

PR #7 remains open/Draft at `8046eaa24da9553bd7fb2a105f3bf808220d4ab8`; its application and database/security checks have passed. PR #8 remains open/Draft at `293ac2ff1a0b672c2c06f3c5993c270eacc51574`. No reviewer approvals have been submitted. No merge or Production deployment has occurred.

Outstanding owner/reviewer gates: authenticated browser walkthrough and visual/responsive comparison against S2/S3/S10/S11/S12/M1; keyboard-only and screen-reader verification; qualified Sepedi and Mathematics/CAPS review; hosted learner lesson/practice-to-caregiver-refresh journey using reviewed content; product-owner language preference/translation workflow decision; hosted server-side password policy verification and decision on unavailable leaked-password protection under the current Supabase Free plan; final safeguarding/security sign-off; and controlled shared-development migration-provenance reconciliation.

**Handoff status:** automated engineering verification is green for the exact PR #8 head. Engineering handoff may proceed with the above limitations visible. **Production release is not approved.** Keep PRs Draft/unmerged and curriculum Draft. No production data, hosted Auth configuration, billing, migration ledger or curriculum publication was changed.


### Latest page-title accessibility improvement — 2026-12-03

- PR #8 tested code head `d834acd49bba32453cccb1dce557797ca8e4cfb6` adds descriptive document titles for the welcome and account screens, with component tests.
- Exact-head CI run [47059952050](https://github.com/Bao992/MathsBridge/actions/runs/47059952050) completed successfully: application and database/security jobs both passed.
- Exact tested Vercel Preview is READY: https://mathsbridge-f91ehaukp-bao-kekana-s-projects.vercel.app. Eight route smoke checks returned HTTP 200.
- This does not replace authenticated browser, screen-reader, keyboard-only or visual/responsive acceptance.
- PRs remain Draft/unmerged; no Production deployment or curriculum publication is authorised.


### Initial document metadata fallback — 2026-12-03

The static HTML shell now includes a descriptive default document title (`MathsBridge | Understand Mathematics`) and a short page description, rather than exposing only the generic brand title before React hydration. Route-specific titles continue to be set by the mounted screens. Exact-head CI and Preview verification are pending for this follow-up commit; this change does not establish browser or screen-reader acceptance.


### Interactive Preview browser smoke check — 2026-12-03

A real Chromium browser session checked the PR Preview using a temporary Vercel share link (token intentionally omitted). The home page loaded with HTTP 200 and the expected default title; the desktop homepage was visually inspected at 1280×800. All eight application routes returned HTTP 200. Signup, login, recovery, reset-password and learner-access screens rendered one primary H1 and a main landmark, with accessible names detected for all inspected interactive controls. At 375×812, none of the eight routes had horizontal document overflow. The login keyboard Tab smoke check reached the home link, email, password, show-password checkbox, login button, forgot-password link and create-account link in sequence. No app page errors or console errors were observed during this sweep. `/caregiver` and `/settings` resolved to the expected unauthenticated caregiver login screen.

This is limited unauthenticated browser smoke evidence only. It does not complete authenticated workflows, full keyboard-only acceptance, screen-reader verification, approved-design screenshot comparison, or live logout-dialog focus verification. Keep those acceptance gates open; this is not full accessibility sign-off or production approval.


### Narrow-phone fix and design-reference comparison — 2026-12-03

A 40-case responsive browser sweep covered eight routes at 320, 375, 768, 1024 and 1280 CSS pixels. It exposed a 35px horizontal overflow at 320px on caregiver account routes. The account header was updated to wrap its brand and grade badge; after the fix, **all 40/40 route/viewport combinations passed** with no horizontal overflow. The 320px signup screen was also visually checked. CSS fix: `ef757c09912cab6b7ef9fe53dc5e7880ed47ccdf`.

Compared the live signup, login and recovery screens at 487px with approved reference exports S2, S11 and S12 in `docs/designs/`. The current signup adds the expanded Privacy Notice and separate guardian/privacy acknowledgements; login and recovery use a simplified brand header; password visibility is a labelled checkbox rather than the reference eye-control treatment. These differences need product/design acceptance. Do not remove safeguarding or consent content solely to match a screenshot. Authenticated references S3, S10 and M1 were not live-tested because no authenticated caregiver/learner session was available.

Exact CSS-fix-head CI [run 47062153536](https://github.com/Bao992/MathsBridge/actions/runs/47062153536) passed both application and database/security jobs. Preview is READY: https://mathsbridge-rmewwkhsx-bao-kekana-s-projects.vercel.app. Screen-reader testing, full keyboard-only acceptance, authenticated workflow checks and design-owner sign-off remain open.


### Automated accessibility audit — 2026-12-03

Ran axe-core 4.10.3 in Chromium at 1280×900 on all eight public SPA routes (`/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver`, `/settings`). The audit reported zero axe violations on all eight routes. One homepage inconclusive item identified an `aria-label` on a plain language-pill `span`; because the visible `Sepedi + English` text already names the badge, the redundant attribute was removed and a component test now asserts the visible text. Fix commit `6f7296b11e1f8f0ad599db0c2dc448ea151677dc`; test commit `44c776db75f252f3dfe4c56e454877b50eb1a098`.

This is automated DOM-level evidence only, not screen-reader acceptance, full keyboard-only acceptance, contrast sign-off, authenticated-flow acceptance or full accessibility conformance. Exact-head CI and Preview verification for these two commits remain pending.


## Latest exact-head accessibility audit and CI — 2026-12-03

- Exact PR #8 head `86f52df4136b229857c13ca0d6dbdfee8c392bc7` passed both required GitHub Actions jobs in [run 47064158543](https://github.com/Bao992/MathsBridge/actions/runs/47064158543): application verification and database migration/security verification.
- Exact-head Vercel Preview is READY: https://mathsbridge-er11lz3cp-bao-kekana-s-projects.vercel.app (deployment `dpl_78fBc3B51NUWY27dXFNbudSPrsK6`).
- axe-core 4.10.3 in Chromium at 1280×900 reported zero violations and zero incomplete checks on all eight routes: `/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver`, `/settings`.
- The homepage language badge's redundant `aria-label` was removed; visible text supplies its accessible name. The component test checks the header badge specifically.

This automated audit is not screen-reader or full keyboard-only acceptance, authenticated flow acceptance, approved-design sign-off or Production approval. Outstanding content, security, safeguarding, authenticated workflow and migration-provenance gates remain open.


## Current authoritative status — 2026-12-03 (supersedes earlier pending-CI snapshots)

- Current PR #8 head: `589dee533eb41e244433a29c2139e69d969076fe`.
- Exact-head GitHub Actions [run 47064567275](https://github.com/Bao992/MathsBridge/actions/runs/47064567275) completed successfully. Both **Verify application** and **Verify database migrations and security** passed.
- Exact-head Vercel Preview is READY: https://mathsbridge-ugvnvxboq-bao-kekana-s-projects.vercel.app. Preview only; not Production.
- Chromium verification on that Preview: all eight routes (`/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver`, `/settings`) returned HTTP 200, rendered a main landmark and primary H1, and axe-core 4.10.3 reported zero violations and zero incomplete checks on every route.
- Responsive matrix: all eight routes at 320, 375, 768, 1024 and 1280 CSS-pixel widths passed (40/40); no horizontal overflow.
- A Chromium Tab-navigation smoke check on six public routes found no hidden focus targets. This is limited smoke evidence, not full keyboard-only or screen-reader acceptance. Authenticated logout-dialog interaction remains unverified in a live session.
- PR #7 remains open/Draft at `8046eaa24da9553bd7fb2a105f3bf808220d4ab8`; PR #8 remains open/Draft at `589dee533eb41e244433a29c2139e69d969076fe`. Both are unmerged. No reviewer approval or merge is implied.
- Remaining gates: authenticated caregiver/learner walkthrough and practice-to-caregiver refresh using reviewed content; full keyboard-only and screen-reader acceptance; visual/design sign-off against S2/S3/S10/S11/S12/M1; qualified Sepedi and Mathematics/CAPS review; final safeguarding/security sign-off including the hosted password-policy/leaked-password-protection limitation; product-owner language-preference decision; and controlled development migration-provenance reconciliation.

**Engineering verification:** automated CI, public-route browser smoke, axe audit and responsive matrix are green for the current documented Preview. **Production release remains not approved.** Keep curriculum Draft and PRs open/Draft. No Production deployment, hosted Auth setting/plan change, production-data mutation, curriculum publication or migration-ledger repair has occurred.


## Post-deployment re-verification — 2026-12-03

On the READY Preview deployment built from documentation head `1702ecb65b097588c351058d3de2c035210bd48a` (`dpl_3pdX6YCYGWcufn2bGzvpmVAq2uJk`), I reran Chromium and axe-core 4.10.3 against all eight routes. Every route returned HTTP 200, rendered a main landmark and primary H1, and had **zero axe violations and zero incomplete checks**. The individual route pass counts were: welcome 28, signup 32, login 27, forgot-password 26, reset-password 31, learner 25, caregiver 27, settings 27. A fresh responsive sweep of the same eight routes at 320, 375, 768, 1024 and 1280 CSS-pixel widths passed **40/40** with no horizontal overflow.

This re-verifies the actual newly deployed Preview, rather than relying only on the earlier Preview's results. These remain automated public-route checks; they do not establish authenticated caregiver/learner acceptance, complete manual keyboard or screen-reader acceptance, visual approval, curriculum review or release sign-off.


### Logout dialog keyboard focus regression coverage — 2026-12-03

- Extended the caregiver logout-dialog focus test to cover reverse keyboard traversal: Shift+Tab from the first dialog control wraps to the final control. The existing assertions continue to cover forward Tab wrapping, Escape cancellation and focus restoration to the Logout trigger.
- Test commit: `bc694416006fc4842345bcade9d8056cc911e56c`.
- Exact-head GitHub Actions run [47067767597](https://github.com/Bao992/MathsBridge/actions/runs/47067767597) completed successfully. Both required jobs passed: application verification (dependency audit summary, lint, TypeScript, unit tests and production build) and database migration/security verification (clean migration replay, security assertions, Auth email-flow checks, concurrency checks, disposable practice/progress fixture and clean shutdown).
- PR #8 remains open, Draft and unmerged. No Production deployment, curriculum publication, hosted Auth/billing change, production-data mutation or migration-ledger repair was performed. Human review and the previously documented release gates remain outstanding.
