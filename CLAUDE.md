# CLAUDE.md

Claude Code entry point. The project context, architecture, commands and
rules shared with other agents live in `AGENTS.md`, imported below. Add only
Claude Code-specific guidance to this file.

@AGENTS.md

## How context is loaded

- **Every session:** this file, `AGENTS.md` (import above) and, if present,
  your personal `CLAUDE.local.md`.
- **On demand:** `.claude/rules/**/*.md` declare `paths:` and load when you
  read or edit a matching file. Rules are grouped by scope: `shared/` (both
  sides), `go/`, `typescript/` and `react/`. When you are about to *create*
  files in an area, read its rule first (table in `AGENTS.md`).
- **Never automatically:** `.claude/docs/*.md` references. Open one when a
  rule or skill points to it.

## Skills (`.claude/skills/`)

| Skill | When |
| --- | --- |
| `/implement-feature` | Adding or changing an endpoint, use case, entity, repository, integration, screen, component or the API calls between them. |
| `/validate` | Before reporting any code change as done (checks the side(s) that changed). |
| `/bootstrap-project` | Turning a fresh clone of the template into a real project. User-invoked only. |
| `/deploy` | Building/pushing the production images. User-invoked only. |

## Commands (`.claude/commands/`)

Shortcuts that only the user triggers (`disable-model-invocation:
true`), so they add nothing to the context until they are typed. Multi-step
procedures that Claude should also pick up on its own belong in skills.

| Command | What it does |
| --- | --- |
| `/fix-issue <bug>` | Reproduce (test first when a runner exists), fix the root cause, validate. Backend or frontend. |
| `/review-changes [range\|paths]` | `code-reviewer`, plus `security-auditor` and `ui-reviewer` when their areas changed; one consolidated, read-only report. |
| `/add-tests <target>` | Tests for a Go package/file/function, or for a frontend module once a test runner exists. |
| `/add-mock <Interface>` | Hand-written functional mock of a Go `port` interface. |
| `/add-config <key> <type> <purpose>` | New backend setting: field, `ValidateX`, `configs/*.example.yml`, tests. |
| `/audit-deps [backend\|frontend] [module]` | Vulnerabilities, updates, unused modules/packages, gobox version; report only. |
| `/add-component <Name> <purpose>` | React component with typed props, states, accessibility and the project's styling. |
| `/connect-endpoint <METHOD /api/v1/...>` | Typed frontend API function + hook for a backend endpoint, synced with its DTOs/Swagger. |
| `/review-ui [paths]` | `ui-reviewer` on UI files: accessibility, responsiveness, states, visual consistency, SEO for public pages. Read-only. |

## Subagents (`.claude/agents/`)

- `code-reviewer`: read-only review of the current diff (Go and
  TypeScript/React) against `AGENTS.md` and `.claude/rules/`. Use it after
  implementing a feature.
- `security-auditor`: read-only audit of auth, CORS/CSRF, cookies, secrets,
  logging, webhooks and frontend exposure (XSS, `VITE_*`, token handling).
- `ui-reviewer`: read-only review of UI changes for accessibility,
  responsiveness, loading/error/empty states and visual consistency, with
  internal and public pages judged by their own criteria.

## Guardrails (`.claude/settings.json`)

- Pre-approved: Go build/vet/test, golangci-lint, frontend lint, typecheck
  and build scripts, `make back-test|back-lint|back-swagger|front-lint|front-typecheck|front-build|lint|test`,
  read-only Git and package listings. Asks first: `git push`,
  `git reset --hard`, `git clean`, `make back-build|back-deploy|front-build-image`.
  Denied: reading `.devcontainer/.env.local`, `backend/configs/api.yml`,
  root `.env*` files and `frontend/.env` / `.env.local` / `.env.*.local`.
- `PreToolUse` hook `.claude/hooks/validate-bash.sh` blocks `--no-verify`,
  deleting the Go, Node or Claude caches or `.git`, and printing local
  secret files. When a command is blocked, do not look for a workaround;
  explain why the command was needed and let the user decide.
- `PostToolUse` hook `.claude/hooks/check-edited-file.sh` checks only the
  file you just wrote: ESLint (errors only, no `--fix`) for
  `frontend/**/*.ts(x)` and `gofmt -l` for `backend/**/*.go`. It never
  modifies files and never runs the type checker, build or tests; run
  `/validate` for those. Fix what it reports before moving on.

## MCP servers

- No server is active by default. `.mcp.example.json` documents `gopls`,
  GitHub and Context7; a developer enables them in `.mcp.json` or at local
  scope (`README.md`, "MCP servers").
- When `gopls` is available (pre-approved through `enabledMcpjsonServers`;
  it runs in `backend/`), prefer its tools for Go code intelligence before
  grepping: `go_workspace`, `go_search`, `go_file_context`,
  `go_package_api`, `go_symbol_references`, `go_diagnostics`,
  `go_vulncheck`.

## Plugins and add-ons

ECC and the optional add-ons are installed per developer at user scope, and
their skills, agents and hooks are generic. When they conflict with this
repository's `AGENTS.md`, `CLAUDE.md` or `.claude/rules/`, follow the
repository.

- **Workflow add-ons** (ponytail, grill-me, caveman, find-skills):
  suggest skills found with `find-skills`, but install one only after the
  user approves, and only globally (`-g`), never into this repository's
  `.claude/skills/`.
- **Design add-ons** (web-design-guidelines, anti-ui-slop, ui-design,
  image-to-ui, ui-radar, canvas-design): use them when the task is design
  work (new screen design, an approved redesign, a UI review, reproducing a
  supplied mockup, visual assets) or when the user invokes them. For routine
  feature work, follow `.claude/rules/react/ui.md` and the existing visual
  system; extending a screen is not a redesign. Searching external
  catalogs (ui-radar, UIZZE) happens only when the user asks; never send
  source code, internal data or unreleased product details in those queries.
- **SEO add-ons** (seo-audit, ai-seo): only for public, indexable pages
  and only when the task is about search or AI visibility. Internal and
  authenticated screens get no SEO work. Indexing, `robots`, sitemaps and
  content strategy changes need approval.
- **agent-browser**: use it to look at the running app (`make front-dev`)
  when a change affects what users see; prefer it over guessing from code.
