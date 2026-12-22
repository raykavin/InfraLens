# AGENTS.md

Shared instructions for every AI coding agent working in this repository
(Claude Code, Codex, Cursor, Copilot, ...). Claude Code imports this file from
`CLAUDE.md`; other agents read it directly. Keep tool-specific guidance out of
this file.

## Purpose

Template for full-stack applications: a Go REST API in `backend/` (hexagonal
architecture, shared library
[`github.com/raykavin/gobox`](https://github.com/raykavin/gobox) for config,
logging, HTTP server, OIDC, database, pagination and health checks) and a
React + TypeScript single-page application in `frontend/` (Vite), developed
in one dev container. A real project is created by cloning the template and
running `./init.sh`; confirm the product's purpose in `README.md` before
acting.

**Product: infra-lens.** This repository is the infra-lens platform: agentless
monitoring of Linux servers over SSH (Go API with a built-in single-instance
collector, React UI, PostgreSQL). Users sign in with local accounts
(decision of 2026-12-17, replacing the SSO): a username and a password kept
only as an argon2id hash (`infra/crypto.Argon2id`), sign-in through
`usecase/auth` (wrong passwords in a row lock the account for a while; one
answer for unknown user, wrong password or locked account), server-side
sessions in PostgreSQL behind an opaque HttpOnly cookie, idle and absolute
expiry. Each account has one of the three built-in profiles in
`internal/domain/access`, read at every request (a profile change or a
disabled account applies at once); every route declares its
`resource:action` permission. While no account has a password, the first
access (`POST /auth/setup`) makes its author the administrator, once;
administrators manage the accounts in Acessos (`usecase/user`: create,
profile, reset password, disable; never their own profile or status, and
never the last enabled administrator).
Operational settings (`internal/domain/settings`, `usecase/settings`) are
the config.yml defaults overridden globally in the UI and, for host alert
thresholds, per server (precedence: file < global < server); consumers read
`port.Settings.Current()` at each use, so changes apply without a restart.
Collections connect in one of two modes chosen there
(`monitoring.persistent_connections`): a new SSH connection per collection
(interval longer than the connect and command timeouts together), or one
connection per server account kept open between collections and shared
with the Docker collection (`adapter/outbound/sshclient/pool.go`; interval
longer than the command timeout; checked every
`monitoring.keepalive_interval`, renewed by a new login after
`monitoring.connection_max_age`, replaced when the credential or trusted
host key changes, closed when the mode is turned off). The host collection
interval goes down to 5 s.
The operations view of the platform itself (`GET /platform/status`,
permission `platform:read`, operator and admin; `usecase/platform`, rules
in `domain/platform`) judges the API, database, collectors, notification
pipeline, retention and sign-in apart from the monitored fleet, as normal,
attention, critical, unavailable, maintenance or unknown: a signal that
cannot be read is unknown, never normal. It is computed at most every 5 s
for all callers, never fails when the database is down, and reads API
traffic from an in-memory counter (`adapter/inbound/http/metrics.go`, the
last hour per minute, reset on restart).
Personal preferences (`usecase/account`) are one JSON document per user,
always taken from the session. Notification rules (`usecase/rule`) route
alert transitions to webhooks and users' browsers; `usecase/delivery`
dispatches them from an outbox written with each alert event and sends
them at least once (retries with backoff and jitter, a storm guard per
destination), never promising exactly once. Operating guide, methodology and limitations:
`MANUAL.md`, section 15. Security invariants that every change must keep:
private keys are never returned, logged or downloadable; a decrypted
credential is used only to log in, also with persistent connections (the
pool keys connections by an HMAC under a per-process key and the
connection drops the parsed key after the handshake); temporary
passwords/keys used for key installs live only in memory during the
operation; the master key comes from env/secret file, never the database or
repository; passwords are never stored, returned or logged (argon2id hashes
only, never in a response) and sessions live in PostgreSQL; the collector
never depends on a user session; nothing changes the remote SSH daemon configuration; Docker monitoring is
observation only (never start/stop/exec/remove containers, read logs, env
values or secrets, expose the Docker API or change groups/permissions) and
Docker failures never affect host availability; webhook secrets and header
values and the browsers' push registration tokens are encrypted with the
master key and never returned or logged (the browser keeps only its token's
SHA-256); push goes through Firebase Cloud Messaging
(`adapter/outbound/fcm`) with the service account from env/secret file,
never the repository, and is off without one; a push carries identifiers
and generic text only (Firebase and lock screens see it), the open page
fetches the details over the session; outgoing notification requests use
the SSRF-checked client in `adapter/outbound/egress` (no redirects, private
addresses only within `notifications.allowed_private_networks`); push is
enabled only by its user, in their own browser.

## Stack

- **Backend:** Go 1.27 · Gin (via `gobox/httpserver`) · GORM (via
  `gobox/database/gorm`) on PostgreSQL only, with versioned SQL migrations
  in `backend/migrations` applied at startup (a Postgres 18 service also
  runs next to the dev container) · `x/crypto/ssh` + `pkg/sftp` ·
  Viper YAML config (via `gobox/config`) · zerolog (via `gobox/logger`) ·
  swaggo/swag · golangci-lint. (`gobox/oidcauth` is used only for the claims type of the gobox authorization middleware.)
- **Frontend:** React 19 · TypeScript 6 (`strict`) · Vite 8 with
  `@vitejs/plugin-react` · ESLint 9 flat config (typescript-eslint,
  react-hooks, react-refresh) · Tailwind CSS v4 + shadcn/ui
  (Radix, `src/components/ui/`, tokens in `src/index.css`) · react-router ·
  TanStack Query · recharts · Vitest + Testing Library · package manager from `PKG_MANAGER` (pnpm by default).
- **Images:** `backend/Dockerfile` (multi-stage Alpine, non-root) and
  `frontend/Dockerfile` (Node build, nginx runtime).
- **Dev environment:** one VS Code dev container (Debian trixie with Go and
  Node.js 24, fish shell).

## Repository layout

| Path | Content |
| --- | --- |
| `backend/` | Go module (`go.mod`; module path `my-app` in the raw template), `configs/*.example.yml`, `scripts/sh/`, production `Dockerfile` |
| `frontend/` | Vite app (`package.json`, `src/`, `public/`, `index.html`), production `Dockerfile` |
| `deploy/docker/` | Server install in the layout of `/var/containers` (compose with `postgres`, `api` and `web`, `build.sh`, `install.sh`, `rebuild.sh`, `services/<service>/.env.example`); see `deploy/README.md` |
| `.devcontainer/` | Dev container, lifecycle scripts, `.env.example` |
| `.claude/` | Rules, references, skills, commands, subagents, hooks and settings for AI agents |
| `Makefile` | Task entry point for both sides |

Go commands run inside `backend/`, Node commands inside `frontend/` (or
through the Makefile from the root). Never put Go files outside `backend/`
or frontend code outside `frontend/`. Each Dockerfile's build context is its
own folder: everything it copies must live there.

## Backend layers and dependencies

Paths are relative to `backend/`.

| Layer | Path | Responsibility |
| --- | --- | --- |
| Entrypoints | `cmd/<binary>/main.go` | Flags, config load, call `internal/app`, start/stop the process. No business logic. One binary per lifecycle (api, worker, migrator). |
| Composition | `internal/app/` | Manual dependency injection, in order: `databases.go` → `repositories.go` → `services.go` → `usecases.go` → `handlers.go`. |
| Domain | `internal/domain/{entity,valueobject,errs}` | Entities, value objects, invariants, shared domain sentinels. No I/O. |
| Ports | `internal/port/` | Interfaces consumed by use cases: repositories, external services, `Logger`. |
| Use cases | `internal/usecase/<context>/<operation>.go` | One business operation per file; orchestrates domain + ports. |
| Inbound adapters | `internal/adapter/inbound/http/` | `handler/` (bind, validate, call one use case, map errors), `presentation/` (map results to responses), `route.go` (routes + middleware), `docs/` (generated Swagger). |
| DTOs | `internal/dto/` | HTTP request/response structs with Gin `binding` tags. |
| Outbound adapters | `internal/adapter/outbound/<tech>/` | Implement ports (e.g. `sqlite/`, `postgres/`); the only place with GORM queries, drivers and third-party clients. |
| Infrastructure | `internal/infra/{httpserver,database,log,crypto,cli}` | Thin bootstrapping wrappers over gobox; `crypto` loads the master key and hashes passwords (argon2id). |
| Config | `internal/config/` | Typed config, `Load(Options)`, per-entry-point `Compose(ValidateX...)`. |
| Request context | `internal/userctx/` | The signed-in actor carried in `context.Context` (audit trail). |

`internal/port/reader/` and `internal/domain/writer/` are reserved
placeholders; confirm their intended use with the maintainer before relying
on them and default to `internal/port/`.

- `domain` imports nothing from `adapter`, `infra`, `config` or `app`
  (GORM tags/types on entities are accepted for persistence mapping).
- `usecase` imports only `domain` and `port`, never `adapter/*` or `dto`.
- `adapter/outbound/*` implements `port` interfaces; handlers never
  implement business rules.
- Wiring happens only in `internal/app/`, called once per `cmd/*/main.go`.
  No DI framework without an explicit decision.

## Frontend structure

Paths below are relative to `frontend/`. Features: `overview`, `servers`,
`containers` (Docker list, server Docker tab, container detail),
`credentials`, `keys` (install/remove wizard and progress), `alerts`,
`incidents`, `settings` (Configurações gerais: `SettingsForm` for global
values and server exceptions, values in use, audit; a field with
`showWhen` (the persistent connection's) is shown and saved only while
the field it depends on has that value), `account` (Minha conta:
identity, own password change, preferences and push devices; `push.ts` drives the
browser's opt-in through Firebase Cloud Messaging (the SDK only in the lazy
`firebaseMessaging.ts`; the browser keeps its token's SHA-256, checked with
Firebase once a day) and the service worker `public/sw.js`, which offers
each push to a visible page first (`usePushInPage`, mounted in the layout:
a toast with the alert's details and its actions) and otherwise shows a
system notification with the same actions; `/alerts?alerta=<id>` opens an
alert's details), `notifications`
(Notificações → Regras: list and `RuleFormDialog`; Entregas: history and
`DeliveryDetailDialog`; Webhooks: list, form and test dialog), `access` (Acessos:
users for administrators (`UsersSection`) and the profiles' permissions), `auth` (login page with the first access, `AuthGate`, `useSession`,
`useCan`, `RequirePermission`, the sidebar user block), `platform`
(Monitoramento, the NOC wall: by default one card per server, or a table
with the same order and reasons (`NocServerTable`, preference
`platform.layout`), most urgent first by `noc.ts` (critical, unavailable, attention, normal, idle; CPU,
memory and disk pressure within each, in 5% steps), critical cards glow,
refreshed by live events and every 30 s; the second view is the platform's
own health from `GET /platform/status`; fullscreen scales with the screen
and keeps it awake; stale data turns every state unknown). UI text is Portuguese (pt-BR); labels for backend
codes live in `src/lib/labels.ts`. Visual system (CentoGrid-inspired
operations console): fixed left sidebar plus a desktop top bar (menu
button that collapses the sidebar to its icons, preference
`layout.sidebar`; breadcrumb, open/critical alerts, live connection,
theme), deep navy canvas in dark and
cool grey in light, flat cards with hairline borders and a faint sheen
(`panel` utility), sharp radii; tokens and the `eyebrow` (uppercase tracked
label), `kicker` (the page's green line over its title), `meta-label`,
`num` and `grid-backdrop` (sign-in and splash) utilities in `src/index.css`
(green `--primary` = primary actions, focus, active navigation and healthy
states, with dark text on it; `--brand-text` for green text; `--status-*`
reserved for state, always with icon and text; cyan leads the chart series;
Inter when installed, else the system UI font; spacing and type scale in
px because the root font is 14px; register new custom font sizes in
`src/lib/utils.ts` so `cn()` keeps them). Shared
pieces in `src/components/` (`PageHeader` and `SectionHead`, `MetricBar`,
`AvailabilityBar`,
`Gauge`, `Sparkline`, `TimeSeriesChart`, `PeriodPicker`,
`SegmentedControl`); status tones and thresholds in `src/lib/status.ts`;
view preferences go through `usePersistentState` over
`src/hooks/usePreferences` (saved in the user's account, cached in
localStorage); the
overview's customizable panel is `features/overview/DashboardGrid` with its
validated layout in `dashboardLayout.ts`.

| Path | Responsibility |
| --- | --- |
| `src/main.tsx` | Bootstraps React; global providers are added here. |
| `src/app/` | App shell: routing, layout, global providers, error boundary. |
| `src/features/<feature>/` | One business area: its components, hooks, API functions and types. |
| `src/components/` | Shared presentational components, no business logic or data fetching. |
| `src/hooks/` | Shared hooks not tied to one feature. |
| `src/api/` | HTTP client, response envelope and error types. The only code that calls `fetch`. |
| `src/index.css`, `src/styles/` | Design tokens and global styles. |

- Components get data through hooks backed by `src/api/`; they never call
  `fetch` directly.
- `components/` and `hooks/` never import from `features/`. A feature may
  import another feature's hooks and its reusable view components
  (`ServerList` (registration table, no metrics), `HostIdentity`, `AlertsTable`, `IncidentsTable`,
  `KeyInstallDialog`, `SettingsForm`), never its private helpers.
- If a project already uses a different layout, follow it.

## How backend and frontend integrate

- **Development:** Vite serves the SPA on `:8080` and proxies `/api` to the
  API on `:3000` (`frontend/vite.config.ts`). `VITE_API_BASE_URL` (from
  `.devcontainer/.env.local`) sets the API origin; empty means same origin,
  through the proxy. The backend's `cors.allowed_origins` lists the
  frontend origin for credentialed calls.
- **Base path:** the SPA may be served at the site root or under a reverse
  proxy's prefix: the `web` image's nginx turns `X-Forwarded-Prefix` into
  the page's `<base href>`, the build uses relative URLs (`base: './'`),
  and the router basename, API URLs, sign-in/out paths and the service
  worker (its scope is the app's root) come from `src/lib/basePath.ts`.
  Never hard-code a root-absolute URL outside the router
  (`deploy/README.md`, "Under a path of another site").
- **Contract:** routes under `/api/v1`; responses use the gobox envelope
  `{ success, message, data, errors }`; search and pagination through
  `POST /<resource>/search`. Swagger (`backend/internal/adapter/inbound/http/docs`)
  documents it, and the frontend types in `src/api/` and `src/features/`
  mirror it.
- **Authentication:** local accounts (see "Product"). The login page reads
  `GET /api/v1/auth/setup` (the first access pending?), posts the username
  and password to `POST /api/v1/auth/login` (or the administrator to
  `POST /api/v1/auth/setup`), reads `GET /api/v1/auth/session` (user,
  profile, permissions), signs out with `POST /api/v1/auth/logout` and
  treats a 401 from any call as "session ended". It sends
  `credentials: 'include'` and echoes the `csrf_token` cookie in the
  `X-CSRF-Token` header on mutating requests (CSRF double submit).
  Rendering by permission (`useCan`) is UX only; the API enforces it.
- **Live updates:** `GET /api/v1/events` (SSE) only says what changed; the
  SPA invalidates TanStack Query caches and re-reads through REST
  (`src/hooks/useLiveEvents.ts`). One stream serves every tab of a browser:
  the tab holding a Web Lock keeps it and relays it on a `BroadcastChannel`
  (over HTTP/1.1 a browser opens 6 connections per host, shared by its tabs,
  and each stream holds one); without Web Locks (no secure context) each
  tab opens its own.
- **A contract change updates both sides in the same change:** handler,
  DTO, Swagger annotations, frontend types and calling code.
- `VITE_*` variables are embedded in the public JavaScript bundle at build
  time: never put secrets in them.

Details and snippets: `.claude/docs/fullstack-integration.md`.

## Commands

Run inside the dev container from the repository root. `PKG_MANAGER` is set
in `.devcontainer/devcontainer.json` (pnpm by default); use the package
manager whose lockfile exists in `frontend/`.

| Task | Command |
| --- | --- |
| Backend compile / vet | `cd backend && go build ./... && go vet ./...` |
| Backend tests (race detector) | `make back-test` (`go test -v -race ./...`) |
| Backend lint | `make back-lint` (`golangci-lint run`) |
| Run the API | `make back-run` (`go run ./cmd/api` in `backend/`; serves on :3000 once wired) |
| Swagger docs | `make back-swagger` |
| Frontend dev server | `make front-dev` (Vite on :8080) |
| Frontend lint | `make front-lint` (`$PKG_MANAGER run lint`, ESLint) |
| Frontend typecheck | `make front-typecheck` (`$PKG_MANAGER run typecheck`, `tsc -b`) |
| Frontend build | `make front-build` (`tsc -b && vite build` → `frontend/dist`) |
| Frontend tests | `make front-test` (`$PKG_MANAGER run test`, Vitest + Testing Library, jsdom) |
| Both sides | `make dev` (API + Vite), `make lint`, `make test` |
| Local run without setup | `make dev-local` (API + Vite; `.dev/` keeps the generated config, master key and, without a reachable PostgreSQL, a local cluster; the first access creates the administrator) |
| Production images / push | `make back-build` · `make back-deploy` · `make front-build-image` (need Docker, i.e. run on the host) |
| Server install (`/var/containers/infra-lens`) | `deploy/docker/build.sh` · `deploy/docker/install.sh` · `make docker-rebuild` (on the host; `deploy/README.md`) |
| Repair AI tooling | `make ai-setup` |

## Conventions

**Shared**
- Code, comments, commit messages and versioned docs in English.
- Make the smallest coherent change; report unrelated improvements instead
  of making them.
- Never expose secrets in code, logs, docs, examples, responses or the
  frontend bundle. If you find a real credential anywhere, report its
  location without reproducing it.
- Real config files (`backend/configs/*.yml`), `.devcontainer/.env.local`
  and `frontend/.env*.local` are gitignored; only `*.example.*` files are
  versioned.
- Update `README.md`, `MANUAL.md`, Swagger annotations and these agent
  instructions in the same change that alters what they describe.

**Backend**
- Idiomatic Go, explicit composition, minimal abstraction; `snake_case.go`
  files; `context.Context` first in every I/O call.
- Before writing a logger, config loader, response envelope, paginator, OIDC
  verifier, DB factory, retry or HTTP client, use gobox
  (`.claude/docs/gobox.md`). Check gobox and `go.mod` before adding a
  dependency.
- Errors: sentinels + `fmt.Errorf("...: %w", err)`; handlers map domain
  errors to HTTP status explicitly. Log through `port.Logger`.
- Every new setting: `mapstructure` field in `internal/config`, a
  `ValidateX` composed by the entry point, and an entry in
  `configs/*.example.yml`.
- Authentication is the local session in `usecase/auth` behind
  `gobox/httpserver/middlewares` (`Authorization` with `SessionVerifier`,
  `RequireRole`, CORS, CSRF, `RateLimitByIP` on sign-in). Never reimplement
  them; a new route gets `RequireRole` with its permission from
  `internal/domain/access`.

**Frontend**
- TypeScript `strict`, no `any` without a comment explaining why; types for
  every API payload.
- Function components and hooks; keep state as local as possible; derive
  instead of duplicating state.
- Every data-driven view handles loading, error and empty states; every
  interactive element works with the keyboard and has an accessible name.
- Reuse the existing tokens in `src/index.css` and existing components
  before adding styles or components.
- A new runtime dependency (router, data fetching, state, forms, UI kit,
  CSS framework, test runner) needs approval; check `package.json` first.

## Rules and references

Read the rule for the area you are about to change before editing it, and
before creating files there. Rules are short and mandatory; references hold
patterns and rationale.

| Area | Rule | Reference |
| --- | --- | --- |
| Security across the stack: auth, CORS/CSRF, secrets, XSS | `.claude/rules/shared/security.md` | `.claude/docs/fullstack-integration.md` |
| Dockerfiles, scripts, Makefile, dev container, CI | `.claude/rules/shared/infrastructure.md` | — |
| Go code, errors, logging, config | `.claude/rules/go/go.md` | `.claude/docs/gobox.md` |
| HTTP API, handlers, DTOs | `.claude/rules/go/api.md` | `.claude/docs/api-patterns.md` |
| Persistence, entities, migrations | `.claude/rules/go/database.md` | `.claude/docs/database-patterns.md` |
| Go tests | `.claude/rules/go/testing.md` | — |
| TypeScript, frontend tooling, dependencies | `.claude/rules/typescript/typescript.md` | — |
| React components, hooks, state, forms | `.claude/rules/react/components.md` | `.claude/docs/react-patterns.md` |
| Frontend API calls, auth, errors | `.claude/rules/react/api-integration.md` | `.claude/docs/fullstack-integration.md` |
| Accessibility, responsiveness, visual consistency, SEO | `.claude/rules/react/ui.md` | `.claude/docs/ui-guidelines.md` |
| Frontend tests | `.claude/rules/react/testing.md` | — |

Procedures: `.claude/skills/implement-feature/` (feature workflow, backend,
frontend or both), `.claude/skills/validate/` (definition of done),
`.claude/skills/bootstrap-project/` (template → real project),
`.claude/skills/deploy/` (production images).

## Working agreement

**Sources of truth, in order:** (1) explicit requirements of the task;
(2) public contracts already implemented (routes, response format, DB
schema, routes and behavior users rely on in the UI); (3) this file and
`.claude/rules/`; (4) `.claude/docs/`; (5) conventions in the existing code;
(6) general engineering practice. If two sources at the same level conflict,
stop and ask.

**Before coding:** read `README.md`, look for an equivalent implementation
in the repository (and in gobox for backend concerns), and identify which
side and which layer the change belongs to.

**Definition of done:**
1. Backend changed: `go build ./...`, `go vet ./...`, `make back-lint` and
   `make back-test` pass. Frontend changed: `make front-lint`,
   `make front-typecheck` and `make front-build` pass. If a step cannot run,
   say so explicitly; never claim it passed.
2. New or changed behavior has tests (`.claude/rules/go/testing.md`,
   `.claude/rules/react/testing.md`).
3. Public contracts are preserved, or the break was explicitly approved and
   both sides were updated.
4. Documentation is updated.
5. The final report states what changed, why, and how it was validated.

**Ask for explicit approval before:**
- Incompatible API changes (response format, removed/renamed fields, HTTP verbs).
- Changing the authentication/authorization mechanism.
- Migrations that drop/rename columns or tables, or `ALTER` tables with real data.
- Deleting relevant files or modules.
- Changing framework, database or structural technology (GORM, Gin, React, Vite, ...).
- New runtime dependencies or high-impact dev dependencies (ORM, DI
  framework, message broker, router, state or data-fetching library, UI kit,
  CSS framework, test runner).
- A visual redesign, a new visual identity, or changing whether pages are
  indexed by search engines.
- Changes to gobox that affect other consumers without coordinating a version.
- Changes to the production build/deploy pipeline (Dockerfiles, nginx, CI).
- Removing tests or reducing coverage.
- Broad changes outside the requested scope.

**Never:**
- Invent requirements, product copy or architectural decisions.
- Copy or reimplement something gobox already provides.
- Skip hooks (`--no-verify`) or disable lint, type checks or tests to make a
  task pass.
- Delete the persistent caches `/go/bin`, `/go/pkg` (Go tools/modules),
  `frontend/node_modules`, the pnpm store or `~/.claude` (Claude Code
  credentials, settings and plugins). Use the package manager to change
  dependencies.
