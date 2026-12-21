---
description: Review the pending changes with the code-reviewer subagent, plus security-auditor and ui-reviewer when their areas changed, and return one consolidated report. Read-only.
argument-hint: "[base ref, commit range or paths - defaults to uncommitted changes]"
disable-model-invocation: true
allowed-tools:
  - Bash(git status *)
  - Bash(git diff *)
  - Bash(git log *)
---

# Review pending changes

Scope requested: $ARGUMENTS

Working tree (`git status --short`):

!`git status --short`

1. **Scope.** Without an explicit scope above, review the uncommitted
   changes (staged, unstaged and untracked files). A base ref or commit
   range means `git diff <range>`; paths limit the review to those files.
   If there is nothing to review, say so and stop.
2. **Code review.** Delegate to the `code-reviewer` subagent, passing the
   exact scope. It covers Go and TypeScript/React.
3. **Security review.** Also delegate to `security-auditor` when any changed
   file is under `backend/internal/adapter/inbound/http/`,
   `backend/internal/infra/crypto/`, `backend/internal/infra/httpserver/`,
   `backend/internal/config/`, `backend/internal/userctx/`,
   `backend/configs/`, `frontend/src/api/`, an `auth` folder,
   `frontend/index.html` or an env file, or when the change touches logging
   of user data, webhooks, `dangerouslySetInnerHTML` or third-party scripts.
4. **UI review.** Also delegate to `ui-reviewer` when any `.tsx`, `.css`,
   `frontend/index.html` or `frontend/public/` file changed.
5. Run the delegated reviews in parallel. **Consolidate** into a single
   report grouped as **Blocking**, **Should fix** and **Nit**, removing
   duplicates between reviews. Keep `path:line` references and the concrete
   fix for each finding.
6. Do not modify files. End by asking which findings to fix.
