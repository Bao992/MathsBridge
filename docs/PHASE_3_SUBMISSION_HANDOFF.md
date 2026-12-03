# MathsBridge Phase 3 — Engineering Submission Handoff

**Date:** 3 December 2026  
**Repository:** https://github.com/Bao992/MathsBridge  
**Phase 3 branch:** `phase3/learner-overview-acceptance`  
**Submission scope:** Engineering implementation and verification handoff; not a production-release approval.

## Executive summary

Phase 3 delivers the caregiver authentication and profile experience, learner pairing/access lifecycle, and caregiver-facing learner overview. The current PR #8 head passed the application and isolated database migration/security CI jobs. The hosted development preview has been used to verify caregiver dashboard access, learner sign-in, learner dashboard rendering and learner session persistence after refresh.

The database CI suite now also exercises correct and incorrect practice submissions through the database RPCs using a disposable synthetic fixture. It verifies that learner and linked-caregiver topic progress both report two attempts, one correct answer and 50% accuracy. The fixture is automatically removed and is never published to a learner-facing environment.

**Important boundary:** this is an engineering submission, not a declaration that MathsBridge is ready for production. The learner UI currently shows no Grade 4 lessons because curriculum remains Draft pending qualified Sepedi and Mathematics/CAPS review. Therefore the complete hosted browser journey from lesson selection through practice submission to caregiver dashboard refresh has not yet been verified.

## Pull requests

- [PR #7 — caregiver authentication and profile shell](https://github.com/Bao992/MathsBridge/pull/7)
- [PR #8 — learner overview card and acceptance](https://github.com/Bao992/MathsBridge/pull/8), stacked on PR #7

Both PRs are open, Draft and unmerged. No review submissions or inline review threads were found at the time this handoff was prepared.

## Verified implementation

- Caregiver registration, email confirmation, login, password recovery and session handling.
- Explicit adult/guardian attestation and server-authoritative Privacy Notice acceptance.
- Caregiver dashboard, settings, linked learner creation and management.
- Learner pairing, PIN login, PIN reset and unlink/session revocation controls.
- Caregiver learner overview with latest topic, last activity and practice accuracy.
- Learner topic/lesson/practice workspace and server-side answer submission/progress functions.
- SPA fallback routing for direct Vercel preview navigation.
- Database access-control hardening and learner API origin restrictions.

## Verification evidence

### Automated CI

- Latest completed code verification before the documentation-only handoff: [Run 47030513056](https://github.com/Bao992/MathsBridge/actions/runs/47030513056), commit `4d5c5c290a32927d4668112d6f856b02c13bffab` — both application and database migration/security jobs passed.
- Application checks include dependency audit, lint, TypeScript, unit tests and production build.
- Database checks include clean isolated migration replay, security assertions, Auth email-flow checks, concurrency checks and the disposable practice/progress acceptance fixture.
- The consent-flow regression fix on commit `92341ef9cf27e777d1c18ccc725377b1a442b115` was verified by [Run 47034071613](https://github.com/Bao992/MathsBridge/actions/runs/47034071613), with both application and database migration/security jobs passing. Subsequent documentation-only audit updates are tracked in [Run 47035396823](https://github.com/Bao992/MathsBridge/actions/runs/47035396823); application verification has passed, while the database job is still running at the time of this handoff update. Do not claim the latest documentation head is fully verified until that job completes.

### Hosted development preview

Preview opened by the owner: https://mathsbridge-gtwdhf1rg-bao-kekana-s-projects.vercel.app

Owner-provided screenshots confirm:
- Welcome page and navigation.
- Learner pairing and learner login forms render.
- Caregiver dashboard renders in the authenticated caregiver session.
- Linked Grade 4 test learner is visible.
- Learner sign-in reaches the learner dashboard.
- Learner dashboard remains available after refresh.

The learner catalogue displays no lessons for Grade 4 because the topics remain Draft. The caregiver dashboard consequently shows no topic activity and no practice attempts for the linked learner.

## Remaining work and explicit limitations

| Item | Status / next action |
|---|---|
| Application and database CI on code head | Passed |
| Hosted caregiver and learner access | Owner-verified |
| Database practice submission and progress calculations | Passed in isolated CI with disposable synthetic fixture |
| Full hosted UI lesson → practice → caregiver refresh | Pending reviewed test content and safe non-production acceptance |
| Responsive visual comparison against approved references S2, S3, S10, S11, S12 and M1 | Outstanding |
| Qualified Sepedi translation review | Outstanding |
| Qualified Mathematics/CAPS content review | Outstanding |
| Final safeguarding and security sign-off | Outstanding |
| Leaked-password protection | Disabled in development; resolve availability/configuration before production |
| Shared development migration-history provenance discrepancy | Requires controlled review and reconciliation; do not edit ledger ad hoc |

## Curriculum safety

The development inventory contains 14 topics, 14 lessons, 91 practice questions and 14 home activities across Grades 4–7. All topics remain Draft. They must not be published until qualified Sepedi and Mathematics/CAPS reviewers approve the content and the owner approves a controlled publication plan.

The synthetic CI fixture is test data only. It is not part of the learner curriculum and is automatically cleaned up.

## Release decision

**Engineering handoff: suitable for engineering submission.** The latest application and database CI validation passed on PR #8 head `92341ef9cf27e777d1c18ccc725377b1a442b115` in Run 47034071613. The run includes the consent-flow regression test fix and both required jobs passed. This is not production-release approval.

**Production release: not approved.** External content review, safeguarding/security sign-off, responsive visual acceptance, hosted practice acceptance and migration-provenance reconciliation remain open. PR merges, production deployment, production data changes and curriculum publication are separate approval gates.

## Relevant records

- [Phase 3 progress](PHASE_3_PROGRESS.md)
- [Phase 3 release readiness and external review pack](PHASE_3_RELEASE_READINESS.md)
- [PR #7](https://github.com/Bao992/MathsBridge/pull/7)
- [PR #8](https://github.com/Bao992/MathsBridge/pull/8)
- [Latest completed application and database CI](https://github.com/Bao992/MathsBridge/actions/runs/47034071613)


## Latest verification refresh — 2026-12-03

- Current PR #8 head: `681e42c6a2ce78607dd66d12412ac918a87fb26a`.
- [GitHub Actions run 47036019807](https://github.com/Bao992/MathsBridge/actions/runs/47036019807) completed successfully on this exact commit. Both **Verify application** and **Verify database migrations and security** passed.
- Vercel preview deployment for the same commit is READY: https://mathsbridge-a823298cc-bao-kekana-s-projects.vercel.app (deployment `dpl_EZ7whMqQcaqowbZjUXneoWvo8R5U`). This is a Preview deployment, not Production.
- A source-level responsive/accessibility inspection is recorded in `docs/PHASE_3_RELEASE_READINESS.md`. It confirms responsive CSS patterns, focus-visible rules and reduced-motion support, but does not establish screenshot parity or assistive-technology acceptance.
- Authenticated visual comparison against S2, S3, S10, S11, S12 and M1 remains outstanding. A full browser accessibility audit and hosted lesson → practice → caregiver-refresh journey also remain outstanding.
- PR #7 and PR #8 remain open, Draft and unmerged. No merge, production deployment, curriculum publication, production data mutation or migration-ledger repair was performed.
