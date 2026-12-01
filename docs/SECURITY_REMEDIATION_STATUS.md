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
- Regression assertions for sensitive table columns, RPC permissions, and the expected pairing RPC signatures.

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
2. **Consent evidence:** the current auth trigger reads client-provided user metadata. That metadata is not reliable evidence of informed consent. Implement a server-verifiable consent capture and audit record before production.
3. **End-to-end authorization:** exercise caregiver ownership, active caregiver-learner links, unlinking, revoked sessions, PIN reset, expiry, and lockout behavior with integration tests.
4. **Frontend integration:** the current frontend README boundary remains Phase 1; signup/login screens and auth route guards are not yet implemented.
5. **Production configuration:** review secrets, origins, rate-limit persistence, monitoring, backups, and deployment settings before any production rollout.

## Safety boundary

Do not apply these migrations to the production-reserved MathsBridge project. Do not deploy the Edge Function or migrate a hosted project until the target environment and release steps have been explicitly reviewed and approved. A passing local assertion suite is not a production security certification.
