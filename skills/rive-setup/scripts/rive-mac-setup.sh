#!/bin/bash
# rive-mac-setup.sh
# Created by Ishaan Gupta (https://github.com/ishaaanbtw/Rive-Claude-Setup)
# Sets up a Mac to build Rive animations with Claude Code, fully automatically.
# No questions asked. It explains each step as it goes.
# Safe to run again: every step checks first and skips what is already done.
#
# Usage:
#   bash rive-mac-setup.sh                         # do everything
#   bash rive-mac-setup.sh --workspace ~/Design/Rive
#   bash rive-mac-setup.sh --only rive,hook        # run some stages only
#   Stages: claude rive node skills hook workspace test
#   Skip one: --no-claude --no-skills --no-hook --no-preview

set -u

# ---------- options ----------
WORKSPACE="$HOME/Documents/Rive"
TEST_PROJECT="hello-rive"
ONLY=""
SKIP=" "
OPEN_PREVIEW=1

while [ $# -gt 0 ]; do
  case "$1" in
    --workspace) shift; WORKSPACE="${1:-$WORKSPACE}" ;;
    --only) shift; ONLY=",${1:-},";;
    --no-claude|--skip-claude-install) SKIP="$SKIP claude " ;;
    --no-skills) SKIP="$SKIP skills node " ;;
    --no-hook) SKIP="$SKIP hook " ;;
    --no-preview) OPEN_PREVIEW=0 ;;
    --yes|-y) ;;  # kept for compatibility: the script never asks anything
    --help|-h) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "Unknown option: $1"; exit 2 ;;
  esac
  shift
done

RIVE_BIN="$HOME/.rive/bin"
RIVE="$RIVE_BIN/rive"
CLAUDE_DIR="$HOME/.claude"
HOOK_SCRIPT="$CLAUDE_DIR/hooks/rive-preview.sh"
SETTINGS="$CLAUDE_DIR/settings.json"
LOG="$HOME/.rive/setup.log"
mkdir -p "$HOME/.rive"

# ---------- output helpers ----------
TOTAL=7
step() { local n="$1" id="$2"; shift 2; [ -n "$ONLY" ] && ! want "$id" && return 0; set -- "$n" "$@"; printf '\n\033[1m[%d/%d] %s\033[0m\n' "$1" "$TOTAL" "$2"; [ -n "${3:-}" ] && printf '      %s\n' "$3"; }
doing() { printf '  … %s\n' "$*"; }
ok()   { printf '  \033[32m✓\033[0m %s\n' "$*"; }
warn() { printf '  \033[33m!\033[0m %s\n' "$*"; }
fail() { printf '  \033[31m✗\033[0m %s\n' "$*"; FAILED=1; }
FAILED=0
LATER=()
later() { LATER+=("$1"); }

# Run a noisy command quietly; its output goes to the log, shown only on failure.
quiet() {
  echo "\$ $*" >>"$LOG"
  if "$@" >>"$LOG" 2>&1; then return 0; fi
  echo "  ---- last lines of $LOG ----"; tail -n 15 "$LOG" | sed 's/^/  | /'
  return 1
}

want() {
  # want <stage>: should this stage run?
  case "$SKIP" in *" $1 "*) return 1 ;; esac
  [ -z "$ONLY" ] && return 0
  case "$ONLY" in *",$1,"*) return 0 ;; *) return 1 ;; esac
}

skipped() { [ -n "$ONLY" ] || printf '  – Skipped\n'; }

shell_rc() { case "${SHELL:-/bin/zsh}" in */bash) echo "$HOME/.bash_profile" ;; *) echo "$HOME/.zshrc" ;; esac; }

add_to_path() {
  local dir="$1" rc line
  rc="$(shell_rc)"; touch "$rc"
  # shellcheck disable=SC2016
  line="export PATH=\"${dir/#$HOME/\$HOME}:\$PATH\""
  if grep -Fq "$line" "$rc" 2>/dev/null; then
    ok "Terminal already knows where to find it"
  else
    printf '\n# Added by rive-mac-setup\n%s\n' "$line" >>"$rc"
    ok "Told Terminal where to find it (updated $(basename "$rc"))"
  fi
  case ":$PATH:" in *":$dir:"*) ;; *) export PATH="$dir:$PATH" ;; esac
}

rive_ver() { local v; v="$("$RIVE" --version 2>/dev/null | head -1)"; [ -n "$v" ] && printf ' (%s)' "$v"; }

load_nvm() { export NVM_DIR="$HOME/.nvm"; [ -s "$NVM_DIR/nvm.sh" ] || return 1; set +u; . "$NVM_DIR/nvm.sh"; local r=$?; set -u; return $r; }
nvm_lts() { set +u; nvm install --lts; local r=$?; set -u; return $r; }

# ---------- start ----------
echo "=== rive-mac-setup $(date) ===" >>"$LOG"
if [ "$(uname -s)" != "Darwin" ]; then fail "This script is for macOS only. On Windows, use rive-windows-setup.ps1."; exit 1; fi
if [ "$(uname -m)" != "arm64" ] && [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" != "1" ]; then
  fail "The Rive CLI only runs on Apple Silicon Macs (M1 or newer). This Mac has an Intel chip."; exit 1
fi
if [ -z "$ONLY" ]; then
printf '\033[1mSetting up Rive + Claude Code on this Mac\033[0m\n'
printf '  macOS %s (%s). Projects folder: %s\n' "$(sw_vers -productVersion 2>/dev/null)" "$(uname -m)" "$WORKSPACE"
printf '  This takes about 2 to 5 minutes. Nothing needs your input.\n'
fi
command -v curl >/dev/null || { fail "curl is missing, which is unusual on a Mac."; exit 1; }

# ---------- 1. Claude Code ----------
step 1 claude "Claude Code" "The AI agent that writes your animations."
if ! want claude; then skipped
elif command -v claude >/dev/null || [ -x "$HOME/.local/bin/claude" ]; then
  ok "Already installed"
  add_to_path "$HOME/.local/bin"
else
  doing "Downloading the official installer from claude.ai"
  if curl -fsSL https://claude.ai/install.sh -o /tmp/claude-install.sh && quiet bash /tmp/claude-install.sh; then
    ok "Installed"
    add_to_path "$HOME/.local/bin"
    later "Sign in to Claude: open the Claude desktop app's Code tab, or run 'claude' once in Terminal. Claude Code needs a Pro, Max, Team or Enterprise plan."
  else
    fail "Couldn't install Claude Code. The Claude desktop app (claude.com/download) works too."
  fi
fi

# ---------- 2. Rive CLI ----------
step 2 rive "Rive CLI" "Builds and previews Rive animations from text files, no Rive Editor needed."
if ! want rive; then skipped
else
  if [ -x "$RIVE" ]; then
    ok "Already installed$(rive_ver)"
  elif command -v rive >/dev/null; then
    RIVE="$(command -v rive)"; RIVE_BIN="$(dirname "$RIVE")"
    ok "Already installed at $RIVE"
  else
    doing "Downloading from releases.rive.app"
    if curl -fsSL https://releases.rive.app/cli/install.sh -o /tmp/rive-install.sh && quiet sh /tmp/rive-install.sh; then
      ok "Installed$(rive_ver)"
    else
      fail "Couldn't install the Rive CLI. Check the internet connection and run this again."; exit 1
    fi
  fi
  add_to_path "$RIVE_BIN"
  doing "Running a health check (rive doctor)"
  if quiet "$RIVE" doctor; then ok "Health check passed"; else warn "Health check flagged something. Run 'rive doctor' to see it."; fi
fi
[ -x "$RIVE" ] || RIVE="$(command -v rive 2>/dev/null || echo "$RIVE")"

# ---------- 3. Node.js ----------
step 3 node "Node.js" "Only needed to download the Rive skills for Claude."
load_nvm >/dev/null 2>&1 || true
if ! want node; then skipped
elif command -v npx >/dev/null; then
  ok "Already installed ($(node -v))"
elif command -v brew >/dev/null; then
  doing "Installing with Homebrew (can take a minute)"
  if quiet brew install node; then ok "Installed ($(node -v))"; else fail "Homebrew couldn't install Node.js."; fi
else
  doing "Installing in your home folder with nvm (no password needed, about a minute)"
  NVM_TAG="$(curl -fsSL https://api.github.com/repos/nvm-sh/nvm/releases/latest 2>/dev/null | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -1)"
  NVM_TAG="${NVM_TAG:-v0.40.3}"
  if curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$NVM_TAG/install.sh" -o /tmp/nvm-install.sh \
     && quiet bash /tmp/nvm-install.sh && load_nvm && quiet nvm_lts; then
    ok "Installed ($(node -v))"
  else
    fail "Couldn't install Node.js. The Rive skills step will be skipped."
  fi
fi

# ---------- 4. Rive skills ----------
step 4 skills "Rive skills for Claude" "Teaches Claude Rive's markup language and best practices."
if ! want skills; then skipped
elif ! command -v npx >/dev/null; then
  warn "Skipped because Node.js isn't available. Each project's AGENTS.md still guides Claude."
elif compgen -G "$CLAUDE_DIR/skills/*rive*" >/dev/null; then
  ok "Already installed"
else
  doing "Downloading rive-app/skills"
  if DISABLE_TELEMETRY=1 quiet npx -y skills add rive-app/skills -g -a claude-code -y; then
    ok "Installed for Claude Code"
  else
    warn "Couldn't install them. Later, run: npx skills add rive-app/skills -g -a claude-code"
  fi
fi

# ---------- 5. Auto-open preview ----------
step 5 hook "Automatic preview window" "Opens the Rive preview by itself whenever Claude starts in a Rive project."
if ! want hook; then skipped
else
  mkdir -p "$CLAUDE_DIR/hooks"
  cat >"$HOOK_SCRIPT" <<'HOOK'
#!/bin/bash
# Opens the Rive preview window when a Claude Code session starts in a Rive project.
# Installed by rive-mac-setup. Never blocks or fails the session.
dir="${CLAUDE_PROJECT_DIR:-$PWD}"
[ -f "$dir/rive.yaml" ] || exit 0
RIVE="$HOME/.rive/bin/rive"
[ -x "$RIVE" ] || RIVE="$(command -v rive 2>/dev/null)"
[ -n "$RIVE" ] || exit 0
# Is the real preview process running for this project? (ignores the fallback wrapper)
running() { ps -axo command= | grep -F "rive $dir" | grep -v -e "tail -f" -e grep -e rive-preview.sh | grep -q .; }
running && exit 0
# Clean up a leftover wrapper from an earlier fallback launch.
pkill -f "tail -f /dev/null.*$dir\$" >/dev/null 2>&1
mkdir -p "$dir/build"
cd "$dir" || exit 0
nohup "$RIVE" "$dir" </dev/null >"$dir/build/preview.log" 2>&1 &
sleep 2
# Some versions exit when stdin closes; fall back to keeping stdin open.
if ! running; then
  nohup sh -c 'tail -f /dev/null | "$0" "$1"' "$RIVE" "$dir" >"$dir/build/preview.log" 2>&1 &
fi
echo "Rive preview window opened for $(basename "$dir")."
exit 0
HOOK
  chmod +x "$HOOK_SCRIPT"
  ok "Added the preview launcher"

  if command -v node >/dev/null; then
    if [ -f "$SETTINGS" ]; then
      cp "$SETTINGS" "$SETTINGS.bak-$(date +%Y%m%d%H%M%S)"
      ok "Backed up your Claude settings first"
    fi
    MERGE_JS="${TMPDIR:-/tmp}/rive-merge-$$.js"
    cat >"$MERGE_JS" <<'JS'
const fs = require('fs');
const [file, hook] = process.argv.slice(2);
let s = {};
if (fs.existsSync(file)) {
  const raw = fs.readFileSync(file, 'utf8').trim();
  if (raw) s = JSON.parse(raw);
}
s.hooks = s.hooks || {};
const list = s.hooks.SessionStart = s.hooks.SessionStart || [];
const already = list.some(g => (g.hooks || []).some(h => (h.command || '').includes('rive-preview.sh')));
if (!already) {
  list.push({ matcher: 'startup|resume', hooks: [{ type: 'command', command: `"${hook}"` }] });
}
fs.mkdirSync(require('path').dirname(file), { recursive: true });
fs.writeFileSync(file, JSON.stringify(s, null, 2) + '\n');
console.log(already ? 'exists' : 'added');
JS
    if RESULT="$(node "$MERGE_JS" "$SETTINGS" "$HOOK_SCRIPT" 2>>"$LOG")"; then
      rm -f "$MERGE_JS"
      [ "$RESULT" = exists ] && ok "Claude was already set to use it" || ok "Turned it on in Claude's settings"
    else
      rm -f "$MERGE_JS"
      fail "Couldn't update $SETTINGS (it may not be valid JSON). The backup is next to it."
    fi
  else
    warn "Node.js isn't available to edit Claude's settings safely, so the automatic preview is off."
    later "To open the preview, ask Claude: 'open the Rive preview'."
  fi
fi

# ---------- 6. Workspace ----------
step 6 workspace "Rive projects folder" "One folder for all your animations, with instructions Claude reads in every new chat."
if ! want workspace; then skipped
else
  mkdir -p "$WORKSPACE"
  if [ -f "$WORKSPACE/CLAUDE.md" ]; then
    ok "Folder ready (kept your existing CLAUDE.md)"
  else
    cat >"$WORKSPACE/CLAUDE.md" <<'MD'
# Rive workspace

This folder holds Rive projects, one subfolder each. The user builds animations by
describing them in plain language. You write the RML, scripts and shaders, and the
user watches the result in the Rive preview window next to this chat.

## Starting work
- New project: `rive create <name>` here (lowercase, hyphens, no spaces), then
  open its preview (below) and build what the user described.
- Existing project: `cd <name>` and open its preview.
- Each project has its own AGENTS.md / CLAUDE.md with the authoring rules. Read it
  before writing RML.
- Suggest opening the project folder itself in future sessions so the preview
  opens automatically.

## The preview window
- Open it with your Bash tool in the background: `rive <name>` (run_in_background).
  It rebuilds and reloads on every save. Don't open a second one for the same
  project: check with `pgrep -f "rive .*<name>"` first.
- If the user says the window closed or disappeared, open it again.
- Check your own work with `rive <name> --verify` and `rive <name> --screenshot`,
  then look at the PNG before telling the user it's done.

## Working style
- Build in stages: layout first, then shapes, then motion, then interactivity.
- After each change, say in one line what changed and what to look at in the preview.
- Exporting: `rive <name> --once` writes an unsigned .riv to `<name>/build/`.
  Signed files, `--publish` and `.rev` files for the Rive Editor need `rive login`.
MD
    ok "Created $WORKSPACE with instructions for Claude"
  fi
fi

# ---------- 7. Test ----------
step 7 test "Test run" "Builds a small test project to prove everything works."
if ! want test; then skipped
else
  mkdir -p "$WORKSPACE"; cd "$WORKSPACE" || exit 1
  if [ -d "$TEST_PROJECT" ]; then
    ok "Test project already exists"
  elif quiet "$RIVE" create "$TEST_PROJECT"; then
    ok "Created test project '$TEST_PROJECT'"
  else
    fail "Couldn't create the test project"
  fi
  doing "Compiling it"
  if quiet "$RIVE" "$TEST_PROJECT" --verify; then ok "It compiles"; else fail "It didn't compile. Run: cd \"$WORKSPACE\" && rive $TEST_PROJECT --verify"; fi
  if [ "$OPEN_PREVIEW" = 1 ] && [ "$FAILED" = 0 ]; then
    if [ -x "$HOOK_SCRIPT" ]; then
      CLAUDE_PROJECT_DIR="$WORKSPACE/$TEST_PROJECT" "$HOOK_SCRIPT" >/dev/null 2>&1
    else
      nohup "$RIVE" "$WORKSPACE/$TEST_PROJECT" </dev/null >/dev/null 2>&1 &
    fi
    ok "Opened the preview window. An empty dark rectangle means it works. You can close it."
  fi
fi

# ---------- done ----------
if [ -n "$ONLY" ]; then
  for s in "${LATER[@]+"${LATER[@]}"}"; do warn "$s"; done
  exit "$FAILED"
fi
if [ "$FAILED" = 0 ]; then
  printf '\n\033[1;32mAll set.\033[0m\n'
else
  printf '\n\033[1;33mFinished with problems (marked ✗ above).\033[0m Full log: %s\n' "$LOG"
fi
cat <<EOF

  To make an animation:
   1. Open the Claude desktop app > Code tab (or run 'claude' in Terminal).
   2. Choose the folder: $WORKSPACE
      (choose a project folder inside it and the preview opens by itself)
   3. Describe it, e.g. "Create a project called loading-dots and build a
      bouncy three-dot loader."
   4. Watch the preview window and keep giving notes.

  Optional: run 'rive login' to publish or export signed .riv files.
EOF
for s in "${LATER[@]+"${LATER[@]}"}"; do warn "$s"; done
echo
exit "$FAILED"
