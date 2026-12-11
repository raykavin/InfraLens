---
description: Connect the frontend to a backend endpoint - typed request/response types from the DTOs/Swagger, an API function on the shared client, and a hook with loading, error and abort handling.
argument-hint: "<METHOD /api/v1/path> [screen or component that uses it]"
disable-model-invocation: true
---

# Connect an endpoint

Endpoint: $ARGUMENTS

Reference: `.claude/docs/fullstack-integration.md`. Rules:
`.claude/rules/react/api-integration.md`.

1. **Find the contract** in the backend: route in
   `backend/internal/adapter/inbound/http/route.go`, handler, DTOs in
   `backend/internal/dto/`, Swagger annotations (and
   `backend/internal/adapter/inbound/http/docs/` if generated), the error
   mapping (which statuses it returns) and the permission it requires. If
   the endpoint doesn't exist, stop and suggest `/implement-feature`; if the
   annotations and the code disagree, report it and follow the code.
2. **Shared client.** If `frontend/src/api/client.ts` doesn't exist yet,
   create it and `types.ts` from the reference (envelope, `ApiError`,
   credentials, CSRF header), and declare `VITE_API_BASE_URL` in
   `src/vite-env.d.ts`. Otherwise reuse what is there.
3. **Types** mirroring the DTOs with the same `snake_case` names, in
   `src/features/<feature>/api.ts` (or `src/api/` if shared). Paginated
   searches use `PageResult<T>`.
4. **API function**: one typed function per operation, accepting an
   `AbortSignal`, on the shared client. No `fetch` elsewhere.
5. **Hook** for reads (`use<Thing>`) owning loading/error/success and
   aborting on unmount or parameter change; mutations return the promise to
   the caller (form or button) that handles pending and errors.
6. **Wire it** into the screen named above if any, rendering every state and
   mapping errors by status (400/422 fields, 401 session, 403, 404, 409,
   5xx).
7. **Check:** `make front-lint`, `make front-typecheck`, and the call
   against the running API (`make back-run` + `make front-dev`) when it is
   wired; otherwise say it was not exercised.
8. **Report** the types, functions and hooks added, any contract mismatch
   found, and the checks run.
