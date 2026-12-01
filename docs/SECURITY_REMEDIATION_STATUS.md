# Security remediation status

**Status:** implementation committed to `security/remediation`; draft pull request opened against `main`. Not merged and not deployed.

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
- Caregiver registration with adult/guardian attestation, confirmed password, ten-character minimum and email verification; login, password recovery, explicit consent acceptance, learner creation and pairing-code screens.
- Learner device pairing, PIN login, topic/lesson browsing, practice-answer submission, progress summaries, at-home activities, and lesson feedback.
- Caregiver linked-learner list, overall and topic-level practice progress, at-home support activities, PIN reset and unlink controls.
- Caregiver settings page with verified email-change request and privacy/data-retention information.
- Shared offline status banner across account and learner screens; auth, consent, email-change and learner/caregiver API requests are blocked before network calls when offline.
- Learner topic progress, at-home activities, lesson feedback and refresh-after-answer progress updates.
- Authenticated consent-status lookup so returning caregivers do not have to record duplicate acceptance receipts.
- Caregiver and learner credentials are isolated at the frontend API boundary; learner actions send only the scoped learner-session token.

## Verification recorded

- Local SQL security regression assertions completed successfully.
- Learner API smoke checks passed 5/5:
  - malformed JSON → 400
  - JSON null → 400
  - unknown action → 404
  - caregiver action without caregiver authentication → 401
  - learner action without a valid learner session → 401

## Outstanding verification and release blockers

1. **Full auth and pairing journey:** not verified. Local Supabase Auth returned HTTP 504 during caregiver signup. Retest caregiver signup, learner creation, pairing redemption, learner login, logout, and caregiver/learner access boundaries once the local Auth service is healthy.
2. **Consent UI and verification:** the database records acceptance only through an authenticated RPC and stores a private receipt. Returning caregivers can retrieve current acceptance status through an authenticated server action. Test that forged signup metadata cannot create a receipt and that learner creation is blocked without one.
3. **Password recovery:** verify Supabase email delivery, redirect allow-list behavior, expired recovery links, and password update with the local and development Auth configurations.
4. **Content readiness:** starter content is intentionally Draft. A qualified Sepedi educator and Mathematics/CAPS reviewer must approve the translations and curriculum alignment before content is published to learners.
5. **Consent legal review:** confirm the notice text, versioning, retention, withdrawal/re-consent policy, and age-appropriate caregiver requirements with the appropriate reviewer.
6. **End-to-end authorization:** exercise caregiver ownership, active caregiver-learner links, unlinking, revoked sessions, PIN reset, expiry, and lockout behavior with integration tests.
7. **Account lifecycle:** implement and independently test caregiver account deletion, learner-data retention/deletion, and email-change confirmation lifecycle. Self-service deletion is deliberately not exposed until the retention policy and cascading deletion behavior are approved.
9. **Production configuration:** review secrets, origins, rate-limit persistence, monitoring, backups, and deployment settings before any production rollout.

## Safety boundary

Do not apply these migrations to the production-reserved MathsBridge project. Do not deploy the Edge Function or migrate a hosted project until the target environment and release steps have been explicitly reviewed and approved. A passing local assertion suite is not a production security certification.
