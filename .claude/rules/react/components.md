---
paths:
  - "frontend/src/**/*.tsx"
  - "frontend/src/**/use*.ts"
  - "frontend/src/main.tsx"
---

# React components, hooks and state

Paths are relative to `frontend/`. Folder layout: `AGENTS.md`, "Frontend
structure". Patterns and snippets: `.claude/docs/react-patterns.md`.

## Components

- Function components with typed props (`type Props = {...}`); no class
  components except an error boundary.
- A component does one job. Split when a file mixes data fetching, business
  rules and markup, or grows past what fits on a screen; extract by
  responsibility, not by line count.
- Presentational components (`src/components/`) receive data and callbacks
  through props; feature components (`src/features/<feature>/`) connect
  hooks to them.
- Look for an existing component before creating one. Extend it with a prop
  only when the new case is the same concept; otherwise compose.
- Keys are stable IDs from the data, never array indexes for lists that
  can change.
- Render untrusted content as text; no `dangerouslySetInnerHTML`
  (`.claude/rules/shared/security.md`).

## Hooks and effects

- Follow the Rules of Hooks (ESLint `react-hooks` enforces them); fix
  `exhaustive-deps` warnings instead of silencing them.
- Effects synchronize with something outside React (network, subscriptions,
  timers, DOM APIs). Don't use an effect to derive state from props or
  other state; compute it during render (`useMemo` only when measurably
  expensive).
- Every effect that starts async work or a subscription cleans up
  (`AbortController`, unsubscribe, `clearTimeout`), so `StrictMode`'s double
  mount and fast navigation don't leak or race.
- Custom hooks (`useThing`) encapsulate reusable stateful logic, return a
  typed object and live next to their feature unless shared.

## State

- Keep state in the lowest component that needs it; lift it only as far as
  the nearest common parent. Don't duplicate server data in local state.
- Server data (lists, records, the signed-in user) comes from hooks over the
  API layer, which own loading, error and refetch. Adopting a data-fetching
  library (e.g. TanStack Query) is a dependency decision that needs approval.
- Global state through React context only for truly app-wide values
  (session, theme, feature flags). A state library needs approval.
- URL state (filters, pagination, selected tab) belongs in the URL once a
  router is adopted.

## Forms

- Controlled inputs or native `FormData`, labelled (`<label htmlFor>` or
  wrapping label), with the right `type`, `name`, `autoComplete` and
  `inputMode`.
- Validate on the client for fast feedback (native constraints such as
  `required`, `minLength`, `pattern`, or explicit checks) and always handle
  the server's validation errors: map `errors[].details.field` to the field
  and show the rest in a form-level message.
- On submit: disable the submit button and show progress while pending,
  prevent double submission, keep the user's input on failure, and move
  focus to the first invalid field or the error summary.
- A form library (React Hook Form, Formik) or schema library (Zod, Valibot)
  is a dependency decision that needs approval.

## Loading, error and empty states

- Every view that depends on async data renders all of them: loading
  (skeleton or spinner with an accessible label, without layout jumps),
  error (what happened and a retry when it makes sense), empty (what the
  user can do next) and success.
- Distinguish "no results for these filters" from "nothing created yet".
- An unexpected render error is caught by an error boundary around the app
  shell or route, not by a blank screen.

## Performance

- Measure before optimizing (React DevTools Profiler, `vite build` output).
  Don't add `memo`/`useMemo`/`useCallback` by default.
- Split code at route or heavy-feature boundaries with `lazy` + `Suspense`
  once a router exists; import only what you use from large libraries.
- Long lists (hundreds of rows) are paginated by the API
  (`POST /<resource>/search`) before considering virtualization.
- Images have explicit `width`/`height` (or aspect ratio) and `loading="lazy"`
  below the fold.
