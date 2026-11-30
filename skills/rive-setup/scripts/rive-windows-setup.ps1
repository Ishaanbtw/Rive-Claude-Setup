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
