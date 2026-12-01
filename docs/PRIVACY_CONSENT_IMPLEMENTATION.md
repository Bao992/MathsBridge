# Privacy Notice acceptance — implementation contract

**Current notice identifier:** `mathsbridge-privacy-notice-v1`

## Security correction

Supabase Auth `raw_user_meta_data` is supplied by the signup client and is user-controlled. A field such as `privacy_notice_accepted=true` cannot be treated as proof that the caregiver accepted the notice. The database signup trigger now creates the caregiver profile without recording consent.

## Required application flow

1. Display the complete Privacy Notice and its current version identifier.
2. Require an explicit, unambiguous acceptance action before learner information can be created or paired.
3. After caregiver authentication, call the authenticated RPC `mb_accept_privacy_notice` with the exact current notice identifier.
4. The database derives the caregiver identity from `auth.uid()`; the caller cannot submit a different caregiver ID or timestamp.
5. The database records an append-only receipt in the private schema and updates the caregiver's current consent fields.
6. Learner creation checks the private receipt for the current notice version. Signup metadata alone cannot satisfy this check.

## Important limitations

- The UI must not pre-check the acceptance control or call the RPC merely because signup succeeded.
- A successful RPC call is evidence that the authenticated account invoked the acceptance action; it is not proof of a person's legal identity or a substitute for legal review of the notice.
- The application must show the exact notice associated with `mathsbridge-privacy-notice-v1`. If the notice text changes materially, issue a new version identifier and require fresh acceptance.
- The current frontend has not yet implemented signup, notice display, or the acceptance screen. This migration establishes the database enforcement contract; it does not claim the complete user journey is implemented.
- Apply this migration only to the local/development database after review. Do not run it against the production-reserved project.

## Verification required

- Signup with forged consent metadata does not create a receipt or populate accepted fields.
- An unauthenticated caller cannot invoke the consent RPC.
- An authenticated caregiver can accept only the exact current notice version.
- A caregiver without a receipt cannot create a learner.
- A caregiver with a receipt can create a learner, and the receipt remains private to trusted database code.
