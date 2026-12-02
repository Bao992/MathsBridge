# Phase 3 progress — caregiver authentication and learner overview

**Status:** Phase 3 implementation and automated validation are complete for the current scope. Real-user authentication acceptance and visual comparison remain outstanding. PRs remain separate, open, draft and unmerged.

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

- Latest fully verified Phase 3 CI checkpoint: [GitHub Actions run 46897714324](https://github.com/Bao992/MathsBridge/actions/runs/46897714324).
- Both required jobs passed: **Verify application** and **Verify database migrations and security**.
- Application checks include dependency audit, lint, TypeScript type-check, unit/component tests and production build.
- Database checks include isolated clean database startup, repository migrations, security assertions, Auth confirmation/recovery/email-change tests and concurrency tests.
- This validates the tested commit in CI, not production certification. Any subsequent documentation-only commit should receive its own CI check before the new head is described as fully green.

## Development environment and preview

- Supabase project `MathsBridge-Dev` (`dffcsmeewndzatxhfort`) was previously verified `ACTIVE_HEALTHY`.
- `learner-api` Edge Function is deployed and active. Smoke tests confirmed CORS preflight, unauthenticated caregiver rejection (401), and unknown-action rejection (404).
- Vercel project `mathsbridge` is linked to `Bao992/MathsBridge`.
- Latest checked preview: https://mathsbridge-rmmq4qscc-bao-kekana-s-projects.vercel.app
- HTTP checks returned 200 for `/`, `/sign-up`, `/login`, `/forgot-password`, `/reset-password`, `/learner`, `/caregiver`, `/caregiver/settings`, and `/auth/callback`. These checks verify route serving, not authenticated browser journeys.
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
- Leaked-password protection remains a development Auth hardening item. Enable and verify it in the appropriate Auth settings before production.
- Do not merge either PR, deploy production, or modify production data without explicit authorization.
- Do not claim final visual acceptance or production readiness until the manual journeys and product gates above are complete.
