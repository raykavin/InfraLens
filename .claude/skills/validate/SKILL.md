---
name: validate
description: Runs this repository's definition-of-done checks and reports the results honestly - backend (go build, go vet, golangci-lint, race-enabled tests) and frontend (ESLint, tsc type check, production build, tests when a runner exists) for the side(s) that changed. Use before declaring any code change complete, or when asked to check, verify or validate the code.
argument-hint: "[backend|frontend|all]"
---

# Validate a change

Scope requested: $ARGUMENTS

## Pick the scope

- `backend`, `frontend` or `all` when given above.
- Otherwise from the change: `git status --short` and `git diff --stat`
  (plus the commits of the current task). Files under `backend/` → backend;
  under `frontend/` → frontend; both, a contract change, `Makefile` or
  `.devcontainer/` → all.

Run each step as a separate command so a failure is attributable. Continue
after a failure only when the remaining steps still give useful signal.

## Backend (from `backend/`)

1. `go build ./...`
2. `go vet ./...`
3. `make back-lint` (`golangci-lint run`)
4. `make back-test` (`go test -v -race ./...`)
5. If an endpoint or its annotations changed: `make back-swagger`, then
   `go build ./...` again.

## Frontend (from the repository root)

1. `make front-lint` (ESLint)
2. `make front-typecheck` (`tsc -b`)
3. `make front-test`: runs the `test` script when `package.json` has one;
   otherwise it prints a notice, and you report "not run (no test runner)".
4. `make front-build` (`tsc -b && vite build`); note large chunk warnings.
5. For visible UI changes: open the running app (agent-browser when
   installed) at mobile and desktop widths and check the changed states;
   otherwise report the visual check as not done.

## Rules

- A step that can't run (tool missing, dependencies not installed, no
  network, toolchain mismatch) is reported as **not run** with the reason;
  never as passed.
- Never delete, skip (`t.Skip`, `.skip`), weaken a test, add
  `eslint-disable`, loosen `tsconfig` or disable a linter to get a green
  result. Fix the cause, or report the failure.
- Fix only failures caused by the current change. Pre-existing failures are
  reported separately, not fixed silently.
- The template has no `backend/.golangci.yml` yet: golangci-lint runs with
  its defaults. Add one only if the task asks
  (`.claude/rules/shared/infrastructure.md`).

## Report format

```
Validation (scope: backend | frontend | all)
- go build ./...         ok | failed (<summary>) | not run (<reason>) | n/a
- go vet ./...           ...
- make back-lint         ...
- make back-test         ... (<n> packages, failures: <names>)
- make back-swagger      ... | n/a
- make front-lint        ...
- make front-typecheck   ...
- make front-test        ... | not run (no test runner)
- make front-build       ... (largest chunk: <size>)
- browser check          ... | not done (<reason>) | n/a
```

Then list any remaining definition-of-done items from `AGENTS.md` that are
not satisfied (missing tests, docs, approvals, contract updates on the
other side).
