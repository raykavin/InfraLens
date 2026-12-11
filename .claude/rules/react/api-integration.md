---
paths:
  - "frontend/src/api/**"
  - "frontend/src/**/api/**"
  - "frontend/src/**/*Api.ts"
  - "frontend/src/**/*.api.ts"
  - "frontend/src/**/auth/**"
  - "frontend/src/vite-env.d.ts"
  - "frontend/vite.config.ts"
---

# Frontend API integration, auth and errors

Paths are relative to `frontend/`. Contract, auth flow and snippets:
`.claude/docs/fullstack-integration.md`. Backend side:
`.claude/rules/go/api.md`.

## One API client

- `src/api/` holds the only `fetch` wrapper: base URL from
  `import.meta.env.VITE_API_BASE_URL` (empty = same origin), JSON
  serialization, `credentials: 'include'`, the `X-CSRF-Token` header on
  mutating requests, envelope parsing and error normalization. Features call
  typed functions built on it; components never call `fetch`.
- Paths start with `/api/v1`. Don't hard-code hosts or ports.
- Every request accepts an `AbortSignal`; hooks abort on unmount and when a
  newer request replaces an older one (search-as-you-type, filters).
- Add timeouts or retries only where the use case needs them; never retry
  non-idempotent requests (`POST`, `PATCH`, `DELETE`) automatically.

## Types and the contract

- Request and response types mirror the backend DTOs and Swagger
  definitions, with the same `snake_case` field names. Convert to other
  shapes in one place (a mapper next to the API function), not across
  components.
- Lists use the gobox pagination shape (`data`, `total`, `page`, `per_page`,
  `total_pages`, `has_next`, `has_prev`) through `POST /<resource>/search`.
- When an endpoint changes, its frontend types and callers change in the
  same change; when they disagree, the backend contract (Swagger and code)
  wins and the mismatch is reported.

## Errors

- Normalize every failure into one `ApiError` type carrying the HTTP status
  and the envelope's `errors[]` (`code`, `message`, `details`); network
  errors and aborts are distinct cases (an abort is not shown as an error).
- Map by status in the calling hook or view: 400/422 → field and form
  messages; 401 → session expired, go to login; 403 → "not allowed" state;
  404 → not-found state; 409 → conflict message; 5xx and network → generic
  message with retry. Never show raw server text, stack traces or payloads.
- Log unexpected errors through one place in `src/api/` (no scattered
  `console.log` of responses).

## Authentication

- The backend owns the session and renews it itself (no refresh call from
  the SPA). The SPA navigates to `/api/v1/auth/login?redirect_uri=<relative
  path>` to sign in (from `/login`), reads the user and permissions from
  `GET /api/v1/auth/session` (`features/auth`: `useSession`, `AuthGate`),
  treats a 401 from any call as "session ended" (the query client re-reads
  the session and the gate goes to `/login`), and calls
  `POST /api/v1/auth/logout` to sign out, then navigates to the returned
  `logout_url`.
- No tokens in JavaScript; no `Authorization` headers built in the browser
  for user sessions.
- Permission-based rendering uses `permissions` from `/auth/session`
  (`useCan`) and never replaces backend authorization.

## Environment and dev server

- Declare every `VITE_*` variable in `src/vite-env.d.ts`. They are public
  and fixed at build time; the production value of `VITE_API_BASE_URL` is a
  build argument of `frontend/Dockerfile`.
- The dev proxy in `vite.config.ts` (`/api` → `http://localhost:3000`,
  port 8080, `strictPort`) is shared configuration; changing ports also
  changes `docker-compose.yml`, `devcontainer.json` and the backend CORS
  allowlist, so it needs approval.
