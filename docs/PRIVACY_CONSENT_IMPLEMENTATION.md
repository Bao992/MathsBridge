# Privacy Notice acceptance — implementation contract

**Current notice identifier:** `mathsbridge-privacy-notice-v1`

## Security correction

Supabase Auth `raw_user_meta_data` is supplied by the signup client and is user-controlled. A field such as `privacy_notice_accepted=true` cannot be treated as proof that the caregiver accepted the notice. The database signup trigger now creates the caregiver profile without recording consent.

## Required application flow

1. Display the complete Privacy Notice and its current version identifier.
2. Require an explicit, unambiguous acceptance action before learner information can be created or paired.
3. Require an explicit confirmation that the signed-in caregiver is at least 18 and is the parent or legal guardian responsible for the learner. After caregiver authentication, call the authenticated RPC `mb_accept_privacy_notice` with the exact current notice identifier and the guardian-attestation boolean.
4. The database derives the caregiver identity from `auth.uid()`, requires the guardian-attestation boolean to be true, and records that attestation with the receipt; the caller cannot submit a different caregiver ID or timestamp.
5. The database records an append-only receipt in the private schema and updates the caregiver's current consent fields.
6. Learner creation and the caregiver consent-status check require a private receipt for the current notice version with `guardian_attested = true`. Earlier receipts without that attestation do not authorize learner creation or count as current consent. Signup metadata alone cannot satisfy this check.

## Important limitations

- The UI must not pre-check the acceptance control or call the RPC merely because signup succeeded.
- A successful RPC call is evidence that the authenticated account invoked the acceptance action; it is not proof of a person's legal identity or a substitute for legal review of the notice.
- The application must show the exact notice associated with `mathsbridge-privacy-notice-v1`. If the notice text changes materially, issue a new version identifier and require fresh acceptance.
- The frontend displays the same versioned notice at signup and after email-confirmation login. If signup requires email confirmation, the caregiver must re-confirm adult parent/legal-guardian status and notice acceptance after signing in. The backend records the attestation and notice version in the private receipt.
- Apply migrations `20261201130000_server_recorded_privacy_consent.sql`, `20261201150000_guardian_attestation_receipts.sql`, and `20261201160000_require_guardian_consent_for_learners.sql` only to the local/development database after review. Do not run them against the production-reserved project.

## Verification required

- Signup with forged consent metadata does not create a receipt or populate accepted fields.
- An unauthenticated caller cannot invoke the consent RPC.
- An authenticated caregiver can accept only the exact current notice version.
- A caregiver without a receipt cannot create a learner.
- A caregiver with a receipt can create a learner, and the receipt remains private to trusted database code.
