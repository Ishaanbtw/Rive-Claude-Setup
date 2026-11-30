# Rive + Claude Setup

Build [Rive](https://rive.app) animations by describing them to Claude, and watch them come to life in a live preview window next to the chat. You don't need to open the Rive Editor or know any code.

This repo is a Claude skill that sets up your Mac for you. It installs the Rive CLI, teaches Claude how to write Rive animations, and makes the preview window open automatically whenever you start working.

> **Requirements:** a Mac (Apple Silicon or Intel) and a Claude Pro, Max, Team or Enterprise plan, since the setup uses Claude Code.

## Install (pick one)

### 1. Upload the skill to the Claude app

1. Download **[rive-mac-setup.zip](https://github.com/ishaaanbtw/Rive-Claude-Setup/raw/HEAD/rive-mac-setup.zip)**.
2. In Claude, go to **Settings > Capabilities > Skills** (the exact menu may vary) and upload the zip.
3. Start a new chat and say: **"Set up Rive on my Mac"**.

In the Code tab of the Claude desktop app, Claude does the whole setup for you. In a regular chat, Claude gives you one line to paste into Terminal.

### 2. Claude Code command

```bash
npx skills add ishaaanbtw/Rive-Claude-Setup -g -a claude-code -y
```

Then open Claude Code and say **"Set up Rive on my Mac"**.

### 3. One line in Terminal (no skill needed)

Open Terminal (Cmd+Space, type "Terminal", press Enter), paste this and press Enter:

```bash
curl -fsSL https://raw.githubusercontent.com/ishaaanbtw/Rive-Claude-Setup/HEAD/skills/rive-mac-setup/scripts/rive-mac-setup.sh | bash
```

It takes 2 to 5 minutes, explains each step as it goes, and never asks you anything.

## What gets set up

| Step | What it does |
|---|---|
| Claude Code | Installs it if it's missing (Terminal method only) |
| Rive CLI | Builds and previews Rive files from text, no Rive Editor needed |
| Node.js | Only if it's missing. Installed in your home folder, no password needed |
| Rive skills for Claude | Teaches Claude Rive's markup language ([rive-app/skills](https://github.com/rive-app/skills)) |
| Automatic preview | Opens the Rive preview window whenever Claude Code starts in a Rive project |
| Projects folder | `~/Documents/Rive`, with instructions Claude reads in every new chat |
| Test run | Builds a small test project and opens it to prove everything works |

You can run it again at any time. It skips anything that's already set up, so running it again also repairs a broken setup.

## Making an animation

1. Open the **Claude desktop app > Code tab**.
2. Choose your **`Documents/Rive`** folder.
3. Describe what you want, for example:
   > Create a project called loading-dots and build a bouncy three-dot loader that loops.
4. A preview window opens next to Claude. Keep giving notes ("slower", "add a shadow", "make it bounce on tap") and watch it update.

Next time, open the project's own folder (like `Documents/Rive/loading-dots`) and the preview opens by itself.

| Want to | Do this |
|---|---|
| Start something new | "Create a Rive project called `name` and build …" |
| Reopen a project | Open its folder in Claude Code |
| Bring the preview back | "Reopen the Rive preview" |
| Get the `.riv` file | "Export it", or run `rive name --once`. The file is saved to `name/build/name.riv` |
| Publish or open in the Rive Editor | Run `rive login` once, then ask Claude |

## Troubleshooting

- **`rive: command not found`:** Open a new Terminal window.
- **The preview didn't open by itself:** Make sure you opened a project folder (one with a `rive.yaml` file inside), not the parent `Rive` folder. Or just ask Claude to "open the Rive preview".
- **Something failed:** The full log is at `~/.rive/setup.log`. Run the setup again, or ask Claude to read the log and fix it.

**To undo everything:** Delete `~/.claude/hooks/rive-preview.sh` and the matching `SessionStart` entry in `~/.claude/settings.json`, remove the lines marked `# Added by rive-mac-setup` from `~/.zshrc`, and delete `~/.rive`.

## For contributors

- The skill lives in `skills/rive-mac-setup/`. `SKILL.md` holds the instructions and `scripts/rive-mac-setup.sh` does the setup.
- `SKILL.md` ends with a backup copy of the script. If you change the script, update that copy too, then rebuild the zip:
  ```bash
  cd skills && rm -f ../rive-mac-setup.zip && zip -r ../rive-mac-setup.zip rive-mac-setup -x '*.DS_Store'
  ```

Not affiliated with Rive or Anthropic. Released under the MIT License.
