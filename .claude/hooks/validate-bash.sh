#!/bin/sh
# ============================================================================
# PreToolUse hook for the Bash tool (registered in .claude/settings.json).
#
# Blocks the few commands this repository forbids for agents. Exit code 2
# blocks the call and sends stderr back to Claude; exit 0 lets the normal
# permission rules decide. Keep the list short and specific: this is a safety
# net, not a sandbox.
# ============================================================================

input="$(cat)"

# Extract tool_input.command; without jq, match against the raw JSON payload
# (patterns therefore also accept a '"' before a command name)
if command -v jq > /dev/null 2>&1; then
  cmd="$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)"
else
  cmd="$input"
fi
[ -n "$cmd" ] || exit 0

block() {
  echo "Blocked by .claude/hooks/validate-bash.sh: $1" >&2
  echo "Do not work around this block; explain to the user why the command is needed." >&2
  exit 2
}

has() { printf '%s\n' "$cmd" | grep -Eq -- "$1"; }

# Start of an rm command (after a separator, a space or a quote)
RM='(^|[;&|[:space:]"])rm[[:space:]][^;&|]*'

# Skipping Git hooks hides failing checks
if has '(^|[[:space:]])--no-verify([^[:alnum:]-]|$)'; then
  block "skipping Git hooks (--no-verify) is not allowed; fix the failing check instead."
fi

# Persistent caches (named volumes): Go modules/tools, Claude Code state,
# frontend dependencies and the pnpm store
if has 'go[[:space:]]+clean([[:space:]][^;&|]*)?[[:space:]]-modcache'; then
  block "'go clean -modcache' wipes the persistent /go/pkg module cache."
fi
if has "$RM"'(/go/(pkg|bin)|(~|\$HOME|\$\{HOME\}|/home/[^/[:space:]]+)/\.claude)([/[:space:]"]|$)'; then
  block "deleting /go/pkg, /go/bin or ~/.claude (persistent caches and Claude credentials) is not allowed."
fi
if has "$RM"'(^|[[:space:]"/])node_modules/?([[:space:]"]|$)'; then
  block "deleting node_modules (a persistent volume) is not allowed; change dependencies with the package manager, or run 'pnpm install' to repair them."
fi
if has "$RM"'(~|\$HOME|\$\{HOME\}|/home/[^/[:space:]]+)/\.local/share/pnpm([/[:space:]"]|$)'; then
  block "deleting the pnpm store (a persistent volume) is not allowed."
fi

# Repository history
if has "$RM"'(^|[[:space:]])(\./)?\.git([/[:space:]"]|$)'; then
  block "deleting the .git directory is not allowed."
fi

# Local secret files (gitignored): env files and real configs, not *.example.*
secret_reads="$(printf '%s\n' "$cmd" \
  | grep -Eo '(^|[;&|[:space:]"])(cat|less|more|head|tail|bat|nl|strings|xxd|od|base64)[[:space:]][^;&|]*' \
  | grep -Eo '[^[:space:]"]*(\.env(\.[[:alnum:]_-]+)*|configs/[[:alnum:]_.-]+\.ya?ml)([^[:alnum:]_.-]|$)' \
  | grep -v '\.example' || true)"
if [ -n "$secret_reads" ]; then
  block "printing local secret files (.env*, backend/configs/*.yml) is not allowed; use the *.example.* files to learn their structure."
fi

exit 0
