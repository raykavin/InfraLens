# gobox reference

[`github.com/raykavin/gobox`](https://github.com/raykavin/gobox) is the shared
platform library for services built from this template. Check it before
writing any cross-cutting backend code. Catalog verified against gobox v0.10.0;
confirm the current API with `go doc github.com/raykavin/gobox/<package>`.
Run `go doc` inside `backend/`; paths in the last column are relative to it.

| Concern | Package | Notes | Used by the template in |
| --- | --- | --- | --- |
| Config | `config` | Generic Viper loader (`NewViper`, `DefaultLoaderOptions[T]`, `LoadWithValidation`); hot reload via fsnotify | `internal/config/loader.go` |
| Logging | `logger` (`logger/zerolog`) | zerolog underneath; console or JSON | `internal/infra/log` (adapter to `port.Logger`) |
| HTTP server | `httpserver` | Gin server with TLS/HTTP2 (`DefaultGinConfig`) | `internal/infra/httpserver/gin.go` |
| HTTP responses | `httpserver/respond` | Envelope `Response{Success, Message, Data, Errors}`; helpers `OK`, `Created`, `Accepted`, `NoContent`, `BadRequest`, `Unauthorized`, `Forbidden`, `NotFound`, `Conflict`, `UnprocessableEntity`, `TooManyRequests`, `InternalServerError`, `ServiceUnavailable`, `Error` | handlers |
| HTTP middlewares | `httpserver/middlewares` | `CORS`/`CORSWithOptions`, `CSRF`/`CSRFWithOptions`, `Authorization`, `RequireRole`/`RequireAnyRole`, `ClaimsFromContext`, `RateLimitByIP`, `NewAuth` (login, callback, refresh, logout, me handlers for the OIDC flow) | `route.go` |
| OIDC | `oidcauth` | Token verification + introspection with cache (`New`, `NewMemoryCache`), Authorization Code + PKCE (`NewFlow`), `SessionManager`, `HasRole`, `HasScope`/`HasAllScopes`, `IsAuthorizedParty` | `internal/infra/oidc` |
| Pagination | `pagination` | `NewQuery`, `Page`, `Result[T]`/`NewResult`, `NewFilterBuilder` (`Where`, `WhereIf`, groups), `NewSortBuilder`/`ParseSort`, `Scope`/`FilterScope` for `*gorm.DB`, `EscapeLike` | outbound repositories |
| Database (GORM) | `database/gorm` | Connection factory with retry and pool. Does not define `BaseModel`, soft delete or transactions; those belong to the project | `internal/infra/database` |
| Migrations | `database/migrate` | Wrapper over golang-migrate: `New(MigrateConfig)`, `Migrate(ctx)` (up only), `Populate(ctx)` (seeds) | `cmd/migrator` (when adopted) |
| Plain SQL | `database/sql` | Generic `Connector[T]` over `database/sql`, no extra pooling or transactions | — |
| Health checks | `healthcheck` | `New`, `AddDB`, `CheckDB`, `Report` (probes registered connections) | health server |
| Telemetry | `telemetry` | OpenTelemetry bootstrap (OTLP traces + Prometheus metrics) | — |
| Retry | `retry` | `Do(ctx, attempts, backoff, shouldRetry, fn)` | — |
| HTTP client | `httpclient` | Thin `net/http` wrapper with decompression helpers | outbound integrations |
| OAuth2 client credentials | `oauth2` | `TokenManager` with in-memory token cache | outbound integrations |
| Encryption | `secure` | Authenticated encryption (AES-GCM) for opaque payloads | — |
| Spreadsheets | `spreadsheet` | Lightweight CSV/XLSX writer | — |
| Push notifications | `fcm` | Firebase Cloud Messaging client | — |
| Workflows | `temporal` | Thin wrapper over the Temporal Go SDK | — |
| CLI output | `cli` | Banner and terminal output helpers | `internal/infra/cli` |

## Contribution rule

If a task touches a concern that is reimplemented locally instead of using
gobox (response envelope, OIDC verifier, logging wrapper, pagination),
propose migrating to the shared library. Don't execute a broad migration
outside the requested scope without approval, and coordinate versions before
changing gobox itself, since other services consume it.
