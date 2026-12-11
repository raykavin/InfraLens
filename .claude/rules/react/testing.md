---
paths:
  - "frontend/**/*.test.ts"
  - "frontend/**/*.test.tsx"
  - "frontend/**/*.spec.ts"
  - "frontend/**/*.spec.tsx"
  - "frontend/src/test/**"
  - "frontend/vitest.config.*"
  - "frontend/playwright.config.*"
---

# Frontend testing rules

Paths are relative to `frontend/`. Backend tests: `.claude/rules/go/testing.md`.

## Current state

- No frontend test runner is configured: `package.json` has no `test`
  script and `make front-test` only prints a notice. Until one is adopted,
  validate frontend changes with `make front-lint`, `make front-typecheck`,
  `make front-build`, and by checking the running app (agent-browser when
  installed) for UI changes.
- Adopting a runner is a dependency decision that needs approval. The
  natural fit for this stack is Vitest (shares Vite's config) with React
  Testing Library and `@testing-library/user-event`, plus a `test` script
  (`vitest run`) so `make front-test` runs it. Propose it; don't install it
  as a side effect of another task.

## How to test (once a runner exists)

- Test behavior the user can observe, not implementation details: query by
  role, label and text (`getByRole('button', { name: 'Save' })`), interact
  with `user-event`, assert on what is rendered or called.
- No snapshot tests of whole components; no assertions on internal state,
  hook calls or CSS class names.
- Mock the network at the API boundary (`src/api/` functions or `fetch`),
  never React itself or child components. Cover success, error and empty
  responses.
- Files next to the code: `Component.test.tsx`, `useThing.test.ts`.
- Names describe behavior: "shows an error when saving fails".

## Required tests by change type

- New component with logic or states: renders each state (loading, error,
  empty, success) and its main interaction.
- New form: required-field validation, server field errors mapped to the
  fields, double-submit prevention.
- New API function or hook: maps the envelope and each error status
  correctly; aborts on unmount.
- Bug fix: a test that fails without the fix.

## End-to-end

- Browser end-to-end tests (Playwright or similar) are a separate decision;
  until then, use agent-browser for manual checks and say what you checked.
- Never remove or weaken a test to make validation pass; if a step can't
  run, say so in the report.
