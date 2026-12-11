---
description: Write a hand-written functional mock (struct with func fields) for a Go port interface in backend/, with a compile-time interface check.
argument-hint: "<Interface name> [package path]"
disable-model-invocation: true
---

# Add a functional mock

Interface: $ARGUMENTS

Paths are relative to `backend/`.

1. Find the interface (usually in `internal/port/`). If the name is
   ambiguous, list the candidates and ask.
2. Placement:
   - used by tests of a single package: a `_test.go` file in that package
     (e.g. `mocks_test.go`);
   - shared by several packages: a `mocks` package next to the interface
     (e.g. `internal/port/mocks/<interface>.go`, package `mocks`).
   Reuse an existing mock of the same interface instead of creating a
   second one. If the project already uses generated mocks for this
   interface (`make back-mocks`), regenerate instead of hand-writing.
3. Shape, one `func` field per method:

   ```go
   // UserRepositoryMock is a functional mock of port.UserRepository.
   type UserRepositoryMock struct {
       FindByIDFunc func(ctx context.Context, id uint) (*entity.User, error)
   }

   func (m *UserRepositoryMock) FindByID(ctx context.Context, id uint) (*entity.User, error) {
       if m.FindByIDFunc == nil {
           panic("UserRepositoryMock.FindByID called but FindByIDFunc is not set")
       }
       return m.FindByIDFunc(ctx, id)
   }

   var _ port.UserRepository = (*UserRepositoryMock)(nil)
   ```

   Copy method signatures exactly (parameter names included). Interfaces
   embedding other interfaces get every embedded method.
4. In `backend/`, run `go build ./...` and `go vet ./...` and report the
   file created.
