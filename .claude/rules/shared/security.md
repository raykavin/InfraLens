---
paths:
  - "backend/internal/adapter/inbound/http/**"
  - "backend/internal/infra/oidc/**"
  - "backend/internal/infra/httpserver/**"
  - "backend/internal/config/**"
  - "backend/internal/userctx/**"
  - "backend/configs/**"
  - "frontend/src/api/**"
  - "frontend/src/**/auth/**"
  - "frontend/index.html"
  - "frontend/vite.config.ts"
  - "**/.env*"
---

# Security rules (backend and frontend)

No real secret value may appear in any file, log, example, response or
frontend bundle of this repository, only the mechanism that provides it.
Integration details: `.claude/docs/fullstack-integration.md`.

## Authentication

- infra-lens decision (2026-12-17): local accounts replace the SSO (the
  template's default, `gobox/oidcauth`, is no longer used for sign-in).
  Users sign in with a username and password in `usecase/auth` +
  `handler/auth.go`, behind gobox's `Authorization` (backed by
  `SessionVerifier`), `RequireRole`, `CSRF` and `RateLimitByIP`.
- Passwords exist only as argon2id hashes (`infra/crypto.Argon2id`, PHC
  format, constant-time verification); never store, return, log or put
  them in an audit detail. A new password has at least 12 characters and is
  not the username; changing or resetting it ends the account's other
  sessions.
- Sign-in answers the same for an unknown user, a wrong password and a
  locked account (no username enumeration), and spends a hash verification
  for unknown users too; wrong passwords in a row lock the account for a
  while (`auth.max_failed_logins`, `auth.lockout_duration`).
- Sessions are server-side (PostgreSQL) behind an opaque, HttpOnly session
  cookie, with idle and absolute expiry; the SPA never handles credentials
  beyond the sign-in form (no `localStorage`, `sessionStorage` or readable
  cookies for them).
- The first access (`POST /auth/setup`) makes its author the administrator
  only while no account has a password, serialized by a database lock:
  open the platform before anyone else can reach it. Administrators can't
  disable or demote themselves, and the last enabled administrator stays.
- Don't add self-registration, password e-mails or other accounts sources
  without a recorded decision.

## Authorization

- Declarative per route (`RequireRole`/`RequireAnyRole`, permission
  `"resource:action"`); M2M uses OAuth scopes plus `azp`. Never inside a use
  case.
- Hiding a button or route in the UI is UX, not security: every protected
  action is enforced by the backend. Permission checks in the frontend use
  the `permissions` returned by `/auth/session` (`useCan`) only to decide
  what to render. Roles map to profiles and permissions only in
  `internal/domain/access`.

## CORS, CSRF, cookies

- CORS only through `gobox/httpserver/middlewares` with the explicit origin
  allowlist from `cors.allowed_origins`; never `*` with credentials. Add
  each real frontend origin there; nothing else.
- Any route that accepts the session cookie needs the CSRF middleware. A
  route reading the session cookie without CSRF is a security gap: report it
  and treat the fix as a change that requires approval.
- The frontend sends `credentials: 'include'` and echoes the `csrf_token`
  cookie in the `X-CSRF-Token` header on every mutating request, through the
  API client only.
- Auth cookies are HttpOnly; `cookie_secure: false` only for plain-HTTP
  local development.

## Secrets and configuration

- Backend secrets only in gitignored files (`backend/configs/*.yml`,
  `.devcontainer/.env.local`) or deploy-time environment variables;
  `configs/*.example.yml` holds placeholders such as `"changeme"`.
- The frontend has no secrets: every `VITE_*` variable and everything in
  `src/` or `public/` ships to the browser. API keys for third-party
  services are used by the backend, never from the SPA.
- Never commit a real value, not even temporarily or on a feature branch.
  If you see something that looks like a real credential, don't reproduce
  it anywhere; report only its location.

## Frontend exposure

- Render user or server data as text (React escapes it). No
  `dangerouslySetInnerHTML` unless the content is sanitized with a vetted
  library and the use was approved.
- Validate URLs from data before using them in `href`/`src` (reject
  `javascript:` and unexpected origins); external links opened in a new tab
  use `rel="noopener noreferrer"`.
- Don't add third-party scripts, analytics, fonts or iframes to
  `index.html` or components without approval; they receive user data.
- Error screens show friendly messages, never stack traces, raw server
  errors or request payloads.

## Webhooks and abuse

- Static tokens: compare SHA-256 digests with `subtle.ConstantTimeCompare`
  (never `==`) and redact the token from access logs and URLs before logging.
- M2M OIDC webhooks: require a known scope and `azp`, not just a valid token.
- gobox does not mask PII automatically: redact national IDs, emails, phone
  numbers and banking data before logging at any level, on either side
  (no `console.log` of user data in committed frontend code).
- Rate limiting (`middlewares.RateLimitByIP`) is not wired by default;
  recommend it for public login and webhook endpoints.

## Checklist for a new endpoint and its screen

1. Authentication middleware on the right route group.
2. Operation-specific permission or scope.
3. CORS via gobox middleware; CSRF if the route uses the session cookie.
4. Input validated through binding tags, without leaking validator messages.
5. No sensitive data logged unredacted.
6. Frontend calls go through the API client (credentials + CSRF header);
   nothing sensitive stored in the browser.
