# Phase 2 remote/local migration reconciliation

**Status:** Blocking review item; no database operation is authorised by this document.

## Migration-history reconciliation

The local Docker database report from 1 December 2026 records fourteen migrations as applied. In particular:

| Version | Applied local migration |
|---|---|
| 20261201130000 | enable_pgtap.sql |
| 20261201140000 | browser_role_acl_hardening.sql |

The original review flagged a possible content mismatch at those versions. The proposal branch now includes the local pgtap and browser ACL migration files at those versions. Because the files are currently untracked in the user's local working tree, compare their exact contents before pulling or checking out this branch; do not overwrite local files blindly.

The uploaded local migration archive contains pending versions 1500-1900. The five pending files were tested unchanged in disposable CI branch [PR #5](https://github.com/Bao992/MathsBridge/pull/5), run [46708369331](https://github.com/Bao992/MathsBridge/actions/runs/46708369331). The exact-chain run completed successfully: all migrations applied to a clean isolated Supabase database, configured database security assertions passed, and application checks passed (dependency audit, lint, type-check, unit tests and production build).

This proves clean-database compatibility for that exact uploaded chain and the configured final-state assertions. It does not prove the live local database is reconciled, nor does it validate intermediate states between migrations.

## Security finding: consent transition gap

Review of the exact pending SQL identified an avoidable intermediate weakness:

- Migration 1500 creates consent receipts without a guardian-attestation field.
- Its one-argument mb_accept_privacy_notice(text) RPC accepts consent without explicit adult/guardian attestation.
- Its learner-pairing function authorizes learner creation from any receipt matching the notice version.
- Only migration 1700 adds the attestation column and replaces the consent RPC.
- Only migration 1800 changes the consent check used by learner creation to require guardian_attested = true.

If migrations are applied sequentially while the application/API remains available, the database can temporarily accept an ordinary consent receipt and permit learner creation before 1700/1800 complete. A final-state test after all migrations cannot detect that transition gap.

## Initial transition-gap proposal (superseded by the aligned sequence below)

A separate proposal branch, proposal/phase2-consent-transition-hardening, was created from the exact-chain validation branch. It modifies only still-pending consent migrations:

1. Migration 1500 creates guardian_attested boolean NOT NULL DEFAULT false immediately.
2. The initial consent RPC requires the explicit second argument to be true, rejects false/null, and writes a true attestation receipt.
3. The legacy one-argument consent RPC is dropped so it cannot remain as a bypass.
4. Learner creation requires a current guardian-attested receipt from the first consent migration.
5. Migration 1600 reports current consent only for guardian-attested receipts.
6. Migration 1700's ADD COLUMN IF NOT EXISTS and stricter RPC replacement remain compatible/redundant hardening.
7. Migration 1800 repeats the attested receipt requirement; 1900 and the subsequent learner ACL correction preserve server-controlled lifecycle status and restricted profile updates.

The final security assertion was strengthened to check that the legacy one-argument RPC is absent, the two-argument attested RPC exists and rejects non-true attestation, and the receipt column is NOT NULL.

This initial variant was not merged or applied. Its changes to migrations 1500/1600 were reverted to the exact uploaded local sequence, and the final guardian-consent invariant was moved to migration 2400. The aligned sequence is documented below.

## Required safeguards

1. Do not merge test-only PR #4 or #5. They are validation scaffolding, not integration candidates.
2. Do not edit or replace already-applied local migrations 1300/1400.
3. Do not run supabase db reset, supabase migration repair, hosted migrations or schema pushes to conceal the mismatch.
4. Preserve local applied history and compare the exact migration ledger before selecting the canonical sequence.
5. Only modify pending migrations before application; if any become applied, use a new forward-only migration instead.
6. Keep hosted MathsBridge-Dev untouched until explicitly authorised.
7. Do not claim production readiness until the consent UX/legal basis, privacy retention/deletion, hosting region, PIN/session policy decisions and qualified Sepedi/Mathematics/CAPS review are complete.

## Current work

- PR #3: ACL and guardian-consent hardening proposal, draft.
- PR #4: adapted disposable migration validation, draft, do not merge.
- PR #5: exact uploaded local migration validation, draft, do not merge.
- Proposal branch: local migration history aligned through 2700; token-specific learner logout wired through the Edge Function; unlink-vs-idle session diagnostics and idempotent lesson feedback added; CI run #372 passed on the prior edge-case-free head.

## Next verification sequence

1. Require a successful CI run on the exact final proposal head.
2. Compare the local applied migration files and local working-tree status before checkout; do not overwrite untracked files.
3. Keep the app and learner API unavailable while the full migration sequence is applied, then run final-state assertions before enabling traffic.
4. Review the PRD edge-case traceability matrix and complete any remaining acceptance gaps.
5. Obtain the required privacy, safeguarding, hosting-region, Sepedi and Mathematics/CAPS reviews before production release.


## Local migration sequence alignment — 2 December 2026

The local database has advanced beyond the original fourteen-migration checkpoint. The canonical integration sequence preserves the already-applied local versions rather than reusing their timestamps for different SQL:

| Version | Canonical migration |
|---|---|
| 20261201130000 | enable_pgtap.sql |
| 20261201140000 | browser_role_acl_hardening.sql |
| 20261201150000–20261201190000 | Exact uploaded local consent/ACL sequence validated by PR #5 |
| 20261201200000 | reset_expired_pin_lockout.sql |
| 20261201210000 | guard_session_issue_during_pin_lockout.sql |
| 20261201220000 | token_specific_learner_logout.sql |
| 20261201230000 | validate_logout_token_digest.sql |
| 20261201240000 | finalize_guardian_consent_invariant.sql |
| 20261201250000 | restrict_learner_profile_updates.sql |
| 20261201260000 | attempt_submission_idempotency.sql |
| 20261201270000 | session_reason_and_feedback_idempotency.sql |

The proposal-only migrations formerly numbered 2000, 2100 and 2200 are moved to 2500, 2400 and 2600 respectively. Local applied migrations at 2000–2300 are preserved. The new 2700 migration adds a digest-bound revocation reason for caregiver unlink versus idle expiry and a unique per-learner feedback submission key. Versions 1500 and 1600 are restored to the exact uploaded local versions validated by PR #5; 1700–1900 remain unchanged.

The 1500–1800 sequence contains an intermediate consent transition state: 1500/1600 alone do not yet require guardian attestation, while 1700/1800 complete that restriction. Deployment must therefore keep the application and learner API unavailable for the entire migration sequence and enable traffic only after every migration and final-state assertion succeeds. CI applies the complete chain to an isolated disposable database before running tests. This is a deployment gate, not permission to migrate the user's local or hosted database.

The Edge Function logout action hashes the presented learner-session token and calls only the token-specific revocation RPC. The older learner-ID-only RPC is dropped. Regression assertions cover stale-token logout, NULL digest rejection, complete revocation, PIN lockout expiry and session issuance during lockout.

No local database, hosted Supabase project or deployment is changed by this GitHub proposal.

A green CI result is required on the final proposal head after these migration and logout changes; earlier successful runs validate only their own commit.


The 2700 migration and associated API/UI/test changes implement the two previously open traceability items: T-EDGE-4 now distinguishes caregiver unlink from idle expiry for the exact session token, and T-EDGE-6 now makes same-key feedback retries idempotent. These changes remain proposal-only until CI passes on the exact head; no local or hosted database has been changed.
