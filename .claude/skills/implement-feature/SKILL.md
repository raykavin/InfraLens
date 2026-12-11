---
name: implement-feature
description: Workflow for implementing or changing a feature in this Go + React project, from requirement to validated, documented change - backend (domain, ports, use case, adapters, wiring, Swagger), frontend (API functions, hooks, components, states, accessibility) or both, keeping the API contract in sync. Use when asked to add or change an endpoint, use case, entity, repository, integration, screen, form or component.
argument-hint: "[feature or change description]"
---

# Implement a feature

Feature: $ARGUMENTS

Work through the steps in order. Architecture and layer rules are in
`AGENTS.md`; read the rule file of each area before editing it (table in
`AGENTS.md`). Skip the backend or frontend steps the feature doesn't touch.

## 1. Understand the expected behavior

- Re-read the requirement. If an ambiguity would change the implementation
  (HTTP verb, response shape, permission name, transaction, screen states,
  internal vs public page), ask before writing code.
- Decide which side(s) and layer(s) own the change: backend `domain`,
  `usecase`, `adapter/inbound/http`, `adapter/outbound`; frontend
  `src/api/`, `src/features/<feature>/`, `src/components/`.

## 2. Identify affected contracts

- Existing route (request/response shape, status code, verb)? A break needs
  approval (`AGENTS.md`, "Ask for explicit approval before") and updates the
  frontend in the same change.
- Database schema? Follow the project's mechanism
  (`.claude/rules/go/database.md`).
- Contract consumed by another service, or a screen users rely on? Be
  explicit about compatibility.
- New dependency on either side? Needs approval.

## 3. Find existing examples and building blocks

- Search the repository for a similar implementation first: endpoints,
  search/list use cases, `TransactionRunner`, authenticated routes, API
  functions, hooks, forms, tables, empty/error states.
- Backend: check gobox (`.claude/docs/gobox.md`) and `go.mod`. Frontend:
  check `package.json`, `src/components/` and the tokens in `src/index.css`.

## 4. Backend (in `backend/`)

1. Rules and invariants in `internal/domain`; shared sentinels in
   `internal/domain/errs`.
2. Port interface in `internal/port/`; use case in
   `internal/usecase/<context>/<operation>.go`.
3. Repository in `internal/adapter/outbound/<tech>/` (schema through the
   project's mechanism; multi-table writes in a `TransactionRunner`;
   `Preload` for associations; `gobox/pagination` for search).
4. DTOs in `internal/dto/`, presenter in `.../http/presentation/`, handler in
   `.../http/handler/` with Swagger annotations and explicit error mapping
   (field errors with `details.field`).
5. Route + authentication + operation permission (`"resource:action"`) +
   CSRF when the session cookie is accepted, in `route.go`
   (`.claude/rules/shared/security.md`).
6. Wiring in `internal/app/`; new settings via `/add-config`.
7. `make back-swagger` when an endpoint changed.

## 5. Frontend (in `frontend/`)

1. Types and API functions mirroring the DTOs/Swagger (`src/api/` or
   `src/features/<feature>/api.ts`), through the shared client
   (`.claude/docs/fullstack-integration.md`). `/connect-endpoint` does this
   step.
2. A hook that owns loading, error and success, aborting on unmount.
3. Components: feature component connecting the hook, presentational pieces
   reused or added (`/add-component`), every state rendered, errors mapped by
   status, forms with client and server validation
   (`.claude/rules/react/components.md`).
4. Accessibility, responsiveness and the existing visual system
   (`.claude/rules/react/ui.md`); decide whether the screen is internal or
   public and apply only the matching guidance.
5. Look at the result in the running app (`make back-run` + `make front-dev`;
   agent-browser when installed) at mobile and desktop widths.

Don't refactor unrelated code; list improvement opportunities in the report.

## 6. Tests

- Backend: `.claude/rules/go/testing.md` (endpoint → 401/403, success, 400,
  404; use case → happy path + business error; concurrency always).
- Frontend: `.claude/rules/react/testing.md`. Without a test runner, say so
  and describe what you checked in the browser; don't add a runner without
  approval.

## 7. Validate and document

- Run `/validate` (it checks the side(s) that changed).
- Update `README.md`/`MANUAL.md` and the agent instructions if the change
  alters what they describe.
- Optionally ask `code-reviewer`, plus `security-auditor` for auth/secrets
  changes and `ui-reviewer` for UI changes, to review the diff
  (`/review-changes` does all three).

## 8. Report

State what changed (files, routes, schema, screens), why, the decisions you
made and why, contract changes on both sides, remaining risks, and the
validation commands with their results, including skipped or failed steps.
Confirm that any approval-gated operation was approved before it ran.
