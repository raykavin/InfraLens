# Backend ↔ frontend integration

Reference for `.claude/rules/react/api-integration.md`,
`.claude/rules/go/api.md` and `.claude/rules/shared/security.md`. Read the
section you need. The snippets are the template's conventions for a project
that has no API client yet; if `frontend/src/api/` already exists, follow it.

## Topology

**Development (dev container)**

| Piece | Where | Notes |
| --- | --- | --- |
| API | `http://localhost:3000` (`make back-run`) | Health server on `application.health_server_listen_port` (3001 in the example config) |
| SPA | `http://localhost:8080` (`make front-dev`) | Vite, `strictPort` |
| Proxy | `vite.config.ts`: `/api` → `http://localhost:3000` | Same-origin calls when `VITE_API_BASE_URL` is empty |
| API origin | `VITE_API_BASE_URL` in `.devcontainer/.env.local` | Default `http://localhost:3000`: direct calls, allowed by `cors.allowed_origins: ["http://localhost:8080"]` |

Both values work: empty goes through the proxy (no CORS involved), the
default calls the API directly (CORS with credentials). Cookies are scoped
by host, not port, so `localhost:3000` and `localhost:8080` share them and
are the same site.

**Production** (a deploy decision, not made by the template)

- *Same origin* (recommended): a reverse proxy or ingress serves the SPA and
  routes `/api` to the API. Build with `VITE_API_BASE_URL` empty; no CORS
  needed. `frontend/Dockerfile`'s nginx serves static files only; adding an
  `/api` proxy there changes the production build and needs approval.
- *Separate origins on the same site* (`app.example.com` +
  `api.example.com`): build with
  `--build-arg VITE_API_BASE_URL=https://api.example.com`, list
  `https://app.example.com` in `cors.allowed_origins`, and set
  `oidc.cookie_domain: example.com` so the SPA can read the `csrf_token`
  cookie. `cookie_same_site: lax` works.
- *Different sites*: needs `cookie_same_site: none` + Secure cookies and
  breaks under third-party cookie blocking. Avoid it.

## Response envelope (gobox `respond`)

```ts
// frontend/src/api/types.ts
export type ApiErrorItem = { code: string; message: string; details?: unknown }

export type Envelope<T> = {
  success: boolean
  message?: string
  data?: T
  errors?: ApiErrorItem[]
}

// gobox pagination.Result[T]
export type PageResult<T> = {
  data: T[]
  total: number
  page: number
  per_page: number
  total_pages: number
  has_next: boolean
  has_prev: boolean
}
```

`204 No Content` has no body. Every other response carries the envelope;
`success: false` comes with a non-2xx status and `errors[]`.

## API client

```ts
// frontend/src/api/client.ts
import type { ApiErrorItem, Envelope } from './types.ts'

export class ApiError extends Error {
  readonly status: number // 0 = network failure
  readonly errors: ApiErrorItem[]

  constructor(status: number, message: string, errors: ApiErrorItem[] = []) {
    super(message)
    this.name = 'ApiError'
    this.status = status
    this.errors = errors
  }
}

const BASE_URL = import.meta.env.VITE_API_BASE_URL ?? ''
const MUTATING = new Set(['POST', 'PUT', 'PATCH', 'DELETE'])

function readCookie(name: string): string | undefined {
  const entry = document.cookie.split('; ').find((c) => c.startsWith(`${name}=`))
  return entry ? decodeURIComponent(entry.slice(name.length + 1)) : undefined
}

type RequestOptions = Omit<RequestInit, 'body'> & { json?: unknown }

export async function apiRequest<T>(path: string, options: RequestOptions = {}): Promise<T> {
  const { json, ...init } = options
  const method = (init.method ?? 'GET').toUpperCase()
  const headers = new Headers(init.headers)
  headers.set('Accept', 'application/json')
  if (json !== undefined) headers.set('Content-Type', 'application/json')
  if (MUTATING.has(method)) {
    const csrf = readCookie('csrf_token')
    if (csrf) headers.set('X-CSRF-Token', csrf)
  }

  let res: Response
  try {
    res = await fetch(`${BASE_URL}${path}`, {
      ...init,
      method,
      headers,
      credentials: 'include',
      body: json === undefined ? undefined : JSON.stringify(json),
    })
  } catch (err) {
    if (init.signal?.aborted) throw err // callers ignore aborts
    throw new ApiError(0, 'Network error')
  }

  // 204 has no body; callers of such endpoints use apiRequest<void>
  if (res.status === 204) return undefined as T
  const envelope = (await res.json().catch(() => null)) as Envelope<T> | null
  if (!res.ok || !envelope?.success) {
    throw new ApiError(res.status, envelope?.message ?? res.statusText, envelope?.errors ?? [])
  }
  return envelope.data as T
}
```

Declare the variable in `src/vite-env.d.ts`:

```ts
interface ImportMetaEnv {
  readonly VITE_API_BASE_URL?: string
}
```

Feature API functions stay thin and typed:

```ts
// frontend/src/features/customers/api.ts
import { apiRequest } from '../../api/client.ts'
import type { PageResult } from '../../api/types.ts'

export type Customer = { id: number; name: string; email: string; created_at: string }
export type CustomerSearch = { page: { page: number; per_page: number }; name?: string }

export const searchCustomers = (body: CustomerSearch, signal?: AbortSignal) =>
  apiRequest<PageResult<Customer>>('/api/v1/customers/search', { method: 'POST', json: body, signal })

export const getCustomer = (id: number, signal?: AbortSignal) =>
  apiRequest<Customer>(`/api/v1/customers/${id}`, { signal })
```

The request DTO of each search endpoint is defined by the backend; copy its
shape from Swagger.

## Errors in the UI

| Status | Meaning | UI |
| --- | --- | --- |
| 0 | Network failure | Generic message + retry |
| 400 / 422 | Invalid input | Field messages from `errors[].details.field`, the rest as a form message |
| 401 | No or expired session | Re-read the session; the session gate goes to `/login` |
| 403 | Missing permission | "Not allowed" state; don't retry |
| 404 | Missing resource | Not-found state |
| 409 | Conflict (duplicate, stale update) | Message from `errors[]`, keep the user's input |
| 5xx | Server error | Generic message + retry; never the raw text |

Field errors for forms (backend convention in `.claude/docs/api-patterns.md`,
"Bind errors"):

```ts
export function fieldErrors(error: ApiError): Record<string, string> {
  const result: Record<string, string> = {}
  for (const item of error.errors) {
    const field = (item.details as { field?: unknown } | undefined)?.field
    if (typeof field === 'string' && !(field in result)) result[field] = item.message
  }
  return result
}
```

## Authentication flow (BFF session)

infra-lens runs its own BFF session on gobox primitives (`usecase/auth`,
`handler/auth.go`, `adapter/inbound/http/session.go`); the routes live under
`/api/v1/auth/*`, matching `oidc.redirect_uri` in
`backend/configs/api.example.yml`.

| Step | Request | Result |
| --- | --- | --- |
| Sign in | Browser navigates to `GET /api/v1/auth/login?redirect_uri=<relative path>` | Single-use login request stored server-side, browser-binding cookie, redirect to the provider (Authorization Code + PKCE + nonce) |
| Callback | Provider → `GET /api/v1/auth/callback` | State, browser binding, code, ID token and nonce verified; HttpOnly session cookie; redirect to the app path (or `/login?erro=provedor\|sem-acesso\|login\|interno`) |
| Current user | `GET /api/v1/auth/session` | `{ user, roles, profiles, permissions, expires_at }`, or 401 |
| Sign out | `POST /api/v1/auth/logout` (CSRF) | `{ logout_url }`; navigate there to end the SSO session (`/login` when empty) |

- The backend revalidates sessions with the refresh grant every
  `oidc.revalidate_interval`; the SPA never refreshes tokens.
- `features/auth` loads the session (`useSession`), gates the app
  (`AuthGate`), renders by permission (`useCan`, `RequirePermission`) and
  shows the login page. A 401 from any request re-reads the session, which
  sends the user to `/login?next=<path>`; the SSE stream ends with
  `session_expired`.
- For development, `post_login_redirect_uri` and `post_logout_redirect_uri`
  in your `configs/api.yml` point at `http://localhost:8080/` and
  `http://localhost:8080/login`, with `cookie_secure: false` (plain HTTP).

## Keeping the contract in sync

- Swagger is generated from the handler annotations (`make back-swagger`,
  output in `backend/internal/adapter/inbound/http/docs/swagger.json`). Use
  it as the source for the frontend types; write them by hand next to the
  feature's API functions.
- Generating TypeScript from the spec (e.g. `openapi-typescript`) is a
  dev-dependency decision; swag emits Swagger 2.0, so most generators need a
  conversion step first.
- A change to a DTO, route, status code or error mapping updates, in the
  same change: the handler and its Swagger annotations, the frontend types,
  the API function and every caller's error handling.
