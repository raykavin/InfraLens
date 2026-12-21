---
paths:
  - "backend/**/*.go"
  - "backend/go.mod"
  - "backend/go.sum"
---

# Go code rules

Paths below are relative to `backend/`; run Go commands there.

Applies to all Go code. Architecture and layer rules: `AGENTS.md`.

## Modules and dependencies

- Go 1.27, native modules, no vendoring. The module path comes from `go.mod`
  (`my-app` in the raw template); import internal packages with it.
- A local `replace` for an unpublished library of your own is acceptable;
  publish it with a semver tag once it stabilizes.
- Before adding a dependency or writing infrastructure code, check gobox:
  catalog and usage in `.claude/docs/gobox.md`. If a concern is being
  reimplemented locally, propose migrating to gobox; don't run a broad
  unrequested migration.

## Style

- `snake_case.go` file names; short, lowercase package names without
  underscores; one concept per package.
- One file per operation in `usecase/` (`create.go`, `update.go`,
  `get_by_id.go`, `find_or_create.go`, `search.go`).
- `context.Context` is the first parameter of every I/O or network call.
- Generics only for reusable infrastructure types (`pagination.Result[T]`,
  `config.Loader[T]`); not in domain/business code without real reuse.
- Comments explain non-obvious decisions (why a column has no FK, why a race
  is handled a certain way). Exported identifiers get doc comments. Don't
  narrate the obvious.

## Errors

- Sentinels declared with `errors.New` and wrapped with
  `fmt.Errorf("context: %w", err)` (or `%w: %w` / `errors.Join`).
- `internal/domain/errs` holds the few cross-cutting domain sentinels
  (e.g. `ErrNotFound`) that handlers map to HTTP status. Operation-specific
  sentinels live in the package that returns them; don't turn `errs` into a
  catch-all.
- Never discard errors silently; `_ =` needs a reason in a comment.

## Logging

- Depend on `port.Logger`; its only implementation is `internal/infra/log`
  (adapter over `gobox/logger`). Extend that adapter instead of creating
  another zerolog wrapper.
- Structured fields (`WithField`/`WithFields`/`WithError`) over formatted
  strings. Redact personal data and secrets before logging, at any level.

## Configuration

- New setting = field with `mapstructure` tag and doc comment in
  `internal/config/config.go` + check in a `ValidateX` function in
  `internal/config/loader.go` + documented entry in `configs/*.example.yml`.
- Each entry point composes only the validators it needs with
  `config.Compose(...)`, kept in `internal/config` so the tests check the
  same list (`config.ValidateAPI` for `cmd/api`). Prerequisites come first:
  the server before the settings whose rules depend on it (e.g. `auth`
  cookies and TLS).
- Separate environments by config file (`api.yml`, `api.prod.yml`), not by an
  `APP_ENV` variable read at runtime.

## Infrastructure wrappers

Use the existing wrappers instead of calling gobox or drivers directly from
`cmd/` or `internal/app/`: `infra/httpserver` (`NewGin`, `Run` with graceful
shutdown), `infra/database` (`Open`, `Migrate`), `infra/crypto` (master key,
argon2id passwords), `infra/log` (`NewLogger`), `infra/cli`
(`DisplayBanner`).
