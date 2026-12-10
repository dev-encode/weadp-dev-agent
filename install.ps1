# WeADP agent team kit - installer for Windows (PowerShell 5.1 or 7).
#
# Run it IN YOUR PROJECT FOLDER; it adds the kit to that folder's .claude\ and nothing else:
#   cd C:\path\to\your-project
#   irm https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.ps1 | iex
#
# Update to the newest kit (same folder):
#   $env:WEADP_UPDATE = '1'; irm https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.ps1 | iex; $env:WEADP_UPDATE = $null
#
# Writes only:  .claude\skills\  (setup-we-adp-dev, init-agents-work, save-trds-to-tasks, developer-mcp, trd-flow, task-status, weadp-help)
#               .claude\agents\  (backend, frontend, testing, reviewer)
# Install adds missing files only. Update also replaces kit files you have NOT changed (their content matches a
# version the kit shipped). A file you changed, or your own file, is never replaced; nothing is ever deleted.
# .agent-work\ and CLAUDE.md are created later by running /setup-we-adp-dev in Claude Code.
#
# Options (environment variables, set before the command):
#   $env:WEADP_UPDATE  = '1'                     # update kit files you have not changed
#   $env:WEADP_TARGET  = 'C:\path\to\project'    # install into this folder instead of the current one
#   $env:WEADP_PROJECT = 'WeADP'                 # project name used in the agent files
#   $env:WEADP_GLOBAL  = '1'                     # skills for your user only (~\.claude\skills), no project
#   $env:WEADP_REF     = 'main'                  # branch or tag of the kit
#   $env:WEADP_REPO    = 'https://...git'        # kit repository (default: dev-encode/weadp-dev-agent)
#   $env:WEADP_HOME    = "$HOME\.weadp-dev-agent" # where the downloaded kit is kept
#   $env:CLAUDE_HOME   = "$HOME\.claude"         # Claude Code user folder (only for WEADP_GLOBAL)

function Install-WeadpKit {
    $ErrorActionPreference = 'Stop'
    $repo = $env:WEADP_REPO;       if (-not $repo) { $repo = 'https://github.com/dev-encode/weadp-dev-agent.git' }
    $ref = $env:WEADP_REF;         if (-not $ref) { $ref = 'main' }
    $kit = $env:WEADP_HOME;        if (-not $kit) { $kit = Join-Path $HOME '.weadp-dev-agent' }
    $claudeHome = $env:CLAUDE_HOME; if (-not $claudeHome) { $claudeHome = Join-Path $HOME '.claude' }
    $project = $env:WEADP_PROJECT; if (-not $project) { $project = 'WeADP' }
    $global = ($env:WEADP_GLOBAL -eq '1')
    $update = ($env:WEADP_UPDATE -eq '1')
    $skills = @('setup-we-adp-dev', 'init-agents-work', 'save-trds-to-tasks', 'developer-mcp', 'trd-flow', 'task-status', 'weadp-help')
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

    # git writes progress to stderr and may print UTF-8: run it with 5.1-safe error handling and UTF-8 decoding
    $oldEnc = $null
    try { $oldEnc = [Console]::OutputEncoding; [Console]::OutputEncoding = $utf8 } catch { }
    try {
        $ErrorActionPreference = 'Continue'
        # ---- download or update the kit (full history: needed to recognise files you have not changed) ----
        if (Test-Path (Join-Path $kit '.git')) {
            Write-Host "Updating the kit in $kit ($ref)"
            if ((& git -C $kit rev-parse --is-shallow-repository 2>$null) -eq 'true') { & git -C $kit fetch --quiet --unshallow origin 2>&1 | Out-Null }
            & git -C $kit fetch --quiet origin $ref 2>&1 | Out-Null
            if ($LASTEXITCODE -eq 0) { & git -C $kit checkout --quiet --force FETCH_HEAD 2>&1 | Out-Null }
        }
        else {
            Write-Host "Downloading the kit to $kit ($ref)"
            & git clone --quiet --branch $ref $repo $kit 2>&1 | Out-Null
        }
        $ok = ($LASTEXITCODE -eq 0)
        $kitSkills = Join-Path $kit '.claude/skills'
        if (-not $ok -or -not (Test-Path (Join-Path $kitSkills 'init-agents-work/templates/agents/backend.md'))) {
            Write-Host "WeADP kit: could not get branch '$ref' of $repo. Check the branch name and your network." -ForegroundColor Red
            return
        }
        $commit = (& git -C $kit rev-parse --short HEAD)

        # every version of every kit file ever shipped (path -> blob ids), and the current one
        $history = @{}
        foreach ($line in (& git -C $kit log --format= --raw --no-abbrev --no-renames HEAD -- .claude/skills 2>$null)) {
            if ($line -match '^:\S+ \S+ \S+ ([0-9a-f]+) \S+\t(.+)$' -and $Matches[1] -notmatch '^0+$') {
                if (-not $history.ContainsKey($Matches[2])) { $history[$Matches[2]] = @{} }
                $history[$Matches[2]][$Matches[1]] = $true
            }
        }
        $current = @{}
        foreach ($line in (& git -C $kit ls-tree -r HEAD -- .claude/skills 2>$null)) {
            if ($line -match '^\S+ blob ([0-9a-f]+)\t(.+)$') { $current[$Matches[2]] = $Matches[1] }
        }

        if ($update) { Write-Host "Updating the WeADP kit ($ref @ $commit) in $claudeDir" }
        else { Write-Host "Adding the WeADP kit ($ref @ $commit) to $claudeDir" }

        $added = 0; $updated = 0; $same = 0; $kept = 0; $outdated = 0
        $keptList = New-Object System.Collections.Generic.List[string]

        # ---- skills ----
        foreach ($s in $skills) {
            $src = Join-Path $kitSkills $s
            $dst = Join-Path $claudeDir "skills/$s"
            if (-not (Test-Path -LiteralPath $src)) { continue }   # an older kit version without this skill
            $a = 0; $u = 0; $k = 0
            foreach ($f in Get-ChildItem -LiteralPath $src -Recurse -File) {
                $rel = $f.FullName.Substring($src.Length).TrimStart('\', '/').Replace('\', '/')
                $kitRel = ".claude/skills/$s/$rel"
                $d = Join-Path $dst $rel
                if (-not (Test-Path -LiteralPath $d)) {
                    $dir = Split-Path $d -Parent
                    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
                    Copy-Item -LiteralPath $f.FullName -Destination $d
                    $a++; continue
                }
                $blob = (& git -C $kit hash-object "--path=$kitRel" -- $d 2>$null)
                if ($blob -eq $current[$kitRel]) { $same++; continue }
                if ($history.ContainsKey($kitRel) -and $history[$kitRel].ContainsKey($blob)) {
                    if ($update) { Copy-Item -LiteralPath $f.FullName -Destination $d -Force; $u++ } else { $outdated++ }
                    continue
                }
                $k++; $keptList.Add("skills/$s/$rel")
            }
            $added += $a; $updated += $u; $kept += $k
            Write-Host ("  skills/{0,-20} {1} added, {2} updated, {3} kept as you have it" -f $s, $a, $u, $k)
        }

        # ---- agents (project install only): project name filled in ----
        if (-not $global) {
            foreach ($n in $agents) {
                $tplRel = ".claude/skills/init-agents-work/templates/agents/$n.md"
                $d = Join-Path $claudeDir "agents/$n.md"
                $newText = [IO.File]::ReadAllText((Join-Path $kit $tplRel), $utf8).Replace('{{PROJECT}}', $project)
                $label = "agents/$n.md"
                if (-not (Test-Path -LiteralPath $d)) {
                    $dir = Split-Path $d -Parent
                    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
                    [IO.File]::WriteAllText($d, $newText, $utf8)
                    $added++; Write-Host ("  {0,-27} added" -f $label); continue
                }
                $cur = ([IO.File]::ReadAllText($d, $utf8) -replace "`r", '').TrimEnd()
                if ($cur -eq ($newText -replace "`r", '').TrimEnd()) { $same++; Write-Host ("  {0,-27} up to date" -f $label); continue }
                $pristine = $false
                if ($history.ContainsKey($tplRel)) {
                    foreach ($b in $history[$tplRel].Keys) {
                        $old = ((& git -C $kit cat-file -p $b 2>$null) -join "`n").Replace('{{PROJECT}}', $project).TrimEnd()
                        if ($old -eq $cur) { $pristine = $true; break }
                    }
                }
                if ($pristine -and $update) { [IO.File]::WriteAllText($d, $newText, $utf8); $updated++; Write-Host ("  {0,-27} updated" -f $label) }
                elseif ($pristine) { $outdated++; Write-Host ("  {0,-27} newer version available" -f $label) }
                else { $kept++; $keptList.Add($label); Write-Host ("  {0,-27} kept as you have it" -f $label) }
            }
        }
    }
    finally {
        $ErrorActionPreference = 'Stop'
        if ($oldEnc) { try { [Console]::OutputEncoding = $oldEnc } catch { } }
    }

    Write-Host "Done: $added added, $updated updated, $same already up to date, $kept kept as you have it. Nothing was deleted; nothing outside .claude was touched."
    if ($keptList.Count -gt 0) {
        Write-Host 'Kept because they differ from every kit version (your changes or your own files):'
        $keptList | ForEach-Object { Write-Host "  = $_" }
        Write-Host '  To take the kit version of one of them, delete it and run the command again.'
    }
    if ($outdated -gt 0) {
        Write-Host ''
        Write-Host "$outdated kit file(s) you have not changed have a newer version. To update them:" -ForegroundColor Yellow
        Write-Host "  `$env:WEADP_UPDATE = '1'; irm https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.ps1 | iex; `$env:WEADP_UPDATE = `$null"
    }

    Write-Host ''
    Write-Host 'Next:'
    Write-Host '  1. Restart Claude Code (or open a new session) in this folder so it loads the agents and skills.'
    if (-not $update) { Write-Host '  2. Run  /setup-we-adp-dev  to create .agent-work and the CLAUDE.md sections.' }
    Write-Host '  With the developer MCP server connected, say  list my trd'
    if (-not $global) { Write-Host '  Commit .claude/ so the team shares it.' }
}
Install-WeadpKit
