---
paths:
  - "backend/**/*_test.go"
  - "backend/**/testdata/**"
  - "backend/**/mocks/**"
---

# Go testing rules

Paths below are relative to `backend/`; run Go commands there.

## Commands

- In `backend/`: `go build ./...` and `go vet ./...` as separate steps,
  then `make back-lint`, then `make back-test` (`go test -v -race ./...`,
  always with `-race`).
- If a step can't run (tool missing, no network), say so in the report.
  Never remove or weaken a test to make validation pass.

## Style

- stdlib `testing` is the standard. Use `testify` only if the project
  already uses it.
- Names `TestXxx_Scenario`; subtests with `t.Run`; table-driven tests for
  multiple input/output cases (a `mutate func(*Input)` per case works well).
- Name tests after the behavior they protect, not the implementation.

## Test doubles, in order of preference

1. Hand-written functional mocks: structs with `func` fields implementing a
   `port` interface.
2. `testify/mock`, when testify is already in use.
3. In-memory SQLite (`file:name?mode=memory&cache=shared`) for repositories
   and real multi-table transactions instead of mocking every collaborator.

Write mocks by hand (shape and placement: `.claude/commands/add-mock.md`).
`make back-mocks` (`scripts/sh/generate-mocks.sh`, Uber mockgen, installed
on first use) exists for projects that adopt generated mocks; use it only
where generated mocks are already in use, and never mix both styles for the
same interface. Frontend tests: `.claude/rules/react/testing.md`.

## Required tests by change type

- New HTTP endpoint: unauthorized/forbidden, success, invalid input (400),
  missing resource (404) when applicable.
- New use case or domain rule: happy path + at least one business error.
- Schema change: migrations (or `AutoMigrate`) apply cleanly on an empty
  database.
- Concurrent code (workers, queues, workflows): always tested.

## Coverage and CI

- No arbitrary coverage gate unless the task asks for one.
- New projects get a lint + build + test pipeline from the start; adding CI
  to an existing repository is a recommendation that requires approval.
