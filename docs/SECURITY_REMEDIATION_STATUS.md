# Security remediation status

**Status:** security remediation and isolated Auth email integration are under review in draft pull requests. Nothing has been merged or deployed.

## Included in the remediation branch

- Learner API request-body validation and controlled error responses.
- App-origin CORS restriction and validation of required server environment settings.
- Action-specific rate limiting without trusting caller-supplied forwarding headers as identity.
- Hashed learner PIN and session-token handling.
- Pairing redemption bound to a pairing record identifier, with expiry, failure counting, and temporary lockout.
- Service-role-only access to sensitive pairing RPCs.
- Removal of the legacy pairing redemption RPC.
- Regression assertions for sensitive table columns, RPC permissions, pairing RPC signatures, and private consent receipt access.
- Authenticated Privacy Notice acceptance RPC with a private append-only receipt recording the notice version and explicit adult parent/legal-guardian attestation; signup metadata is not used as evidence. Learner creation and current-consent status require `guardian_attested = true`; older unattested receipts are not accepted as authorization.
- Caregiver registration with adult/guardian attestation, confirmed password, ten-character minimum and email verification; signup confirmation callback retrieves the verified Auth user, establishes the caregiver session and then requires fresh guardian attestation on the dashboard before consent is recorded.
- Login, password recovery, explicit consent acceptance, learner creation and pairing-code screens.
- Learner device pairing, PIN login, topic/lesson browsing, practice-answer submission, progress summaries, at-home activities, and lesson feedback.
- Caregiver linked-learner list, overall and topic-level practice progress, at-home support activities, PIN reset and unlink controls.
- Caregiver settings page with verified email-change request and privacy/data-retention information.
- Shared offline status banner across account and learner screens; auth, consent, email-change and learner/caregiver API requests are blocked before network calls when offline.
- Learner topic progress, at-home activities, lesson feedback and refresh-after-answer progress updates.
- Authenticated consent-status lookup so returning caregivers do not have to record duplicate acceptance receipts.
- Caregiver and learner credentials are isolated at the frontend API boundary; learner actions send only the scoped learner-session token.

## Verification recorded

- GitHub Actions run [46641261605](https://github.com/Bao992/MathsBridge/actions/runs/46641261605) passed on commit `62afa51d478509d8769db6602a857540dcb86af4`.
- Application CI passed dependency audit, lint, TypeScript type-check, unit tests and production build.
- A clean isolated Supabase stack started and every migration applied successfully.
- `supabase/tests/security_assertions.sql` and `supabase/tests/guardian_consent_behavior.sql` passed.
- The real Auth/Mailpit integration passed: caregiver signup confirmation email delivery and verification link produced a valid authenticated session; password recovery email delivery and link worked; the new password authenticated and the old password was rejected.
- Auth unit tests cover signup metadata and confirmation redirect, callback token verification/session creation, rejection of wrong callback type, password sign-in, failed refresh cleanup, password-reset redirect, invalid recovery link rejection, recovery password update and token cleanup, logout cleanup on network failure, and isolation of learner credentials from caregiver credentials.
- Expanded disposable database lifecycle test passed on run [46639390441](https://github.com/Bao992/MathsBridge/actions/runs/46639390441): wrong pairing attempts, five-attempt lockout, one-time pairing redemption, learner PIN/session issuance, inactivity expiry, PIN-reset session revocation, unlink revocation, and rejection of an unrelated caregiver unlink. All fixtures are rolled back.
- Learner API smoke checks passed 5/5:
  - malformed JSON → 400
  - JSON null → 400
  - unknown action → 404
  - caregiver action without caregiver authentication → 401
  - learner action without a valid learner session → 401

## Outstanding verification and release blockers

1. **Full application journey:** the real Auth email path and database pairing lifecycle have been verified separately, but the complete browser-driven signup → email confirmation → fresh guardian attestation → learner creation → device pairing → learner PIN login journey has not yet been tested as one end-to-end application flow.
2. **Content readiness:** starter content is intentionally Draft. A qualified Sepedi educator and Mathematics/CAPS reviewer must approve the translations and curriculum alignment before content is published to learners.
3. **Consent legal review:** confirm the notice text, versioning, retention, withdrawal/re-consent policy, and age-appropriate caregiver requirements with the appropriate reviewer.
4. **End-to-end authorization:** database lifecycle tests cover ownership, one-time pairing, lockout, expiry, PIN reset and unlink revocation. The corresponding complete UI/API journey and browser-session revocation still need end-to-end verification.
5. **Account lifecycle:** caregiver account deletion, learner-data retention/deletion, and email-change confirmation lifecycle are not yet implemented and independently tested. Self-service deletion remains intentionally absent until retention policy, ownership rules and cascading deletion behavior are approved. Do not invent deletion semantics before that decision.
6. **Production configuration:** review secrets, origins, rate-limit persistence, monitoring, backups, and deployment settings before any production rollout.

## Safety boundary

Do not apply these migrations to the production-reserved MathsBridge project. Do not deploy the Edge Function or migrate a hosted project until the target environment and release steps have been explicitly reviewed and approved. A passing isolated CI suite is not a production security certification.
