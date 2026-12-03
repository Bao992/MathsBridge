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
