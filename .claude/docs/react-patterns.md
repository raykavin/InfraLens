# React patterns

Reference for `.claude/rules/react/components.md`. Read the section you need.
API client and error types: `.claude/docs/fullstack-integration.md`. These
are the template's defaults without extra libraries; when the project adopts
a router, data-fetching, form or state library, its idioms replace the
matching section.

## Feature folder

```
src/features/customers/
  api.ts                  typed API functions (fullstack-integration.md)
  useCustomers.ts         data hook: loading / error / success + reload
  CustomerList.tsx        feature component: connects the hook to the view
  CustomerForm.tsx        form with client + server validation
  CustomerList.test.tsx   once a test runner exists
```

Shared, feature-agnostic pieces (`Button`, `Spinner`, `EmptyState`,
`ErrorState`) live in `src/components/`.

## Data hook with explicit states

```ts
// src/api/types.ts (next to Envelope and PageResult)
import type { ApiError } from './client.ts'

export type AsyncState<T> =
  | { status: 'loading' }
  | { status: 'error'; error: ApiError }
  | { status: 'success'; data: T }
```

```ts
// src/features/customers/useCustomer.ts
import { useEffect, useState } from 'react'
import { ApiError } from '../../api/client.ts'
import type { AsyncState } from '../../api/types.ts'
import { getCustomer, type Customer } from './api.ts'

export function useCustomer(id: number) {
  const [state, setState] = useState<AsyncState<Customer>>({ status: 'loading' })
  const [attempt, setAttempt] = useState(0)

  useEffect(() => {
    const controller = new AbortController()
    setState({ status: 'loading' })
    getCustomer(id, controller.signal)
      .then((data) => setState({ status: 'success', data }))
      .catch((error: unknown) => {
        if (controller.signal.aborted) return
        setState({
          status: 'error',
          error: error instanceof ApiError ? error : new ApiError(0, 'Unexpected error'),
        })
      })
    return () => controller.abort()
  }, [id, attempt])

  return { state, reload: () => setAttempt((n) => n + 1) }
}
```

The abort on cleanup makes `StrictMode`'s double effect run harmless and
drops stale responses when `id` changes. Extract a generic helper only when
several hooks repeat this shape, and keep `react-hooks/exhaustive-deps`
satisfied without disabling it.

## Rendering every state

```tsx
export function CustomerDetails({ id }: { id: number }) {
  const { state, reload } = useCustomer(id)

  switch (state.status) {
    case 'loading':
      return <Spinner label="Loading customer" />
    case 'error':
      return state.error.status === 404
        ? <EmptyState title="Customer not found" />
        : <ErrorState message="Could not load the customer." onRetry={reload} />
    case 'success':
      return <CustomerCard customer={state.data} />
  }
}
```

Lists add an empty state that says what to do next ("No customers yet.
Create the first one.") and a different one for filters with no results.

## Form with server validation

```tsx
export function CustomerForm({ onSaved }: { onSaved: (c: Customer) => void }) {
  const [pending, setPending] = useState(false)
  const [errors, setErrors] = useState<Record<string, string>>({})
  const [formError, setFormError] = useState<string | null>(null)

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (pending) return
    const data = new FormData(event.currentTarget)
    setPending(true)
    setErrors({})
    setFormError(null)
    try {
      onSaved(await createCustomer({ name: String(data.get('name')), email: String(data.get('email')) }))
    } catch (err) {
      if (err instanceof ApiError && (err.status === 400 || err.status === 422)) {
        setErrors(fieldErrors(err))
      } else {
        setFormError('Could not save the customer. Try again.')
      }
    } finally {
      setPending(false)
    }
  }

  return (
    <form onSubmit={handleSubmit}>
      {formError && <p role="alert">{formError}</p>}
      <label htmlFor="customer-email">Email</label>
      <input
        id="customer-email"
        name="email"
        type="email"
        autoComplete="email"
        required
        aria-invalid={errors.email ? true : undefined}
        aria-describedby={errors.email ? 'customer-email-error' : undefined}
      />
      {errors.email && <p id="customer-email-error">{errors.email}</p>}
      {/* name field follows the same pattern */}
      <button type="submit" disabled={pending}>{pending ? 'Saving…' : 'Save'}</button>
    </form>
  )
}
```

Keep the inputs uncontrolled with `FormData` for simple forms; switch to
controlled inputs when fields depend on each other. After a failed submit,
move focus to the first invalid field.

## Session context

The session is server data: `features/auth/hooks.ts` reads
`GET /api/v1/auth/session` with TanStack Query (`useSession`), `AuthGate`
renders the app only with a session, and components call `useCan()` with a
`"resource:action"` permission only to decide what to render.

## Choosing state

| Data | Where |
| --- | --- |
| Input text, open/closed, hover | `useState` in the component |
| Values two siblings need | Nearest common parent |
| Server data | Data hook over `src/api/` (or the adopted data library) |
| Filters, page, selected tab | URL once a router exists; component state before |
| Session, theme | Context provider in `src/app/` |

## Performance checklist

- Look at the `vite build` output for chunk sizes before and after adding a
  dependency.
- Split routes and heavy widgets (charts, editors) with `lazy()` and a
  `Suspense` fallback.
- Profile before memoizing; memoize the expensive child, not every callback.
- Debounce search input (about 300 ms) and abort the previous request.
