---
paths:
  - "frontend/**/*.ts"
  - "frontend/**/*.tsx"
  - "frontend/package.json"
  - "frontend/pnpm-lock.yaml"
  - "frontend/package-lock.json"
  - "frontend/tsconfig*.json"
  - "frontend/eslint.config.js"
  - "frontend/vite.config.ts"
---

# TypeScript and frontend tooling rules

Paths below are relative to `frontend/`; run Node commands there (or the
`make front-*` targets from the root).

## Types

- `strict` is on (`tsconfig.app.json`) and stays on, together with
  `noUnusedLocals`, `noUnusedParameters`, `verbatimModuleSyntax` and
  `erasableSyntaxOnly`. Don't loosen compiler or ESLint settings to make a
  check pass.
- No `any`. Use `unknown` at trust boundaries (JSON, `localStorage`,
  `postMessage`, third-party callbacks) and narrow it. An unavoidable `any`
  or `as` cast gets a comment saying why.
- Type imports use `import type` (required by `verbatimModuleSyntax`).
- `erasableSyntaxOnly` forbids `enum`, `namespace` and parameter
  properties: use string-literal unions with an `as const` object when you
  need runtime values.
- Model API payloads as types that mirror the backend DTOs (same
  `snake_case` names), next to the code that calls them; no `!` non-null
  assertions on data from the network.
- Prefer discriminated unions for states (`{ status: 'loading' } | { status:
  'error'; error: ApiError } | { status: 'success'; data: T }`) over
  several independent booleans.
- Read environment values only through `import.meta.env`, declared in
  `src/vite-env.d.ts` (`interface ImportMetaEnv`). Only `VITE_*` variables
  reach the client, and all of them are public.

## Style

- File names: components `PascalCase.tsx`, hooks `useThing.ts`, everything
  else `camelCase.ts` or `kebab-case.ts`, following what the folder already
  uses. One exported component per file (`react-refresh/only-export-components`).
- Named exports for shared code; the default export of `App.tsx` stays as is.
- Relative imports with explicit `.ts`/`.tsx` extensions are allowed
  (`allowImportingTsExtensions`); don't add path aliases without updating
  both `tsconfig.app.json` and `vite.config.ts`, and only with approval.
- Comments explain non-obvious decisions, not what the code says.

## Dependencies and package manager

- Use the package manager set in `PKG_MANAGER` (pnpm by default) and keep
  exactly one lockfile; commit it with the `package.json` change. Never edit
  a lockfile by hand.
- Before adding a dependency, check `package.json` and whether the platform,
  React or an existing dependency already covers it. A new runtime
  dependency, or a high-impact dev dependency (test runner, CSS framework,
  build plugin), needs approval; say what it adds to the bundle.
- Add with `pnpm add <pkg>` / `pnpm add -D <pkg>` (or the npm equivalent);
  don't upgrade unrelated packages in the same change.
- `node_modules` is a persistent volume: never delete it; reinstall with
  `pnpm install` if it is broken.

## Checks

- After editing: `make front-lint` (ESLint) and `make front-typecheck`
  (`tsc -b`); before reporting done also `make front-build`. ESLint errors
  are fixed in the code, not suppressed with `eslint-disable` (a justified
  line-level disable needs a comment).
- There is no Prettier configuration in the repository; keep the
  surrounding formatting (2 spaces, single quotes, no semicolons) and don't
  reformat untouched code.
