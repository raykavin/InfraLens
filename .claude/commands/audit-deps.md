---
description: Audit dependencies of the backend (Go modules, gobox) and/or the frontend (npm packages) - known vulnerabilities, available updates and unused entries. Report only; nothing is upgraded without approval.
argument-hint: "[backend|frontend] [module or package to focus on]"
disable-model-invocation: true
allowed-tools:
  - Bash(go list *)
  - Bash(go mod why *)
  - Bash(go version)
  - Bash(pnpm outdated *)
  - Bash(pnpm audit *)
  - Bash(pnpm why *)
  - Bash(pnpm list *)
  - Bash(npm outdated *)
  - Bash(npm audit *)
  - Bash(npm ls *)
---

# Audit dependencies

Focus: $ARGUMENTS (both sides when no side is given)

## Backend (from `backend/`)

1. **Vulnerabilities.** Run `go version` (standard-library vulnerabilities
   depend on it), then the gopls MCP tool `go_vulncheck` on the module. If
   the gopls MCP server is not enabled, say so; don't install
   `govulncheck` without asking.
2. **Updates.** `go list -m -u -f '{{if and (not .Main) .Update}}{{.Path}} {{.Version}} -> {{.Update.Version}}{{end}}' all`.
   Separate direct dependencies (listed in `go.mod` without
   `// indirect`) from indirect ones, and flag major-version jumps.
3. **gobox.** Report the `github.com/raykavin/gobox` version in use and the
   latest available. Check whether something implemented locally is now
   provided by gobox (`.claude/docs/gobox.md`).
4. **Hygiene.** Modules that look unused (`go mod why -m <module>`), and
   `replace` directives (acceptable only for an unpublished library of our
   own, per `.claude/rules/go/go.md`).

## Frontend (from `frontend/`, with the package manager in `PKG_MANAGER`)

1. **Lockfile.** Without a lockfile, versions aren't pinned: report it
   first (the template ships none until the first install).
2. **Vulnerabilities.** `pnpm audit --prod` (or `npm audit --omit=dev`),
   then the dev dependencies separately; they don't ship to users but run
   in the build.
3. **Updates.** `pnpm outdated` (or `npm outdated`). Flag major versions,
   and packages that must move together: `react`/`react-dom`/`@types/react*`,
   `vite`/`@vitejs/plugin-react`, `eslint`/`typescript-eslint`/plugins,
   `typescript`.
4. **Hygiene.** Packages that look unused (search `src/` and the config
   files for imports; `pnpm why <pkg>`), runtime packages that belong in
   `devDependencies` (or the reverse), and heavy packages with a lighter
   platform or React alternative.

## Report

A table per side: module/package, current, available, risk (vulnerability,
breaking change, routine) and recommendation. Do not run `go get`,
`go mod tidy`, `pnpm add/update/install`, `npm install` or edit `go.mod`,
`package.json` or lockfiles; upgrades of high-impact dependencies need
approval per `AGENTS.md`.
