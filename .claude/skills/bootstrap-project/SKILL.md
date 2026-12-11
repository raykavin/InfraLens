---
name: bootstrap-project
description: Turns a fresh clone of this Go + React devcontainer template into a real project - backend module rename, cmd/api wiring, configuration, lint, CI, frontend naming, app shell and API client, placeholder cleanup - confirming each architectural decision with the user. Use when starting a new project from the template or when asked to set up, bootstrap or initialize the project.
disable-model-invocation: true
---

# Bootstrap a project from the template

Goal: leave both sides compiling, wired, validated and documented for the
real product, without inventing decisions.

## How to run it

1. Read `AGENTS.md` (template status) and `README.md`.
2. Walk through [checklist.md](checklist.md) section by section.
3. Items marked **[decision]** need the user's answer. Collect them in a
   single question round at the start, with a recommendation for each; don't
   decide alone.
4. Apply the changes for each section, then run `/validate all`.
5. Report: decisions taken (and by whom), files changed, items left open.

## Notes

- `init.sh` (host) already configured the dev container: project name, Go
  and Node versions, package manager, Git, timezone and AI tooling. Don't
  redo that here.
- The Go module path in `backend/go.mod` is still `my-app`; renaming it
  touches every internal import (`go mod edit -module <path>` + rewrite
  imports). Do it first, before adding backend code.
- Real configuration files (`backend/configs/api.yml`),
  `.devcontainer/.env.local` and `frontend/.env*.local` are personal and
  gitignored: create or edit them only when the user asks, and never write
  real secrets into them yourself.
- Frontend libraries (router, data fetching, forms, UI kit, test runner)
  are decisions; install only the ones the user approved, with the
  package manager in `PKG_MANAGER`, and commit the lockfile.
