# Browser acceptance tests

MathsBridge uses Playwright with Chromium for a free, local browser test. The browser test uses synthetic learner/caregiver sessions and mocked learner API responses; it does not contact the development or production Supabase project and does not create real accounts or learner records.

## Run on Windows

From the repository root in PowerShell:

```powershell
npm install --no-save --package-lock=false @playwright/test
npx playwright install chromium
npm run test:e2e
```

Playwright starts the Vite development server automatically on `http://127.0.0.1:4173` and stops it when the test finishes. The browser test covers topic selection, lesson content, worked examples, practice answer submission, English/Sepedi switching, and the caregiver progress view.

The CI workflow installs the Playwright runner and Chromium on a GitHub-hosted runner; no Vercel Sandbox or paid browser service is used.

## Test boundaries

- `tests/e2e/learner-caregiver.spec.ts` verifies the browser UI and API contract with synthetic test data.
- `supabase/tests/practice_progress_acceptance.sh` verifies the real database functions, answer recording, and caregiver progress aggregation against an isolated disposable Supabase database.
- `tests/components/LearnerLanguageSwitch.test.tsx` verifies language switching and canonical answer identifiers at component level.

These automated checks do not replace a final sign-in test against a real development Supabase Auth account. No production account, real learner data, or production curriculum is used by the browser test.
