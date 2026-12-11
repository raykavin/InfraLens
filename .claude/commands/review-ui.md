---
description: Review UI files with the ui-reviewer subagent - accessibility, responsiveness, loading/error/empty states, visual consistency, and SEO only for public pages. Read-only.
argument-hint: "[files, folder or route - defaults to changed UI files]"
disable-model-invocation: true
allowed-tools:
  - Bash(git status *)
  - Bash(git diff *)
---

# Review the UI

Scope requested: $ARGUMENTS

Changed UI files (`git status --short frontend`):

!`git status --short frontend`

1. **Scope.** Use the files, folder or route given above; otherwise the
   changed `.tsx`, `.css`, `frontend/index.html` and `frontend/public/`
   files listed. If there is nothing to review, say so and stop.
2. **Delegate** to the `ui-reviewer` subagent with the exact scope and
   whether the screens are internal or public (ask the user if you can't
   tell from the code).
3. If the `web-design-guidelines` skill is installed, you may add its
   findings for the same files; merge duplicates.
4. Return one report grouped as **Blocking**, **Should fix** and **Nit**,
   with `path:line`, the problem, who is affected and the concrete fix.
5. Do not modify files. End by asking which findings to fix.
