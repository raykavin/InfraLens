---
description: Create or extend a React component with typed props, every UI state, accessibility and the project's existing styling, following the frontend rules.
argument-hint: "<ComponentName> <purpose, data it shows and where it is used>"
disable-model-invocation: true
---

# Add a component

Component: $ARGUMENTS

Paths are relative to `frontend/`.

1. **Reuse first.** Search `src/components/` and `src/features/` for a
   component doing the same job. If one exists, propose extending it (same
   concept) or composing it, and stop for confirmation before creating a
   near-duplicate.
2. **Place it** per `AGENTS.md` ("Frontend structure"): shared and
   presentational → `src/components/<Name>.tsx`; tied to one business
   area → `src/features/<feature>/<Name>.tsx`. Create the folder only now.
3. **Read the rules:** `.claude/rules/react/components.md`,
   `.claude/rules/react/ui.md` and, if it loads data,
   `.claude/rules/react/api-integration.md`. Decide whether it is used on an
   internal screen or a public page; ask if unclear.
4. **Write it:**
   - `type Props` with only what the component needs; callbacks named
     `onX`; no data fetching in presentational components;
   - semantic elements, accessible names, keyboard support, visible focus;
   - all applicable states (loading, error, empty, disabled, success);
   - styles with the tokens in `src/index.css`, in a CSS file next to the
     component (as `App.css` does) unless the project adopted another
     approach; light and dark schemes; works from 320 px.
   No new dependency (UI kit, icons, CSS framework) without approval.
5. **Use it** where the request says, wiring real data through a hook when
   needed (`/connect-endpoint` for a new endpoint).
6. **Check:** `make front-lint` and `make front-typecheck`; view it in the
   running app at mobile and desktop widths (agent-browser when installed);
   tests per `.claude/rules/react/testing.md` when a runner exists.
7. **Report** the files, the props, the states covered and what you checked
   visually (or that you could not).
