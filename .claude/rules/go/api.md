---
paths:
  - "backend/internal/adapter/inbound/**"
  - "backend/internal/dto/**"
  - "backend/cmd/api/**"
---

# HTTP API rules

Paths below are relative to `backend/`; run Go commands there.

Patterns and code snippets: `.claude/docs/api-patterns.md`.

## Routes

- Gin through `gobox/httpserver`. Plain `net/http` only for an isolated case
  (e.g. a single-route webhook receiver).
- Fixed prefix `/api/v1`; no `/v2` without a recorded versioning decision.
- Resources in plural kebab-case: `bank-accounts`, `document-types`.
- `GET /resource/:id` reads by ID. `POST /resource/search` with the filter
  and pagination in the body for search/listing (integrates with
  `gobox/pagination`); never `?page=` query strings.
- `PATCH` for updates by default; `PUT` only when the whole resource is
  replaced. Keep the verb an existing endpoint already uses.
- Register routes and middleware in `internal/adapter/inbound/http/route.go`.

## Handlers

- A handler binds and validates the DTO, calls exactly one use case and
  writes the response. No business rules.
- Validation with Gin `binding:"..."` tags (`ShouldBindJSON`); never a
  standalone `validate:` tag. Translate bind errors field by field; never
  return the validator's raw message to the client.
- Responses through `gobox/httpserver/respond` (envelope `success`,
  `message`, `data`, `errors`). Import it; don't copy it. Changing an
  existing project's envelope requires approval.
- Map every relevant domain error to its status with `errors.Is`/`errors.As`
  (e.g. `errs.ErrNotFound` → 404). Never let everything fall through to 500.
- `presentation/` maps domain/use-case results to response DTOs; handlers
  don't expose entities directly.

## Authentication and authorization

- Every non-public route group: the authentication middleware from
  `gobox/httpserver/middlewares` (`Authorization`, backed by the local
  `SessionVerifier`), plus an authorization middleware
  (`RequireRole`/`RequireAnyRole`) with a permission specific to the
  operation, named `"resource:action"`. Public routes are only sign-in, the
  first access, logout and health.
- Authorization is declared per route/group, never inside a use case.
- Machine-to-machine clients: OAuth scope + authorized party (`azp`) checks.

## Documentation

- swaggo annotations on every handler (`@Summary`, `@Router`, `@Success`,
  `@Failure`) kept in sync with the actual error mapping; regenerate with
  `make back-swagger` whenever an endpoint changes.

## Frontend consumers

- The SPA in `frontend/` consumes these routes. A change to a route, DTO,
  status code or error mapping updates the frontend types and calls in the
  same change (`.claude/rules/react/api-integration.md`).
- JSON field names are `snake_case`, like gobox payloads (`per_page`,
  `total_pages`, `client_roles`); the frontend types keep the same names.
- Validation errors: one `respond.APIError` per invalid field, with
  `details: {"field": "<json field name>"}`, so forms can show the message
  next to the field (`.claude/docs/fullstack-integration.md`).

## Requires approval

Removing/renaming response fields, changing the envelope, HTTP verb or
pagination format, or removing a required permission on an existing endpoint.
