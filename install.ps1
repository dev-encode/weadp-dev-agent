# WeADP agent team kit - installer for Windows (PowerShell 5.1 or 7).
#
# Run it IN YOUR PROJECT FOLDER; it adds the kit to that folder's .claude\ and nothing else:
#   cd C:\path\to\your-project
#   irm https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.ps1 | iex
#
# Writes only:  .claude\skills\  (setup-we-adp-dev, init-agents-work, save-trds-to-tasks, developer-mcp)
#               .claude\agents\  (backend, frontend, testing, reviewer)
# If .claude\ already exists, the kit is ADDED to it: an existing file is never replaced, nothing is deleted.
# .agent-work\ and CLAUDE.md are created later by running /setup-we-adp-dev in Claude Code.
#
# Options (environment variables, set before the command):
#   $env:WEADP_TARGET  = 'C:\path\to\project'    # install into this folder instead of the current one
#   $env:WEADP_PROJECT = 'WeADP'                 # project name used in the agent files
#   $env:WEADP_GLOBAL  = '1'                     # skills for your user only (~\.claude\skills), no project
#   $env:WEADP_REF     = 'main'                  # branch or tag of the kit
#   $env:WEADP_HOME    = "$HOME\.weadp-dev-agent" # where the downloaded kit is kept
#   $env:CLAUDE_HOME   = "$HOME\.claude"         # Claude Code user folder (only for WEADP_GLOBAL)

function Install-WeadpKit {
    $ErrorActionPreference = 'Stop'
    $repo = 'https://github.com/dev-encode/weadp-dev-agent.git'
    $ref = $env:WEADP_REF;         if (-not $ref) { $ref = 'main' }
    $kit = $env:WEADP_HOME;        if (-not $kit) { $kit = Join-Path $HOME '.weadp-dev-agent' }
    $claudeHome = $env:CLAUDE_HOME; if (-not $claudeHome) { $claudeHome = Join-Path $HOME '.claude' }
    $project = $env:WEADP_PROJECT; if (-not $project) { $project = 'WeADP' }
    $global = ($env:WEADP_GLOBAL -eq '1')
    $skills = @('setup-we-adp-dev', 'init-agents-work', 'save-trds-to-tasks', 'developer-mcp')
    $agents = @('backend', 'frontend', 'testing', 'reviewer')
    $utf8 = New-Object System.Text.UTF8Encoding($false)

    # ---- where to install ----
    if ($global) { $claudeDir = $claudeHome }
    else {
        $target = $env:WEADP_TARGET
        if (-not $target) { $target = (Get-Location).Path }
        if (-not (Test-Path $target -PathType Container)) { Write-Host "WeADP kit: folder not found: $target" -ForegroundColor Red; return }
        $target = (Resolve-Path $target).Path.TrimEnd('\', '/')
        $homeDir = (Resolve-Path $HOME).Path.TrimEnd('\', '/')
        if ($target -eq $homeDir -or $target -match '^[A-Za-z]:$' -or $target -like "$env:WINDIR*") {
            Write-Host "WeADP kit: '$target' is not a project folder." -ForegroundColor Red
            Write-Host '  cd into your project folder and run the command again,'
            Write-Host "  or set `$env:WEADP_GLOBAL = '1' to install the skills for your user only."
            return
        }
        $claudeDir = Join-Path $target '.claude'
    }

    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Host 'WeADP kit: git is required. Install it from https://git-scm.com/download/win and run this again.' -ForegroundColor Red
        return
    }

    # ---- download or update the kit (git writes progress to stderr: relax 5.1's error handling here) ----
    $ErrorActionPreference = 'Continue'
    if (Test-Path (Join-Path $kit '.git')) {
        Write-Host "Updating the kit in $kit ($ref)"
        & git -C $kit fetch --quiet --depth 1 origin $ref 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) { & git -C $kit checkout --quiet --force FETCH_HEAD 2>&1 | Out-Null }
    }
    else {
        Write-Host "Downloading the kit to $kit ($ref)"
        & git clone --quiet --depth 1 --branch $ref $repo $kit 2>&1 | Out-Null
    }
    $ok = ($LASTEXITCODE -eq 0)
    $ErrorActionPreference = 'Stop'
    $kitSkills = Join-Path $kit '.claude/skills'
    if (-not $ok -or -not (Test-Path (Join-Path $kitSkills 'init-agents-work/templates/agents/backend.md'))) {
        Write-Host "WeADP kit: could not get branch '$ref' of $repo. Check the branch name and your network." -ForegroundColor Red
        return
    }
    $commit = (& git -C $kit rev-parse --short HEAD)
    Write-Host "Adding the WeADP kit ($ref @ $commit) to $claudeDir"

    $added = 0; $kept = 0
    # ---- skills: copy only files that are missing ----
    foreach ($s in $skills) {
        $src = Join-Path $kitSkills $s
        $dst = Join-Path $claudeDir "skills/$s"
        $a = 0; $k = 0
        foreach ($f in Get-ChildItem -LiteralPath $src -Recurse -File) {
            $rel = $f.FullName.Substring($src.Length).TrimStart('\', '/')
            $d = Join-Path $dst $rel
            if (Test-Path -LiteralPath $d) { $k++; continue }
            $dir = Split-Path $d -Parent
            if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
            Copy-Item -LiteralPath $f.FullName -Destination $d
            $a++
        }
        $added += $a; $kept += $k
        Write-Host ("  skills/{0,-20} {1} added, {2} kept" -f $s, $a, $k)
    }

    # ---- agents (project install only): fill in the project name, never replace ----
    if (-not $global) {
        foreach ($n in $agents) {
            $d = Join-Path $claudeDir "agents/$n.md"
            if (Test-Path -LiteralPath $d) { $kept++; Write-Host ("  {0,-27} kept (already there)" -f "agents/$n.md"); continue }
            $dir = Split-Path $d -Parent
            if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
            $text = [IO.File]::ReadAllText((Join-Path $kitSkills "init-agents-work/templates/agents/$n.md"), $utf8)
            [IO.File]::WriteAllText($d, $text.Replace('{{PROJECT}}', $project), $utf8)
            $added++
            Write-Host ("  {0,-27} added" -f "agents/$n.md")
        }
    }
    Write-Host "Done: $added files added, $kept existing files left unchanged. Nothing outside .claude was touched."

    Write-Host ''
    Write-Host 'Next:'
    Write-Host '  1. Restart Claude Code (or open a new session) in this folder so it loads the agents and skills.'
    Write-Host '  2. Run  /setup-we-adp-dev  to create .agent-work and the CLAUDE.md sections.'
    Write-Host '  3. With the developer MCP server connected, say  list my trd'
    if (-not $global) { Write-Host '  Commit .claude/ so the team shares it.' }
}
Install-WeadpKit
