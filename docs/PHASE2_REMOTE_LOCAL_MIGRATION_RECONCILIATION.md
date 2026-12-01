# Phase 2 remote/local migration reconciliation

**Status:** Blocking review item; no database operation is authorised by this document.

## Why this reconciliation is required

The local Docker database report from 1 December 2026 records the first fourteen local migration versions as applied. In particular:

| Version | Local migration recorded in the user's working tree |
|---|---|
| 20261201130000 | enable_pgtap.sql |
| 20261201140000 | browser_role_acl_hardening.sql |

The GitHub branch `security/remediation` currently contains different files at those same versions:

| Version | GitHub `security/remediation` migration |
|---|---|
| 20261201130000 | server_recorded_privacy_consent.sql |
| 20261201140000 | consent_status_rpc.sql |
| 20261201150000 | guardian_attestation_receipts.sql |
| 20261201160000 | require_guardian_consent_for_learners.sql |

The local working tree also has pending versions 1500–1900, with 1500–1800 implementing consent and 1900 tightening learner update permissions. Therefore the local database migration ledger and GitHub branch do not describe the same migration history.

## Required safeguards

1. Do not merge this branch into `security/remediation` until the local/remote migration history has been reconciled.
2. Do not edit or replace any migration already recorded as applied in the local database.
3. Do not run `supabase db reset`, `supabase migration repair`, hosted migrations or schema pushes to conceal the mismatch.
4. Compare migration filenames, checksums/content and the local migration ledger before choosing the canonical forward-only sequence.
5. Preserve the local pgTAP and browser-role ACL migrations as applied history.
6. Re-version only pending migrations where necessary; do not reuse an already-applied version for different SQL.
7. Ensure the first deployable consent migration enforces guardian attestation. Do not expose an intermediate state in which an ordinary consent receipt authorises learner creation without attestation.
8. Run the full migration sequence and database tests against a disposable local database after reconciliation. The hosted MathsBridge-Dev project remains untouched.

## Work completed on this branch

- Added `supabase/tests/learner_update_acl_assertions.sql` to assert effective browser-role update privileges.
- Added `supabase/migrations/20261201200000_restrict_learner_profile_updates.sql` to revoke table-level UPDATE and re-grant only `display_name` and `grade` to authenticated users.
- Added `supabase/tests/pairing_atomicity_assertions.sql` to verify failed caregiver-link creation rolls back learner creation.

These files are reviewable branch changes only. They have not been applied to a database, and no CI result is claimed here.

## Next safe integration sequence

1. Obtain a fresh local migration ledger and compare it with the exact branch tree.
2. Identify the common applied migration prefix by version and SQL content, not version number alone.
3. Retain all already-applied local files unchanged.
4. Rebuild a single forward-only pending migration sequence with guardian attestation required from its first deployable state.
5. Place the learner profile ACL correction after all earlier pending migrations.
6. Run schema, ACL, consent, pairing, atomicity, business-rule and edge-case tests on a disposable local database.
7. Only then open or update the integration PR.
