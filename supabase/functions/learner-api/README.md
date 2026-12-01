# MathsBridge trusted learner API

This function is the only supported learner authentication boundary. Deploy it to the **MathsBridge-Dev** Supabase project first. Do not deploy to the production-reserved project until security review and pilot approval.

## Required function secrets

Set these in the Supabase project function secrets (never in Vite `.env`):

- `SUPABASE_URL`
- `SUPABASE_SERVICE_ROLE_KEY`
- `MATHSBRIDGE_PAIRING_PEPPER` — generate at least 32 random bytes, hex encoded.
- `APP_ORIGIN` — exact frontend origin, e.g. the local development origin while testing.

The public frontend needs only `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY`. Never prefix the service-role key or pairing pepper with `VITE_`.

## Deployment order

1. Confirm the project reference is `dffcsmeewndzatxhfort` (MathsBridge-Dev).
2. Back up the development project and inspect the migration.
3. Review and apply every migration present in `supabase/migrations/` in timestamp order. This includes the initial schema, trusted learner API and caregiver/learning migrations, the December 1 ACL and pairing hardening migrations, legacy RPC removal, server-recorded consent, guardian-attestation receipt enforcement, and the current consent-status RPC. There is no `20261109000200` migration. Migration 003 invalidates any outstanding legacy pairing codes; caregivers must issue fresh codes. Apply the entire ordered set to a clean isolated development database before testing.
4. Set function secrets listed above.
5. Deploy `learner-api` and configure the exact allowed `APP_ORIGIN`.
6. Run the SQL assertions in `supabase/tests/security_assertions.sql` against the development database, then complete the caregiver and learner flows using fictional test accounts. Do not use real learner data until the privacy, safeguarding, retention, and security reviews are complete.

## Supported actions in this release

- `caregiver.consentStatus`, `caregiver.learners`, `caregiver.progress`, `caregiver.createLearner`, `caregiver.resetLearnerPin`, `caregiver.unlinkLearner` — require a valid Supabase caregiver access token; learner creation additionally requires a server-recorded current privacy notice receipt and adult parent/legal-guardian attestation.
- `learner.redeemPairing` — redeems an 8-character one-use code, sets an Argon2id PIN hash and returns a one-time opaque session token.
- `learner.login` — verifies a learner PIN and issues a new opaque session token.
- `learner.me`, `learner.logout`, `learner.topics`, `learner.lessons`, `learner.questions`, `learner.progress`, `learner.homeActivities`, `learner.submitAnswer`, `learner.submitFeedback` — require the opaque learner token.

The browser stores the opaque learner token and profile in `sessionStorage` for the current tab session. A new browser session requires the learner to sign in again. Caregiver bearer credentials are sent only with caregiver actions; learner actions send only the scoped learner-session token. The function returns question explanations but never selects or returns `correct_option`.

## Important implementation boundary

This is a development implementation, not a claim of production readiness. PIN lockout is enforced per learner (five failures, fifteen minutes). Pairing and login endpoints also have database-backed IP/action throttles. The deployment still needs integration tests, abuse testing, caregiver PIN-reset/unlink workflows, answer/feedback Edge Function actions, and a reviewed retention/privacy policy before any real learner data is used.
