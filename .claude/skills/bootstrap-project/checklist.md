# Project bootstrap checklist

Items marked **[decision]** require confirmation from the person responsible.
Backend paths are relative to `backend/`, frontend paths to `frontend/`.

## 1. Architectural decisions

- [ ] Confirm the product's domain and purpose; record it in `README.md`.
- [ ] **[decision]** Go module path (e.g. `github.com/<org>/<service>`).
- [ ] **[decision]** Entity ID type: `uint` autoincrement (default) or
      `uuid.UUID` (IDs exposed or generated externally).
- [ ] **[decision]** Schema strategy: `AutoMigrate` at boot (simple, no
      history/rollback) or versioned SQL migrations + `cmd/migrator`.
- [ ] **[decision]** Asynchronous processing? If yes, plan `cmd/worker`.
- [ ] **[decision]** Development database: SQLite (example config) or the
      dev container's Postgres service; production database (Postgres by
      default).
- [ ] **[decision]** What the frontend is: an internal app (authenticated
      dashboard), public pages, or both (separate route groups).
- [ ] **[decision]** Frontend libraries, each only if needed: router, data
      fetching (or the plain hooks in `.claude/docs/react-patterns.md`),
      forms/validation, UI kit or CSS approach, test runner (Vitest + Testing
      Library recommended).
- [ ] **[decision]** Production topology: same origin behind a reverse
      proxy (recommended) or separate API/SPA origins
      (`.claude/docs/fullstack-integration.md`, "Topology").
- [ ] Manual DI in `internal/app/`; no DI framework unless decided otherwise.

## 2. Backend module and structure

- [ ] `go mod edit -module <path>` and rewrite `my-app/...` imports; `go mod tidy`.
- [ ] Wire `cmd/api/main.go`: flags (`-config`) → `config.Load` with the
      validators the API needs → logger (`infra/log`) → banner
      (`infra/cli`) → database (`infra/database`) → `internal/app` →
      business server + health server (`infra/httpserver.Run`) with graceful
      shutdown on SIGINT/SIGTERM. `make back-run` passes no flags: give
      `-config` a default (`configs/api.yml`) or update the target.
- [ ] Remove or justify placeholders: `internal/port/reader/`,
      `internal/domain/writer/`, `internal/adapter/outbound/sqlite/`
      (rename to the real technology), empty `internal/app/*.go` files.
- [ ] Replace template text: banner in `internal/infra/cli/cli.go`
      ("Header 1", "Your Company"), README intro.
- [ ] Mocks: hand-written (default) or generated with `make back-mocks`;
      pick one and remove the unused path if the team agrees.

## 3. Frontend structure

- [ ] `package.json` `name`, `index.html` `<title>`, `public/manifest.json`
      (`name`, `short_name`, `description`, colors) and the favicon reflect
      the product.
- [ ] Replace the starter `src/App.tsx`/`App.css` with the app shell
      (`src/app/`: layout, error boundary, providers, routing if adopted).
- [ ] API client in `src/api/` (envelope, `ApiError`, CSRF header,
      credentials) and `VITE_API_BASE_URL` declared in `src/vite-env.d.ts`.
- [ ] Session: `SessionProvider` over `/api/v1/auth/me` for internal apps.
- [ ] Commit the lockfile produced by the first install (`pnpm-lock.yaml`
      for pnpm); `frontend/Dockerfile` needs it (`--frozen-lockfile`).
- [ ] If a test runner was approved: install it, add a `test` script, and
      write the first component test as the model for the next ones.

## 4. Configuration and secrets

- [ ] `configs/api.example.yml` (+ `worker.example.yml` if needed) with
      placeholders only; real files stay gitignored (`git check-ignore -v
      backend/configs/api.yml`).
- [ ] Every setting validated at startup (`ValidateX` + `Compose`) and
      documented in the example file.
- [ ] Runtime secrets (OIDC client secret, DSN, partner tokens) only in the
      ignored config file or deploy-time environment variables; nothing
      secret in `VITE_*` variables.
- [ ] Development values for the SPA: `post_login_redirect_uri` and
      `post_logout_redirect_uri` → `http://localhost:8080/`,
      `cors.allowed_origins` includes `http://localhost:8080`,
      `cookie_secure: false` locally.

## 5. Database

- [ ] Connection through `infra/database.Open` (gobox factory).
- [ ] `BaseModel` embedded in every persisted entity (ID per section 1).
- [ ] Versioned migrations chosen? `gobox/database/migrate`, `cmd/migrator`,
      real `.up.sql`/`.down.sql` from the first migration.
- [ ] `port.TransactionRunner` before the first multi-table write.
- [ ] Pagination through `gobox/pagination`.

## 6. Authentication and authorization

- [ ] `gobox/oidcauth` + `gobox/httpserver/middlewares` (auth, CORS, CSRF);
      login flow with `middlewares.NewAuth` mounted under `/api/v1/auth`.
- [ ] Permission naming (`"resource:action"`) defined in a single file;
      frontend role checks only for rendering.
- [ ] Decide on rate limiting for public login/webhook routes.

## 7. Logging and errors

- [ ] Sensitive fields identified up front; redaction before debug logging.
- [ ] Error → HTTP status mapping in every handler from the first endpoint;
      field errors with `details.field`; frontend maps each status.

## 8. Health checks and container images

- [ ] Health server on its own port with `/healthz` (liveness) and, ideally,
      `/readyz` (readiness) using `gobox/healthcheck`;
      `scripts/sh/healthcheck.sh` port matches
      `application.health_server_listen_port` (both 3001 in the template).
- [ ] Build contexts hold no secrets: add `backend/.dockerignore` (at least
      `configs/*.yml` except examples) and `frontend/.dockerignore`
      (`node_modules`, `dist`, `.env*.local`). The root `.dockerignore` does
      not apply to these contexts. Requires approval: it changes the build.
- [ ] `frontend/Dockerfile` uses pnpm; if the project chose npm, adapt it
      (approval). Decide how the production `VITE_API_BASE_URL` is passed
      (`make front-build-image` does not pass it yet).
- [ ] nginx: SPA fallback (`try_files $uri /index.html`) once a router is
      adopted, and whether it runs as the non-root user it creates.
- [ ] `make back-build` and `make front-build-image` succeed on the host.

## 9. Quality

- [ ] `backend/.golangci.yml` with govet, errcheck, staticcheck,
      ineffassign, unused + gofmt/goimports (golangci-lint v2 schema,
      `version: "2"`).
- [ ] First endpoint has authorization/success/invalid-input/not-found tests;
      first screen has state and interaction tests when a runner exists.
- [ ] Formatting: add a Prettier config matching the code style if the team
      keeps the Prettier VS Code extension (it formats on save with its own
      defaults today), or remove it from `devcontainer.json`.
- [ ] CI pipeline running both sides: Go build + vet + lint + test, frontend
      lint + typecheck + build (+ test).

## 10. Documentation

- [ ] `README.md` sections: Architecture, Configuration, Local execution,
      Makefile, Tests, API documentation.
- [ ] Swagger from the first endpoint (`make back-swagger`).
- [ ] `AGENTS.md` "Template status" section removed or updated, and agent
      instructions kept in sync with the real structure.

## 11. Deploy

- [ ] Registry naming decided (see `.claude/skills/deploy/deploy-config.md`).
- [ ] Kubernetes/Helm/automated rollback only on explicit request.

Done when `/validate all` passes and the definition of done in `AGENTS.md`
holds.
