# MathsBridge

MathsBridge is a multilingual Mathematics learning platform for Grades 4–7, beginning with Sepedi and English. The product direction is to make curriculum-aligned Mathematics support more accessible to learners and caregivers, with room to expand to additional South African languages.

## Repository status

The repository contains the responsive welcome experience, caregiver account and settings screens, learner pairing and access screens, a learner topic/lesson/practice workspace, and the Supabase backend/security implementation.

- Caregivers can register with email verification, log in, recover passwords, explicitly confirm adult/guardian eligibility and accept the current Privacy Notice, create learner profiles, generate one-time pairing details, view learner progress and home activities, reset learner PINs, and unlink learners.
- Learners can pair a device or log in with a learner profile ID and PIN, browse published topics and lessons, submit practice answers, review topic progress, explore at-home activities, and send lesson feedback.
- Supabase migrations define the learning, caregiver, learner-session, pairing, consent and access-control data model.
- The `learner-api` Edge Function provides caregiver and learner operations through trusted server-side access.
- Phase 3 implementation and automated validation are tracked in [PR #8](https://github.com/Bao992/MathsBridge/pull/8), stacked on [PR #7](https://github.com/Bao992/MathsBridge/pull/7). Both remain subject to review and have not been merged.

The caregiver sign-in → privacy acceptance → learner creation → pairing → learner PIN sign-in lifecycle has been manually verified in the hosted development preview, including learner session persistence and caregiver PIN reset/session revocation. The isolated CI database suite submits correct and incorrect answers through database RPCs using a disposable synthetic fixture, then verifies learner and caregiver progress calculations. The complete hosted browser practice journey still requires reviewed test content; responsive screenshot comparisons and final security/safeguarding review remain outstanding.

**Prototype and curriculum status:** MathsBridge is an educational prototype, not a curriculum-certified or independently moderated classroom resource. The 14 topic explanations include AI-assisted Sepedi drafts that require independent language review. The 91 questions and worked examples received an AI-assisted preliminary audit, not qualified teacher approval. All 14 topics, lessons, questions and home activities remain Draft and are not visible in the learner catalogue. The dual-review publication gate remains enabled. See [the AI-assisted curriculum audit](docs/PHASE_3_AI_ASSISTED_AUDIT.md), [review queue](docs/CURRICULUM_REVIEW_QUEUE.md) and [reviewer pack](docs/PHASE_3_REVIEWER_PACK.md). Exact 2027 ATP page-level reconciliation remains incomplete because the embedded documents and amended Grade 6/7 plans were not retrievable in the current review session.

Signup metadata is not treated as proof of consent. The transitive `cross-spawn` dependency is pinned to patched 7.1.0.

## Local setup

Requirements: Node.js 24.x, npm 11.x, Git, Docker Desktop and the repository-pinned Supabase CLI 3.0.0.

```sh
npm ci
npm run dev
```

To use local environment variables, copy `.env.example` to `.env` and set only the development Supabase URL and public anon key. Keep real values in the ignored `.env`; never add service-role keys to browser variables. Local caregiver verification and password-reset messages are captured by the local email testing server at `http://127.0.0.1:54324` when the local Supabase stack is running.

The original MathsBridge project is production-reserved. Local Supabase work must use the separate MathsBridge-Dev project. Do not link this working tree to production or run remote migrations as part of local development.

## Project commands

```sh
npm run dev
npm run lint
npm run typecheck
npm run test
npm run test:coverage
npm run build
npx supabase --version
npx supabase status
```

The local Supabase stack can be started with `npx supabase start` when Docker Desktop is healthy. Review migrations before applying them. Never run a database reset against a database containing data you need to preserve.

## Security implementation notes

- Browser clients must use only the public anon key; service-role credentials belong only in trusted server environments.
- The learner API validates request bodies, restricts CORS to the configured app origin, and applies action-specific rate limits.
- Learner PINs and session tokens are stored as hashes; pairing redemption is performed through service-role-only database functions.
- Practice question answer keys and explanations are restricted from browser roles; answer submission uses a trusted database function.
- The legacy pairing redemption RPC is removed by migration `20261201120000_remove_legacy_pairing_rpc.sql`.
- Migration `20261201130000_server_recorded_privacy_consent.sql` adds authenticated acceptance and private receipts. Migration `20261201150000_guardian_attestation_receipts.sql` requires and records the adult parent/legal-guardian attestation. Migration `20261201160000_require_guardian_consent_for_learners.sql` ensures only a current guardian-attested receipt authorizes learner creation and counts as current consent; earlier receipts without attestation do not authorize learner creation. See `docs/PRIVACY_CONSENT_IMPLEMENTATION.md`.
- Local security assertions and five learner API smoke checks passed during remediation. GitHub Actions passed lint, type-check, unit tests and production build for the current frontend implementation. These checks do not replace full integration, deployment, or independent security review.

## Application routes

Routing uses the browser History API; no routing package is installed. Implemented routes are `/` (welcome), `/sign-up` (caregiver registration and Privacy Notice), `/login` (caregiver login and password recovery), `/reset-password` (recovery-link password update), `/caregiver` (caregiver dashboard, learner management and progress), `/settings` (caregiver profile, verified email change and privacy information), and `/learner` (learner pairing, PIN login, topics, lessons, practice, progress and feedback). Other unknown paths return to the welcome screen. A production static host must be configured to serve `index.html` for app paths.

## Design tokens and accessibility

Approved PRD and harmonised Stitch tokens are in `src/styles/tokens.css`. S1 art-specific sampled colors are named separately. Contrast checks cover the rendered button, badge and text combinations in `tests/unit/design-tokens.test.ts`. Inter is used when available, with the PRD-approved system sans-serif fallback; no remote font or font download is used.

## Human Phase 1 checks

- Compare S1 with `docs/designs/S1.png` at 360px mobile, tablet and desktop widths.
- Navigate using Tab and Shift+Tab; check visible focus, link activation by Enter and minimum 44px targets.
- Switch the browser offline and online; verify the S1 offline banner appears and clears.
- Open `/`, `/login`, `/sign-up` and an unknown path directly, then refresh; verify S1 remains usable and the URL behavior matches the Phase 1 routing boundary above.
