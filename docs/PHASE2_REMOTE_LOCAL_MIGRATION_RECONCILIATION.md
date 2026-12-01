# Phase 2 remote/local migration reconciliation

**Status:** Blocking review item; no database operation is authorised by this document.

## Migration-history conflict

The local Docker database report from 1 December 2026 records fourteen migrations as applied. In particular:

| Version | Applied local migration |
|---|---|
| 20261201130000 | enable_pgtap.sql |
| 20261201140000 | browser_role_acl_hardening.sql |

The security/remediation branch contains different SQL at those same versions. The local and remote ledgers therefore cannot safely be reconciled by version number alone.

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

## Proposed forward-only correction

A separate proposal branch, proposal/phase2-consent-transition-hardening, was created from the exact-chain validation branch. It modifies only still-pending consent migrations:

1. Migration 1500 creates guardian_attested boolean NOT NULL DEFAULT false immediately.
2. The initial consent RPC requires the explicit second argument to be true, rejects false/null, and writes a true attestation receipt.
3. The legacy one-argument consent RPC is dropped so it cannot remain as a bypass.
4. Learner creation requires a current guardian-attested receipt from the first consent migration.
5. Migration 1600 reports current consent only for guardian-attested receipts.
6. Migration 1700's ADD COLUMN IF NOT EXISTS and stricter RPC replacement remain compatible/redundant hardening.
7. Migration 1800 repeats the attested receipt requirement; 1900 and the subsequent learner ACL correction preserve server-controlled lifecycle status and restricted profile updates.

The final security assertion was strengthened to check that the legacy one-argument RPC is absent, the two-argument attested RPC exists and rejects non-true attestation, and the receipt column is NOT NULL.

This proposal is not yet validated by CI. It is not approved for local or hosted application.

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
- Proposal branch: initial consent transition hardened and final-state regression assertions strengthened; awaiting CI.

## Next verification sequence

1. Run full CI against the hardened proposal branch.
2. Add/execute focused tests for explicit guardian consent, false/null rejection, legacy RPC absence, signup metadata non-consent, and learner creation blocked without an attested receipt.
3. Review the local DB ledger and actual local pending file contents again before any local application.
4. Complete the seven PRD edge-case mappings and endpoint-level tests.
5. Only after these gates, prepare an integration PR with the user's actual local branch as its base.
