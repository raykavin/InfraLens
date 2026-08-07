#!/bin/sh
# ============================================================================
# Optional AI tooling for the dev container (runs inside the container).
#
# Called by post-create.sh. Safe to re-run at any time:
#   make ai-setup      (or)      sh .devcontainer/setup-ai.sh
#
# Driven by containerEnv in .devcontainer/devcontainer.json (set by init.sh):
#   AI_INSTALL_CLAUDE=true  Claude Code CLI. The VS Code extension is listed
#                           in devcontainer.json and installed by VS Code; it
#                           bundles its own binary for the chat panel, the CLI
#                           adds `claude` to the integrated terminal.
#   AI_INSTALL_ECC=true     ECC plugin (https://github.com/affaan-m/ECC) via
#                           the official Claude Code plugin marketplace.
#   AI_ADDONS="..."         Space-separated Claude Code add-ons (sources below,
#                           in the add-on registry, install_addon()).
#
# Requirements: the Claude Code CLI is installed when ECC or an add-on needs
# it. Node.js comes from the dev container image (NODE_VERSION) and is never
# replaced here: ECC and ponytail hooks need Node.js >= 18; the `skills`
# installer used by every skill add-on needs >= 22.20.
#
# Guarantees:
#   - Idempotent: each step checks the current state and skips what exists.
#   - User scope only: plugins and skills go to ~/.claude (the claude_code
#     volume, so they survive rebuilds). The CLIs and Chrome live in the
#     container and are reinstalled on a new container. Project files
#     (.claude/, CLAUDE.md, AGENTS.md, .mcp.json) are never modified, and a
#     skill whose name matches a project skill or command is not installed
#     (a user skill would take precedence over the project's).
#   - Existing skills in ~/.claude/skills are never overwritten.
#   - Never logs in and never stores credentials. The `skills` installer runs
#     with its telemetry disabled.
# ============================================================================

log()  { echo "> $*"; }
info() { echo "  $*"; }
warn() { echo "  [!] $*" >&2; }

is_true() {
  case "$1" in true | TRUE | True | 1 | yes | y) return 0 ;; *) return 1 ;; esac
}

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CLAUDE_INSTALL_URL="https://claude.ai/install.sh"
CLAUDE_BIN="$HOME/.local/bin/claude"
CLAUDE_HOME="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
ECC_MARKETPLACE="affaan-m/ECC"
ECC_PLUGIN="ecc@ecc"
PONYTAIL_MARKETPLACE="DietrichGebert/ponytail"
PONYTAIL_PLUGIN="ponytail@ponytail"
ADDONS_KNOWN="ponytail grill-me caveman agent-browser find-skills web-design-guidelines anti-ui-slop ui-design image-to-ui ui-radar canvas-design seo-audit ai-seo"
NODE_MIN_HOOKS="18.0"
NODE_MIN_SKILLS="22.20"

WANT_CLAUDE=false
WANT_ECC=false
is_true "$AI_INSTALL_CLAUDE" && WANT_CLAUDE=true
is_true "$AI_INSTALL_ECC" && WANT_ECC=true

# Known add-ons, in a fixed order; unknown names are reported and ignored
ADDONS=""
for name in $AI_ADDONS; do
  case " $ADDONS_KNOWN " in
    *" $name "*) ;;
    *) warn "Unknown add-on '$name' in AI_ADDONS (known: $ADDONS_KNOWN), ignoring"; continue ;;
  esac
done
for name in $ADDONS_KNOWN; do
  case " $AI_ADDONS " in *" $name "*) ADDONS="$ADDONS $name" ;; esac
done
ADDONS="${ADDONS# }"

has_addon() {
  case " $ADDONS " in *" $1 "*) return 0 ;; *) return 1 ;; esac
}

if [ "$WANT_CLAUDE" = false ] && [ "$WANT_ECC" = false ] && [ -z "$ADDONS" ]; then
  log "AI tooling disabled (AI_INSTALL_CLAUDE / AI_INSTALL_ECC are not true, AI_ADDONS is empty), skipping"
  exit 0
fi

# Prints the path of an installed Claude Code CLI, if any
claude_path() {
  if [ -x "$CLAUDE_BIN" ]; then
    echo "$CLAUDE_BIN"
  else
    command -v claude 2>/dev/null
  fi
}

install_claude_cli() {
  cli="$(claude_path)"
  if [ -n "$cli" ]; then
    info "Claude Code CLI already installed: $("$cli" --version 2>/dev/null)"
  else
    log "Installing Claude Code CLI (official native installer)"
    installer="$(mktemp)"
    # Download first so a network error is not hidden by the pipe into bash
    if ! curl -fsSL "$CLAUDE_INSTALL_URL" -o "$installer"; then
      rm -f "$installer"
      warn "Could not download $CLAUDE_INSTALL_URL (network or proxy issue)."
      return 1
    fi
    bash "$installer"
    status=$?
    rm -f "$installer"
    if [ "$status" -ne 0 ] || [ ! -x "$CLAUDE_BIN" ]; then
      warn "Claude Code installer failed (exit $status)."
      return 1
    fi
    info "Installed: $("$CLAUDE_BIN" --version 2>/dev/null)"
  fi

  # ~/.local/bin is not on PATH for every shell (fish, sh, VS Code tasks):
  # expose the CLI through /usr/local/bin. Recreated on each rebuild.
  if [ -x "$CLAUDE_BIN" ] && [ "$(readlink /usr/local/bin/claude 2>/dev/null)" != "$CLAUDE_BIN" ]; then
    sudo ln -sf "$CLAUDE_BIN" /usr/local/bin/claude || warn "Could not link /usr/local/bin/claude; use $CLAUDE_BIN"
  fi
}

# node_at_least MAJOR.MINOR -> true when node and npx exist and node >= version
node_at_least() {
  command -v npx > /dev/null 2>&1 || return 1
  node -e '
    const [a, b] = process.versions.node.split(".").map(Number);
    const [ma, mb] = process.argv[1].split(".").map(Number);
    process.exit(a > ma || (a === ma && b >= mb) ? 0 : 1);
  ' "$1" 2> /dev/null
}

node_version() { node --version 2> /dev/null || echo "none"; }

# Installs a Claude Code plugin at user scope from a GitHub marketplace
# install_plugin LABEL MARKETPLACE_REPO PLUGIN_ID
install_plugin() {
  cli="$(claude_path)"
  if [ -z "$cli" ]; then
    warn "$1 needs the Claude Code CLI, which is not installed."
    return 1
  fi
  if ! command -v git > /dev/null 2>&1; then
    warn "$1 needs git, which is not installed."
    return 1
  fi

  if "$cli" plugin list --json 2>/dev/null | grep -Eq "\"id\": *\"$3\""; then
    info "$1 already installed ($3), skipping"
    info "Update it with: claude plugin marketplace update ${3#*@} && claude plugin update $3"
    return 0
  fi

  log "Installing $1 plugin ($3 from $2, user scope)"
  # Both commands are no-ops when the marketplace/plugin already exist
  "$cli" plugin marketplace add "$2" --scope user || {
    warn "Could not add the $1 marketplace ($2)."
    return 1
  }
  "$cli" plugin install "$3" --scope user || {
    warn "Could not install $3."
    return 1
  }
}

# Copies skills into ~/.claude/skills with the official `skills` installer
# (https://github.com/vercel-labs/skills). --copy keeps real files in the
# claude_code volume instead of symlinks into a directory lost on rebuild.
# install_skills LABEL SOURCE_REPO SKILL...
install_skills() {
  label="$1"
  source="$2"
  shift 2
  for skill in "$@"; do
    # A user skill outranks a project skill or command with the same name
    if [ -e "$PROJECT_DIR/.claude/skills/$skill" ] || [ -e "$PROJECT_DIR/.claude/commands/$skill.md" ]; then
      warn "$label: '$skill' has the same name as this project's /$skill; not installing it, so the project's version keeps working."
      return 1
    fi
  done
  missing=""
  for skill in "$@"; do
    [ -f "$CLAUDE_HOME/skills/$skill/SKILL.md" ] || missing="$missing $skill"
  done
  if [ -z "$missing" ]; then
    info "$label already installed ($CLAUDE_HOME/skills), skipping"
    return 0
  fi
  if ! node_at_least "$NODE_MIN_SKILLS"; then
    warn "$label: the skills installer needs Node.js >= $NODE_MIN_SKILLS (found $(node_version)). Choose Node.js 22 or 24 in init.sh and rebuild."
    return 1
  fi

  log "Installing $label from $source:$missing"
  set --
  for skill in $missing; do set -- "$@" --skill "$skill"; done
  if ! DISABLE_TELEMETRY=1 npx -y skills@latest add "$source" "$@" \
    --global --agent claude-code --copy --yes; then
    warn "Could not install $label from $source."
    return 1
  fi
  for skill in $missing; do
    if [ ! -f "$CLAUDE_HOME/skills/$skill/SKILL.md" ]; then
      warn "$label: skill '$skill' was not installed into $CLAUDE_HOME/skills."
      return 1
    fi
  done
}

install_agent_browser() {
  if command -v agent-browser > /dev/null 2>&1; then
    info "agent-browser CLI already installed: $(agent-browser --version 2>/dev/null)"
  else
    log "Installing the agent-browser CLI (npm, global)"
    if ! sudo env "PATH=$PATH" npm install -g --no-fund --no-audit agent-browser; then
      warn "npm could not install agent-browser."
      return 1
    fi
  fi

  if ls -d "$HOME"/.agent-browser/browsers/chrome-* > /dev/null 2>&1; then
    info "Chrome for Testing already installed (~/.agent-browser/browsers), skipping"
  else
    log "Installing Chrome for Testing and its system libraries (agent-browser install --with-deps)"
    if ! agent-browser install --with-deps; then
      warn "agent-browser could not install Chrome or its system libraries."
      return 1
    fi
  fi

  install_skills "agent-browser skill" "vercel-labs/agent-browser" agent-browser
}

# Add-on registry: name -> official install method and source repository
install_addon() {
  case "$1" in
    # Workflow
    ponytail) install_plugin "ponytail" "$PONYTAIL_MARKETPLACE" "$PONYTAIL_PLUGIN" ;;
    grill-me) install_skills "grill-me" "mattpocock/skills" grill-me grilling ;;
    caveman) install_skills "caveman" "JuliusBrussee/caveman" caveman ;;
    find-skills) install_skills "find-skills" "vercel-labs/skills" find-skills ;;
    # Browser
    agent-browser) install_agent_browser ;;
    # Design
    web-design-guidelines) install_skills "web-design-guidelines" "vercel-labs/agent-skills" web-design-guidelines ;;
    anti-ui-slop) install_skills "anti-ui-slop" "uizze/uizze" anti-ui-slop ;;
    ui-design) install_skills "ui-design" "uizze/uizze" ui-design ;;
    image-to-ui) install_skills "image-to-ui" "uizze/uizze" image-to-ui ;;
    ui-radar) install_skills "ui-radar" "uizze/uizze" ui-radar ;;
    canvas-design) install_skills "canvas-design" "anthropics/skills" canvas-design ;;
    # SEO
    seo-audit) install_skills "seo-audit" "coreyhaines31/marketingskills" seo-audit ;;
    ai-seo) install_skills "ai-seo" "coreyhaines31/marketingskills" ai-seo ;;
  esac
}

failed=""

cli_ok=true
if [ "$WANT_CLAUDE" = true ] || [ "$WANT_ECC" = true ] || [ -n "$ADDONS" ]; then
  [ "$WANT_CLAUDE" = false ] && info "Claude Code CLI is required by ECC and the add-ons; installing it"
  install_claude_cli || { cli_ok=false; failed="$failed claude-cli"; }
fi

if [ "$WANT_ECC" = true ] || [ -n "$ADDONS" ]; then
  if node_at_least "$NODE_MIN_HOOKS"; then
    info "Node.js $(node_version) found"
  else
    warn "Node.js >= $NODE_MIN_HOOKS with npx is required (found $(node_version)); it should come from the dev container image."
  fi
fi

if [ "$WANT_ECC" = true ]; then
  if [ "$cli_ok" = true ] && node_at_least "$NODE_MIN_HOOKS"; then
    install_plugin "ECC" "$ECC_MARKETPLACE" "$ECC_PLUGIN" || failed="$failed ecc"
  else
    warn "Skipping ECC: it needs the Claude Code CLI and Node.js >= $NODE_MIN_HOOKS."
    failed="$failed ecc"
  fi
fi

for addon in $ADDONS; do
  if [ "$addon" = ponytail ] && { [ "$cli_ok" = false ] || ! node_at_least "$NODE_MIN_HOOKS"; }; then
    warn "Skipping ponytail: it needs the Claude Code CLI and Node.js >= $NODE_MIN_HOOKS."
    failed="$failed $addon"
    continue
  fi
  install_addon "$addon" || failed="$failed $addon"
done

echo ""
if [ -n "$failed" ]; then
  warn "AI tooling setup did not complete (failed:$failed). The rest of the dev container is unaffected."
  warn "Everything else was installed. Fix the issue above (usually network/proxy access) and retry"
  warn "inside the container; finished parts are skipped:"
  warn "    make ai-setup"
  warn "To disable a component instead, re-run ./init.sh on the host (or edit AI_INSTALL_* /"
  warn "AI_ADDONS in .devcontainer/devcontainer.json) and rebuild the container."
  exit 1
fi

log "AI tooling ready"
info "Sign in once: run 'claude' in the terminal or open the Claude Code panel in VS Code."
info "Credentials and settings persist in the claude_code volume (~/.claude)."
if [ "$WANT_ECC" = true ]; then
  info "ECC options (hooks, hook profile): /plugin configure $ECC_PLUGIN inside Claude Code."
fi
if [ -n "$ADDONS" ]; then
  info "Add-ons:$(for a in $ADDONS; do printf ' %s' "$a"; done)"
  has_addon ponytail && info "  ponytail is active in every session: '/ponytail off' turns it off, /ponytail-help lists its commands."
  has_addon grill-me && info "  /grill-me starts an interview about your plan."
  has_addon caveman && info "  /caveman for terse replies; 'stop caveman' goes back to normal."
  has_addon find-skills && info "  Ask Claude to find a skill for a task (find-skills)."
  has_addon agent-browser && info "  agent-browser drives a headless Chrome; Claude uses it to check the running UI."
  has_addon web-design-guidelines && info "  /web-design-guidelines <files> reviews UI code against the Web Interface Guidelines."
  { has_addon anti-ui-slop || has_addon ui-design || has_addon image-to-ui || has_addon ui-radar; } \
    && info "  UIZZE skills (anti-ui-slop, ui-design, image-to-ui, ui-radar) are for design tasks; ui-radar queries uizze.com."
  has_addon canvas-design && info "  /canvas-design creates posters and visual assets as PNG/PDF (not app UI)."
  { has_addon seo-audit || has_addon ai-seo; } && info "  seo-audit / ai-seo apply to public pages only."
fi
exit 0
