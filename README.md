# MathsBridge

MathsBridge is a multilingual Mathematics learning platform for Grades 4–7, beginning with Sepedi and English. The product direction is to make curriculum-aligned Mathematics support more accessible to learners and caregivers, with room to expand to additional South African languages.

## Repository status

The repository contains the Phase 1 responsive web foundation and an in-progress Supabase backend/security implementation.

- The current frontend foundation implements the approved S1 welcome screen and basic client-side route fallback.
- Supabase migrations define the learning, caregiver, learner-session, pairing, and access-control data model.
- The `learner-api` Edge Function provides caregiver and learner operations through trusted server-side access.
- Security remediation is being reviewed in the `security/remediation` branch and its draft pull request.

This is not yet a production-ready release. The complete caregiver sign-up → explicit Privacy Notice acceptance → learner creation → pairing → learner sign-in journey has not passed end-to-end verification. The new consent migration records acceptance through an authenticated RPC and a private receipt; the frontend acceptance screen and end-to-end verification remain outstanding. Signup metadata is not treated as proof of consent. The local Supabase Auth service previously returned HTTP 504 during signup testing.

## Local setup

Requirements: Node.js 24.x, npm 11.x, Git, Docker Desktop and the repository-pinned Supabase CLI 3.0.0.

```sh
npm ci
npm run dev
```

To use local environment variables, copy `.env.example` to `.env` and set only the development Supabase URL and public anon key. Keep real values in the ignored `.env`; never add service-role keys to browser variables.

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
- Migration `20261201130000_server_recorded_privacy_consent.sql` adds an authenticated acceptance action and private consent receipts; see `docs/PRIVACY_CONSENT_IMPLEMENTATION.md`.
- Local security assertions and five learner API smoke checks passed during remediation. CI also passed lint, type-check, unit tests and production build on the initial remediation commit. The latest consent changes are being rechecked. These checks do not replace full integration, deployment, or independent security review.

## Phase 1 routing boundary

Routing uses the browser History API; no routing package is installed. Internal links call `history.pushState`, and back/forward updates from `popstate`. Vite serves the app entry point for direct route loads and refreshes during local development and preview. S1 is the only implemented screen: the approved `/sign-up` and `/login` destinations retain their URL and display S1 as the Phase 1 fallback until those later-phase screens are implemented. Other unknown paths use the same fallback without invented copy. A production static host must be configured to serve `index.html` for app paths; deployment and auth route guards are outside Phase 1.

## Design tokens and accessibility

Approved PRD and harmonised Stitch tokens are in `src/styles/tokens.css`. S1 art-specific sampled colors are named separately. Contrast checks cover the rendered button, badge and text combinations in `tests/unit/design-tokens.test.ts`. Inter is used when available, with the PRD-approved system sans-serif fallback; no remote font or font download is used.

## Human Phase 1 checks

- Compare S1 with `docs/designs/S1.png` at 360px mobile, tablet and desktop widths.
- Navigate using Tab and Shift+Tab; check visible focus, link activation by Enter and minimum 44px targets.
- Switch the browser offline and online; verify the S1 offline banner appears and clears.
- Open `/`, `/login`, `/sign-up` and an unknown path directly, then refresh; verify S1 remains usable and the URL behavior matches the Phase 1 routing boundary above.
