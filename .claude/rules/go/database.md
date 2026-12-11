---
paths:
  - "backend/internal/domain/**"
  - "backend/internal/adapter/outbound/**"
  - "backend/internal/infra/database/**"
  - "backend/internal/app/databases.go"
  - "backend/internal/app/repositories.go"
  - "backend/**/migrations/**"
  - "backend/cmd/migrator/**"
---

# Persistence rules

Paths below are relative to `backend/`; run Go commands there.

Patterns, snippets and trade-offs: `.claude/docs/database-patterns.md`.

## Connections and drivers

- GORM is the standard for relational domains: SQLite in the example
  config (`configs/api.example.yml`), Postgres in production. The dev
  container also starts a Postgres 18 service (`postgres:5432`, development
  credentials in `.devcontainer/docker-compose.yml`) for projects that
  develop against Postgres.
- Open connections only through `internal/infra/database.Open` (gobox
  factory with retry and pool); never `gorm.Open` directly.
- GORM queries live only in `internal/adapter/outbound/<tech>/`, behind
  `port` interfaces.
- Plain pgx without an ORM only for simple, performance-critical entities,
  after weighing the trade-off explicitly.

## Entities

- Persisted entities embed a `BaseModel` (`ID`, `CreatedAt`, `UpdatedAt`,
  `DeletedAt gorm.DeletedAt`). `uint` autoincrement IDs by default; `uuid.UUID`
  when IDs are generated or exposed externally. The ID type is a project
  decision; follow the one already in use.
- Unique columns on soft-deleted tables use a partial unique index
  (`where:deleted_at IS NULL`).
- Index names: `idx_<table>_<columns>`; unique: `uq_<table>_<columns>`.
- An intentionally missing FK is documented in the struct and migration;
  don't "fix" it without understanding why.

## Schema changes

- Follow the mechanism the project already uses: `infra/database.Migrate`
  (`AutoMigrate`) or versioned SQL migrations (`gobox/database/migrate` +
  `cmd/migrator`). Never mix them silently.
- Never edit a migration that has already been applied; create a new one.
- `DROP`/`RENAME`/`ALTER TYPE` on tables that may hold real data requires
  explicit human approval.

## Queries and transactions

- Multi-step writes run in one transaction through a `port.TransactionRunner`
  propagated via `context.Context`; no multi-step use case without it.
- Load associations with `Preload`; use `Joins` only for search filters.
- Pagination through `gobox/pagination` (`Scope`); never hand-written
  `LIMIT`/`OFFSET` in GORM code.
- Don't use `FirstOrCreate` without evaluating the race; prefer the
  idempotency patterns in the reference.
