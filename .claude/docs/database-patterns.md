# Persistence patterns

Reference for `.claude/rules/go/database.md`. Read the section you need.
Paths are relative to `backend/`.

## Choosing the driver

- GORM over Postgres (production) / SQLite (development) for general
  relational domains. Connect through `internal/infra/database.Open`, which
  wraps the gobox factory (retry + configurable pool).
- Plain pgx (`jackc/pgx/v5`) only for simple entities (few columns, no deep
  relations) under real performance or SQL-control pressure. Entities with
  many nested JSONB fields become much more verbose without GORM; weigh the
  trade-off instead of choosing by style.

## Base model and IDs

```go
type BaseModel struct {
    ID        uint `gorm:"primaryKey"` // or uuid.UUID `gorm:"type:uuid;default:gen_random_uuid()"`
    CreatedAt time.Time
    UpdatedAt time.Time
    DeletedAt gorm.DeletedAt `gorm:"index"`
}
```

- `uint` autoincrement is the default; use `uuid.UUID` when IDs are exposed
  or generated without coordination (multi-service sync, client-side IDs).
- Append-only/history entities may omit `DeletedAt`; say why in a comment.
- Soft-delete-aware uniqueness:
  `gorm:"uniqueIndex:uq_accounts_document,where:deleted_at IS NULL"`.
  Without the partial index a soft-deleted row blocks re-creating the value.

## AutoMigrate vs versioned migrations

| | `infra/database.Migrate` (`AutoMigrate`) | Versioned SQL (`gobox/database/migrate`) |
| --- | --- | --- |
| Fit | Prototypes, early stage, low-risk data | Critical or financial data |
| History / rollback | None | `NNNNNN_name.up.sql` / `.down.sql` |
| Review before prod | No | Yes |
| Large tables | Index creation can lock (no `CONCURRENTLY`) | `CREATE INDEX CONCURRENTLY` |
| Runs | At process boot | Dedicated `cmd/migrator` binary, not at API/worker boot |

SQL migrations: wrap `CREATE INDEX`/`ADD CONSTRAINT` in idempotent blocks
(`DO $$ ... IF NOT EXISTS ... END $$;`); first migration files must contain
real SQL, not placeholders.

## Transactions (Unit of Work)

```go
// port
type TransactionRunner interface {
    RunInTransaction(ctx context.Context, fn func(ctx context.Context) error) error
}
```

The GORM implementation calls `db.Transaction`, stores the `*gorm.DB` of the
transaction in the context, and each repository resolves its handle with a
helper such as `dbFor(ctx, r.db)` (ambient transaction if present, base
connection otherwise). Implement it before the first use case that writes to
more than one table. Test it with in-memory SQLite.

## Reads and N+1

- `Preload("Relation")` (or `Preload("A.B")`) to hydrate associations.
- `Joins(...)` only inside search/filter methods.

## Write idempotency

| Need | Pattern |
| --- | --- |
| Find or create, caller needs the record | Content hash + unique index + explicit find-then-create in the use case, handling the conflict |
| Insert, ignore duplicates | `clause.OnConflict{Columns: [...], DoNothing: true}` |
| Upsert (create or overwrite) | `clause.OnConflict{Columns: [...], UpdateAll: true}` |

Avoid `FirstOrCreate` unless the race condition was evaluated.

## Foreign keys

Declare with `gorm:"foreignKey:X;references:ID"`. A deliberate weak reference
(no FK) is documented in the migration and on the struct field.
