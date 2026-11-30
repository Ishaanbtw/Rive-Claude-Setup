---
name: rive-setup
description: Set up a Mac or Windows PC from scratch to build Rive animations with Claude Code and a live side-by-side preview. Use when someone asks to install or set up Rive, the Rive CLI, or Rive with Claude Code.
---

# Rive + Claude Code setup (Mac and Windows)

Created by Ishaan Gupta. Source: https://github.com/ishaaanbtw/Rive-Claude-Setup

This skill takes a computer from nothing to a working Rive workflow. When it's done, the user opens Claude Code, describes an animation in plain language, and watches it build in the Rive preview window next to the chat. They never have to open the Rive Editor.

It installs and configures, in 7 stages:

1. **claude**: Claude Code, if it's missing (Terminal/PowerShell mode only).
2. **rive**: the Rive CLI from `releases.rive.app`, added to the PATH.
3. **node**: Node.js, only if it's missing. No admin password needed on either system.
4. **skills**: the Rive agent skills for Claude Code (`npx skills add rive-app/skills -g -a claude-code`).
5. **hook**: a Claude Code SessionStart hook that opens the preview window whenever a session starts in a Rive project folder.
6. **workspace**: a `Rive` folder in Documents with a `CLAUDE.md` that teaches Claude how to create projects, open the preview and check its work in every new chat.
7. **test**: a test project that's compiled and opened in the preview to prove it all works.

Every stage checks first and skips what's already done, so it's safe to run again to repair a setup. It never asks questions. Rive login is optional and left for later.

## Supported systems

| System | Script | Notes |
|---|---|---|
| macOS on Apple Silicon (M1 or newer) | `scripts/rive-mac-setup.sh` | Tested path. The Rive CLI doesn't support Intel Macs, and the script stops with a clear message on one. |
| Windows 10 or 11, x64 | `scripts/rive-windows-setup.ps1` | Beta. Runs in Windows PowerShell 5.1 or PowerShell 7, no admin needed. ARM PCs work through x64 emulation. |
| Linux | none | Not covered. Point the user to https://rive.app/docs/cli/getting-started |

## How it behaves

Everything is automatic. The user never answers a question or types a command, but they always know what's happening:

- Before starting, say in one short message what will be set up and that it takes 2 to 5 minutes.
- Before each stage, say in one line what it's doing and why it matters.
- After each stage, say in one line what happened (installed, already there, or skipped).
- Never ask for confirmation. Use the defaults: everything on, projects in `Documents/Rive`. Only stop if something truly needs the user, such as signing in to Claude.
- If a stage fails, try the fix from Troubleshooting once, then carry on with the rest and report it at the end.

## Step 1: work out where you are

Run one check and decide:

- `uname -s` prints `Darwin`: **Mac**. Also check `uname -m` prints `arm64`. If not, tell the user the Rive CLI needs an Apple Silicon Mac and stop.
- You're on Windows (a PowerShell tool is available, `$env:OS` is `Windows_NT`, or `uname -s` prints something starting with `MINGW` or `MSYS` in Git Bash): **Windows**.
- You can't run commands on the user's computer at all (Cowork, claude.ai chat, a Linux sandbox): use **Mode B**. If you don't know which system they're on, ask: "Are you on a Mac or Windows?"

If you can run commands on their Mac or Windows PC (Claude Code, including the desktop app's Code tab), use **Mode A**.

## Mode A: Claude Code on the user's computer

1. **Announce.** Send one message, for example:
   > Setting up Rive for you. I'll install the Rive CLI, the Rive skills for Claude, an automatic preview window and a projects folder, then run a quick test. It takes 2 to 5 minutes and you don't need to do anything. I'll update you as each part finishes.
2. **Get the script**, using the first source that works:
   1. Copy it from this skill's `scripts/` folder (next to this SKILL.md).
   2. Download it from `https://raw.githubusercontent.com/ishaaanbtw/Rive-Claude-Setup/HEAD/skills/rive-setup/scripts/<script name>`.
   3. Write the backup copy at the bottom of this file, exactly as given.

   Save it to:
   - **Mac:** `/tmp/rive-mac-setup.sh`. Check it with `bash -n /tmp/rive-mac-setup.sh`.
   - **Windows:** `$env:TEMP\rive-windows-setup.ps1` (in Git Bash, `"$TEMP/rive-windows-setup.ps1"`). Write it as plain ASCII or UTF-8.

   If the check fails, use the next source.
3. **Run it stage by stage**, so the user sees progress. For each stage, post the one-line "doing" message, run the stage, then post the result.

   | Stage | Say before |
   |---|---|
   | rive | "Installing the Rive CLI, which builds and previews animations…" |
   | node | "Checking for Node.js, needed to fetch the Rive skills…" |
   | skills | "Adding the Rive skills so I know Rive's markup language…" |
   | hook | "Setting the preview window to open automatically…" |
   | workspace | "Creating your Rive projects folder…" |
   | test | "Building a test project and opening the preview…" |

   The command for each stage:
   - **Mac:** `bash /tmp/rive-mac-setup.sh --only <stage>`
   - **Windows:** `powershell.exe -NoProfile -ExecutionPolicy Bypass -File "<full path to rive-windows-setup.ps1>" -Only <stage>`. This works from both PowerShell and Git Bash. In Git Bash, give the path in Windows form, for example from `cygpath -w "$TEMP/rive-windows-setup.ps1"`.

   Skip the `claude` stage, since you're already running in Claude Code. Add `--workspace "<folder>"` (Mac) or `-Workspace "<folder>"` (Windows) to every command only if the user asked for a different folder. Allow up to 5 minutes per stage. Each ✓ or `[OK]` line becomes your result message. Turn ✗ or `[X]` lines into a plain-English problem and fix.
4. **Finish** with a short checklist of what was set up, then the hand-off:
   > You're set. A preview window should have opened with a dark rectangle: that's an empty test project, so everything works and you can close it. From now on, open the Code tab, pick your Rive folder in Documents (or a project inside it, and the preview opens by itself), and describe what you want, e.g. "Create a project called loading-dots and build a bouncy three-dot loader."

   Mention that the automatic preview starts from the **next** session, and that `rive login` is only needed to publish or export signed files. On Windows, also mention that a small log window opens with the preview, and closing it closes the preview.

## Mode B: one line for the user to paste (Cowork, claude.ai, or no shell on their computer)

1. Tell the user in two lines that one command sets everything up automatically in 2 to 5 minutes, including Claude Code if they don't have it, and that it explains each step as it goes.
2. Give them the line for their system:

   **Mac:** open Terminal (Cmd+Space, type "Terminal", Enter), paste and press Enter:
   ```bash
   curl -fsSL https://raw.githubusercontent.com/ishaaanbtw/Rive-Claude-Setup/HEAD/skills/rive-setup/scripts/rive-mac-setup.sh | bash
   ```

   **Windows:** open PowerShell (Start menu, type "PowerShell", Enter; no admin needed), paste and press Enter:
   ```powershell
   irm https://raw.githubusercontent.com/ishaaanbtw/Rive-Claude-Setup/HEAD/skills/rive-setup/scripts/rive-windows-setup.ps1 | iex
   ```

   Tell them to watch it work. It never asks a question.
3. If the download fails (no access to GitHub, or a work network blocks it), send the script as a file instead. Copy it from this skill's `scripts/` folder, or write the backup copy below, and deliver it. Then they run:
   - **Mac:** `bash ~/Downloads/rive-mac-setup.sh`
   - **Windows:** `powershell -NoProfile -ExecutionPolicy Bypass -File "$HOME\Downloads\rive-windows-setup.ps1"`
4. Ask them to screenshot the end of the output if anything shows ✗ or `[X]`. The full log is at `~/.rive/setup.log` on both systems (on Windows, `%USERPROFILE%\.rive\setup.log`).
5. If Claude Code was newly installed, they need to sign in once: open the Claude desktop app's Code tab (from claude.com/download) or run `claude`. Claude Code needs a Pro, Max, Team or Enterprise plan. On Windows they should open a **new** PowerShell window first so `claude` and `rive` are found. Then give the same hand-off as Mode A step 4.

## Everyday use, after setup

Teach this whenever the user asks how to start, reopen or export something:

| Want to | Say to Claude Code, or run |
|---|---|
| New animation | "Create a Rive project called `name` and build …" |
| Reopen one | Open the project's folder in Claude Code. The preview opens automatically. |
| Preview window closed | "Reopen the Rive preview" |
| Check work | `rive name --verify`, `rive name --screenshot` |
| Export a .riv | `rive name --once` writes `name/build/name.riv` (unsigned) |
| Publish, or signed .riv | `rive login` once, then `rive name --publish` |
| Example projects | `rive samples` |
| Update the CLI | `rive update` |

Key facts:
- The preview is its own window, not inside Claude. It rebuilds on every save, and hover and tap states respond to the mouse.
- Without login, the live preview doesn't save a `.riv`. Use `--once` to export one.
- Each project's `AGENTS.md` / `CLAUDE.md` (written by `rive create`) holds the authoring rules. Claude reads it automatically.

## Troubleshooting

**Both systems**
- **Preview didn't open automatically:** Check that the session's folder contains `rive.yaml` (the project folder, not the parent `Rive` folder). Run `/hooks` in Claude Code to confirm the SessionStart hook is listed. As a fallback, open the preview yourself (see the workspace `CLAUDE.md`).
- **settings.json update failed:** The file probably wasn't valid JSON. A backup sits next to it (`settings.json.bak-…`). Fix the JSON and run the `hook` stage again.
- **Anything else:** Read the setup log, which has the full output of every command.

**Mac**
- **`rive: command not found`:** Open a new Terminal window, or run `source ~/.zshrc`. The binary is at `~/.rive/bin/rive`.
- **Hook test by hand:** `CLAUDE_PROJECT_DIR="$PWD" ~/.claude/hooks/rive-preview.sh`, then read `<project>/build/preview.log`.
- **`npx: command not found` after the Node install:** Open a new Terminal window so nvm loads.
- **Intel Mac:** Not supported by the Rive CLI.

**Windows**
- **`rive` or `claude` not recognized:** Open a new PowerShell window. The binaries are at `%USERPROFILE%\.rive\bin\rive.exe` and `%USERPROFILE%\.local\bin\claude.exe`.
- **"Running scripts is disabled on this system":** Run the script with `powershell -NoProfile -ExecutionPolicy Bypass -File …`, or use the `irm … | iex` line, which isn't affected.
- **Hook test by hand:** `$env:CLAUDE_PROJECT_DIR = (Get-Location).Path; powershell -NoProfile -ExecutionPolicy Bypass -File "$HOME\.claude\hooks\rive-preview.ps1"`
- **Antivirus or SmartScreen blocks a download:** Allow `rive.exe` or the Node.js download, then run the setup again.
- **Node.js** is installed privately to `%LOCALAPPDATA%\Programs\node` when it's missing.

**Undo everything**
- **Mac:** Delete `~/.claude/hooks/rive-preview.sh` and its SessionStart entry in `~/.claude/settings.json`, remove the "Added by rive-mac-setup" lines from `~/.zshrc`, and delete `~/.rive`.
- **Windows:** Delete `%USERPROFILE%\.claude\hooks\rive-preview.ps1` and its SessionStart entry in `%USERPROFILE%\.claude\settings.json`, delete `%USERPROFILE%\.rive` (and `%LOCALAPPDATA%\Programs\node` if the setup installed it), and remove those folders from your user PATH under Settings > System > About > Advanced system settings > Environment Variables.

## Backup copies of the scripts

Use these only if the bundled file and the download both fail. Write them exactly as shown. Don't paraphrase them.

### Mac: rive-mac-setup.sh

```bash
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
```

### Windows: rive-windows-setup.ps1

```powershell
# rive-windows-setup.ps1
# Created by Ishaan Gupta (https://github.com/ishaaanbtw/Rive-Claude-Setup)
# Sets up a Windows PC to build Rive animations with Claude Code, fully automatically.
# No questions asked. It explains each step as it goes.
# Safe to run again: every step checks first and skips what is already done.
#
# Usage (PowerShell, no admin needed):
#   powershell -NoProfile -ExecutionPolicy Bypass -File rive-windows-setup.ps1
#   ... -Workspace "D:\Design\Rive"
#   ... -Only rive,hook          (stages: claude rive node skills hook workspace test)
#   ... -NoClaude -NoSkills -NoHook -NoPreview
#
# Works with Windows PowerShell 5.1 and PowerShell 7. Keep this file plain ASCII.

function Invoke-RiveSetup {
    param([object[]]$CliArgs)

    # ---------- options ----------
    $docs = [Environment]::GetFolderPath('MyDocuments')
    if (-not $docs) { $docs = Join-Path $env:USERPROFILE 'Documents' }
    $Workspace = Join-Path $docs 'Rive'
    $TestProject = 'hello-rive'
    $Only = @()
    $Skip = @()
    $OpenPreview = $true

    $i = 0
    while ($i -lt $CliArgs.Count) {
        $a = [string]$CliArgs[$i]
        switch -Regex ($a) {
            '^-{1,2}workspace$' { $i++; if ($i -lt $CliArgs.Count) { $Workspace = [string]$CliArgs[$i] } }
            '^-{1,2}only$' { $i++; if ($i -lt $CliArgs.Count) { $Only = ([string]$CliArgs[$i]).Split(',') | ForEach-Object { $_.Trim().ToLower() } } }
            '^-{1,2}(noclaude|no-claude|skip-claude-install)$' { $Skip += 'claude' }
            '^-{1,2}(noskills|no-skills)$' { $Skip += 'skills'; $Skip += 'node' }
            '^-{1,2}(nohook|no-hook)$' { $Skip += 'hook' }
            '^-{1,2}(nopreview|no-preview)$' { $OpenPreview = $false }
            '^-{1,2}(yes|y)$' { }
            '^-{1,2}(help|h|\?)$' {
                Write-Host 'Usage: powershell -ExecutionPolicy Bypass -File rive-windows-setup.ps1 [-Workspace <folder>] [-Only <stages>] [-NoClaude] [-NoSkills] [-NoHook] [-NoPreview]'
                return
            }
            default { Write-Host "Unknown option: $a"; return }
        }
        $i++
    }

    $UserHome = $env:USERPROFILE
    $RiveBin = Join-Path $UserHome '.rive\bin'
    $Rive = Join-Path $RiveBin 'rive.exe'
    $ClaudeDir = Join-Path $UserHome '.claude'
    $HookScript = Join-Path $ClaudeDir 'hooks\rive-preview.ps1'
    $Settings = Join-Path $ClaudeDir 'settings.json'
    $Log = Join-Path $UserHome '.rive\setup.log'
    New-Item -ItemType Directory -Force -Path (Join-Path $UserHome '.rive') | Out-Null
    $script:Failed = $false
    $Later = New-Object System.Collections.ArrayList
    $PsExe = (Get-Process -Id $PID).Path
    $Tmp = [IO.Path]::GetTempPath()

    try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }
    $ProgressPreference = 'SilentlyContinue'

    # ---------- output helpers ----------
    function Want([string]$id) {
        if ($Skip -contains $id) { return $false }
        if ($Only.Count -eq 0) { return $true }
        return ($Only -contains $id)
    }
    function Step([int]$n, [string]$id, [string]$title, [string]$why) {
        if ($Only.Count -gt 0 -and -not (Want $id)) { return }
        Write-Host ''
        Write-Host ("[{0}/7] {1}" -f $n, $title) -ForegroundColor White
        if ($why) { Write-Host "      $why" -ForegroundColor Gray }
    }
    function Doing([string]$m) { Write-Host "  ... $m" }
    function Ok([string]$m) { Write-Host '  [OK] ' -ForegroundColor Green -NoNewline; Write-Host $m }
    function Warn([string]$m) { Write-Host '  [!]  ' -ForegroundColor Yellow -NoNewline; Write-Host $m }
    function Fail([string]$m) { Write-Host '  [X]  ' -ForegroundColor Red -NoNewline; Write-Host $m; $script:Failed = $true }
    function Skipped { if ($Only.Count -eq 0) { Write-Host '  -    Skipped' -ForegroundColor Gray } }

    function Write-Log([string]$m) { Add-Content -Path $Log -Value $m -ErrorAction SilentlyContinue }

    # Run a native program quietly; output goes to the log and is shown only on failure.
    function Invoke-Quiet([string]$File, [string[]]$Arguments) {
        Write-Log ("> $File " + ($Arguments -join ' '))
        $global:LASTEXITCODE = 0
        try {
            $out = & $File @Arguments 2>&1
            $code = $LASTEXITCODE
        } catch {
            $out = $_.Exception.Message
            $code = 1
        }
        $out | ForEach-Object { Write-Log ([string]$_) }
        if ($code -ne 0) {
            Write-Host "  ---- last lines of $Log ----" -ForegroundColor Gray
            Get-Content $Log -Tail 15 -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "  | $_" -ForegroundColor Gray }
            return $false
        }
        return $true
    }

    # Download an installer script and run it in a separate PowerShell, so it can't close this window.
    function Invoke-RemoteInstaller([string]$Url, [string]$Name) {
        $file = Join-Path $Tmp "$Name.ps1"
        try { Invoke-WebRequest -Uri $Url -OutFile $file -UseBasicParsing -ErrorAction Stop }
        catch { Write-Log "download failed: $Url $($_.Exception.Message)"; Write-Host "  Couldn't download $Url" -ForegroundColor Gray; return $false }
        $ok = Invoke-Quiet $PsExe @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $file)
        Remove-Item $file -ErrorAction SilentlyContinue
        Update-SessionPath
        return $ok
    }

    function Update-SessionPath {
        $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
        $user = [Environment]::GetEnvironmentVariable('Path', 'User')
        $env:Path = (@($user, $machine, $env:Path) | Where-Object { $_ }) -join ';'
    }

    function Add-UserPath([string]$dir) {
        $user = [Environment]::GetEnvironmentVariable('Path', 'User')
        if (-not $user) { $user = '' }
        $parts = $user.Split(';') | Where-Object { $_ }
        if ($parts -contains $dir) {
            Ok 'Windows already knows where to find it'
        } else {
            [Environment]::SetEnvironmentVariable('Path', (@($dir) + $parts) -join ';', 'User')
            Ok 'Told Windows where to find it (updated your user PATH)'
        }
        $sessionPath = [string]$env:Path
        if (($sessionPath.Split(';')) -notcontains $dir) { $env:Path = "$dir;$sessionPath" }
    }

    function Get-RiveVersion {
        try { $v = (& $Rive --version 2>$null | Select-Object -First 1); if ($v) { return " ($v)" } } catch { }
        return ''
    }

    # ---------- start ----------
    Write-Log "=== rive-windows-setup $(Get-Date) ==="
    $arch = $env:PROCESSOR_ARCHITECTURE
    if ($Only.Count -eq 0) {
        Write-Host 'Setting up Rive + Claude Code on this PC' -ForegroundColor White
        Write-Host ("  {0} ({1}). Projects folder: {2}" -f [Environment]::OSVersion.VersionString, $arch, $Workspace)
        Write-Host '  This takes about 2 to 5 minutes. Nothing needs your input.'
        if ($arch -eq 'ARM64') { Write-Host '  Note: this is an ARM PC. Rive runs here through Windows x64 emulation.' -ForegroundColor Yellow }
    }

    # ---------- 1. Claude Code ----------
    Step 1 'claude' 'Claude Code' 'The AI agent that writes your animations.'
    $claudeExe = Join-Path $UserHome '.local\bin\claude.exe'
    if (-not (Want 'claude')) { Skipped }
    elseif ((Get-Command claude -ErrorAction SilentlyContinue) -or (Test-Path $claudeExe)) {
        Ok 'Already installed'
        if (Test-Path $claudeExe) { Add-UserPath (Split-Path $claudeExe) }
    } else {
        Doing 'Downloading the official installer from claude.ai'
        if (Invoke-RemoteInstaller 'https://claude.ai/install.ps1' 'claude-install') {
            Ok 'Installed'
            if (Test-Path $claudeExe) { Add-UserPath (Split-Path $claudeExe) }
            [void]$Later.Add("Sign in to Claude: open the Claude desktop app's Code tab, or run 'claude' once in PowerShell. Claude Code needs a Pro, Max, Team or Enterprise plan.")
        } else {
            Fail "Couldn't install Claude Code. The Claude desktop app (claude.com/download) works too."
        }
    }

    # ---------- 2. Rive CLI ----------
    Step 2 'rive' 'Rive CLI' 'Builds and previews Rive animations from text files, no Rive Editor needed.'
    if (-not (Want 'rive')) { Skipped }
    else {
        if (Test-Path $Rive) {
            Ok ("Already installed" + (Get-RiveVersion))
        } elseif (Get-Command rive -ErrorAction SilentlyContinue) {
            $Rive = (Get-Command rive).Source; $RiveBin = Split-Path $Rive
            Ok "Already installed at $Rive"
        } else {
            Doing 'Downloading from releases.rive.app'
            if ((Invoke-RemoteInstaller 'https://releases.rive.app/cli/install.ps1' 'rive-install') -and (Test-Path $Rive)) {
                Ok ("Installed" + (Get-RiveVersion))
            } else {
                Fail "Couldn't install the Rive CLI. Check the internet connection and run this again."
                return
            }
        }
        Add-UserPath $RiveBin
        Doing 'Running a health check (rive doctor)'
        if (Invoke-Quiet $Rive @('doctor')) { Ok 'Health check passed' } else { Warn "Health check flagged something. Run 'rive doctor' to see it." }
    }
    if (-not (Test-Path $Rive)) { $c = Get-Command rive -ErrorAction SilentlyContinue; if ($c) { $Rive = $c.Source } }

    # ---------- 3. Node.js ----------
    Step 3 'node' 'Node.js' 'Only needed to download the Rive skills for Claude.'
    $nodeDir = Join-Path $env:LOCALAPPDATA 'Programs\node'
    if ((-not (Get-Command node -ErrorAction SilentlyContinue)) -and (Test-Path (Join-Path $nodeDir 'node.exe'))) { $env:Path = "$nodeDir;$env:Path" }
    if (-not (Want 'node')) { Skipped }
    elseif (Get-Command npx.cmd -ErrorAction SilentlyContinue) {
        Ok ("Already installed (" + (& node -v) + ")")
    } else {
        Doing 'Installing a private copy in your user folder (no admin needed, about a minute)'
        try {
            $flavor = 'win-x64-zip'; $suffix = 'win-x64'
            if ($arch -eq 'ARM64') { $flavor = 'win-arm64-zip'; $suffix = 'win-arm64' }
            $index = Invoke-RestMethod -Uri 'https://nodejs.org/dist/index.json' -UseBasicParsing -ErrorAction Stop
            $rel = $index | Where-Object { $_.lts -and ($_.files -contains $flavor) } | Select-Object -First 1
            $ver = $rel.version
            $zip = Join-Path $Tmp "node-$ver.zip"
            Invoke-WebRequest -Uri "https://nodejs.org/dist/$ver/node-$ver-$suffix.zip" -OutFile $zip -UseBasicParsing -ErrorAction Stop
            $unpack = Join-Path $Tmp "node-unpack-$PID"
            Expand-Archive -Path $zip -DestinationPath $unpack -Force
            if (Test-Path $nodeDir) { Remove-Item $nodeDir -Recurse -Force }
            New-Item -ItemType Directory -Force -Path (Split-Path $nodeDir) | Out-Null
            Move-Item (Join-Path $unpack "node-$ver-$suffix") $nodeDir
            Remove-Item $zip, $unpack -Recurse -Force -ErrorAction SilentlyContinue
            Add-UserPath $nodeDir
            Ok "Installed ($ver)"
        } catch {
            Write-Log "node install failed: $($_.Exception.Message)"
            Fail "Couldn't install Node.js. The Rive skills step will be skipped."
        }
    }

    # ---------- 4. Rive skills ----------
    Step 4 'skills' 'Rive skills for Claude' "Teaches Claude Rive's markup language and best practices."
    $npx = Get-Command npx.cmd -ErrorAction SilentlyContinue
    if (-not (Want 'skills')) { Skipped }
    elseif (-not $npx) { Warn "Skipped because Node.js isn't available. Each project's AGENTS.md still guides Claude." }
    elseif (Test-Path (Join-Path $ClaudeDir 'skills\*rive*')) { Ok 'Already installed' }
    else {
        Doing 'Downloading rive-app/skills'
        $env:DISABLE_TELEMETRY = '1'
        if (Invoke-Quiet $npx.Source @('-y', 'skills', 'add', 'rive-app/skills', '-g', '-a', 'claude-code', '-y')) { Ok 'Installed for Claude Code' }
        else { Warn "Couldn't install them. Later, run: npx skills add rive-app/skills -g -a claude-code" }
    }

    # ---------- 5. Auto-open preview ----------
    Step 5 'hook' 'Automatic preview window' 'Opens the Rive preview by itself whenever Claude starts in a Rive project.'
    if (-not (Want 'hook')) { Skipped }
    else {
        New-Item -ItemType Directory -Force -Path (Split-Path $HookScript) | Out-Null
        $hookBody = @'
# Opens the Rive preview window when a Claude Code session starts in a Rive project.
# Installed by rive-setup. Never blocks or fails the session.
try {
    $dir = $env:CLAUDE_PROJECT_DIR
    if (-not $dir) { $dir = (Get-Location).Path }
    $dir = $dir.TrimEnd('\', '/')
    if (-not (Test-Path (Join-Path $dir 'rive.yaml'))) { exit 0 }
    $rive = Join-Path $env:USERPROFILE '.rive\bin\rive.exe'
    if (-not (Test-Path $rive)) { $c = Get-Command rive -ErrorAction SilentlyContinue; if ($c) { $rive = $c.Source } else { exit 0 } }
    $running = Get-CimInstance Win32_Process -Filter "Name='rive.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -and $_.CommandLine.Contains($dir) -and -not $_.CommandLine.Contains('--') }
    if ($running) { exit 0 }
    Start-Process -FilePath $rive -ArgumentList ('"' + $dir + '"') -WorkingDirectory $dir
    Write-Output ("Rive preview window opened for " + (Split-Path $dir -Leaf) + ". A small log window opens with it: leave it open while you work.")
} catch { }
exit 0
'@
        Set-Content -Path $HookScript -Value $hookBody -Encoding ASCII
        Ok 'Added the preview launcher'

        $node = Get-Command node -ErrorAction SilentlyContinue
        if ($node) {
            if (Test-Path $Settings) {
                Copy-Item $Settings ("$Settings.bak-" + (Get-Date -Format 'yyyyMMddHHmmss'))
                Ok 'Backed up your Claude settings first'
            }
            $hookCmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' + ($HookScript -replace '\\', '/') + '"'
            $mergeJs = Join-Path $Tmp "rive-merge-$PID.js"
            $js = @'
const fs = require('fs');
const [file, cmd] = process.argv.slice(2);
let s = {};
if (fs.existsSync(file)) {
  const raw = fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, '').trim();
  if (raw) s = JSON.parse(raw);
}
s.hooks = s.hooks || {};
const list = s.hooks.SessionStart = s.hooks.SessionStart || [];
const already = list.some(g => (g.hooks || []).some(h => (h.command || '').includes('rive-preview')));
if (!already) {
  list.push({ matcher: 'startup|resume', hooks: [{ type: 'command', command: cmd }] });
}
fs.mkdirSync(require('path').dirname(file), { recursive: true });
fs.writeFileSync(file, JSON.stringify(s, null, 2) + '\n');
console.log(already ? 'exists' : 'added');
'@
            Set-Content -Path $mergeJs -Value $js -Encoding ASCII
            Write-Log "> node merge $Settings"
            $result = & $node.Source $mergeJs $Settings $hookCmd 2>> $Log
            $code = $LASTEXITCODE
            Remove-Item $mergeJs -ErrorAction SilentlyContinue
            if ($code -eq 0) {
                if ("$result".Trim() -eq 'exists') { Ok 'Claude was already set to use it' } else { Ok "Turned it on in Claude's settings" }
            } else {
                Fail "Couldn't update $Settings (it may not be valid JSON). The backup is next to it."
            }
        } else {
            Warn "Node.js isn't available to edit Claude's settings safely, so the automatic preview is off."
            [void]$Later.Add("To open the preview, ask Claude: 'open the Rive preview'.")
        }
    }

    # ---------- 6. Workspace ----------
    Step 6 'workspace' 'Rive projects folder' 'One folder for all your animations, with instructions Claude reads in every new chat.'
    if (-not (Want 'workspace')) { Skipped }
    else {
        New-Item -ItemType Directory -Force -Path $Workspace | Out-Null
        $claudeMd = Join-Path $Workspace 'CLAUDE.md'
        if (Test-Path $claudeMd) {
            Ok 'Folder ready (kept your existing CLAUDE.md)'
        } else {
            $md = @'
# Rive workspace (Windows)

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
- Open it so it keeps running after your command returns. In PowerShell:
  `Start-Process rive -ArgumentList '"<full path to project>"'`
  In Git Bash: run `rive <name>` in the background.
  It rebuilds and reloads on every save. A small log window opens with it; the
  preview closes if that window is closed.
- Don't open a second one for the same project. Check first in PowerShell:
  `Get-CimInstance Win32_Process -Filter "Name='rive.exe'" | Select CommandLine`
- If the user says the window closed or disappeared, open it again.
- Check your own work with `rive <name> --verify` and `rive <name> --screenshot`,
  then look at the PNG before telling the user it's done.

## Working style
- Build in stages: layout first, then shapes, then motion, then interactivity.
- After each change, say in one line what changed and what to look at in the preview.
- Exporting: `rive <name> --once` writes an unsigned .riv to `<name>\build\`.
  Signed files, `--publish` and `.rev` files for the Rive Editor need `rive login`.
'@
            Set-Content -Path $claudeMd -Value $md -Encoding UTF8
            Ok "Created $Workspace with instructions for Claude"
        }
    }

    # ---------- 7. Test ----------
    Step 7 'test' 'Test run' 'Builds a small test project to prove everything works.'
    if (-not (Want 'test')) { Skipped }
    elseif (-not (Test-Path $Rive)) { Fail "The Rive CLI isn't installed, so the test was skipped." }
    else {
        New-Item -ItemType Directory -Force -Path $Workspace | Out-Null
        Push-Location $Workspace
        try {
            if (Test-Path $TestProject) { Ok 'Test project already exists' }
            elseif (Invoke-Quiet $Rive @('create', $TestProject)) { Ok "Created test project '$TestProject'" }
            else { Fail "Couldn't create the test project" }
            Doing 'Compiling it'
            if (Invoke-Quiet $Rive @($TestProject, '--verify')) { Ok 'It compiles' }
            else { Fail "It didn't compile. Run: cd `"$Workspace`"; rive $TestProject --verify" }
            if ($OpenPreview -and -not $script:Failed) {
                $proj = Join-Path $Workspace $TestProject
                Start-Process -FilePath $Rive -ArgumentList ('"' + $proj + '"') -WorkingDirectory $proj
                Ok 'Opened the preview window. An empty dark rectangle means it works. You can close it.'
            }
        } finally { Pop-Location }
    }

    # ---------- done ----------
    if ($Only.Count -gt 0) {
        foreach ($l in $Later) { Warn $l }
        return
    }
    Write-Host ''
    if (-not $script:Failed) { Write-Host 'All set.' -ForegroundColor Green }
    else { Write-Host "Finished with problems (marked [X] above). Full log: $Log" -ForegroundColor Yellow }
    Write-Host ''
    Write-Host '  To make an animation:'
    Write-Host "   1. Open the Claude desktop app > Code tab (or run 'claude' in PowerShell)."
    Write-Host "   2. Choose the folder: $Workspace"
    Write-Host '      (choose a project folder inside it and the preview opens by itself)'
    Write-Host '   3. Describe it, e.g. "Create a project called loading-dots and build a'
    Write-Host '      bouncy three-dot loader."'
    Write-Host '   4. Watch the preview window and keep giving notes.'
    Write-Host ''
    Write-Host "  Open a new PowerShell window so 'rive' and 'claude' are found there."
    Write-Host "  Optional: run 'rive login' to publish or export signed .riv files."
    foreach ($l in $Later) { Warn $l }
    Write-Host ''
}

Invoke-RiveSetup -CliArgs $args
```
