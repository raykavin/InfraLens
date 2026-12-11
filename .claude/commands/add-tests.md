---
description: Add or complete tests for a Go package, file or function (race detector), or for a frontend component, hook or API function once a test runner exists, following the repository's testing rules.
argument-hint: "<backend package/file/function or frontend file>"
disable-model-invocation: true
---

# Add tests

Target: $ARGUMENTS

## Backend target (`backend/...`)

1. Read `.claude/rules/go/testing.md` and the target code. Identify its
   layer and the behavior worth protecting: happy path, business errors,
   input validation, edge cases, and for HTTP handlers the required cases
   (unauthorized/forbidden, success, 400, 404 when applicable).
2. Reuse the package's existing test helpers and style.
3. Write tests: stdlib `testing`, `TestXxx_Scenario` names, `t.Run`
   subtests, table-driven when several inputs share the same assertions;
   test doubles in the rule's order of preference (hand-written functional
   mocks, `.claude/commands/add-mock.md`; testify only if already used;
   in-memory SQLite for repositories and transactions); assert on behavior
   and returned errors (`errors.Is`).
4. In `backend/`: `go test -race -run '<TestName>' ./<package>/...` until
   green, then `go vet ./...`.

## Frontend target (`frontend/...`)

1. Check `frontend/package.json` for a `test` script. If there is none,
   stop: report that no test runner is configured, propose the one in
   `.claude/rules/react/testing.md` and wait for approval. Don't install
   anything as part of this command.
2. Otherwise read `.claude/rules/react/testing.md` and the target. Cover the
   states and interactions the user sees (loading, error, empty, success;
   form validation; status-specific API errors), querying by role and label.
3. Mock at the API boundary, reuse existing test utilities, and run the
   project's test script for the new file until green, then
   `make front-lint` and `make front-typecheck`.

## Both

- Don't change production code to make it testable without asking. If the
  code is hard to test (hidden dependencies, global state, effects doing too
  much), report it and propose the refactor.
- Report the cases covered, the cases deliberately left out and why, and
  the command output summary.
