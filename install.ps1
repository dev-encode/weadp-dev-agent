# WeADP agent team kit - installer for Windows (PowerShell 5.1 or 7).
#
#   irm https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.ps1 | iex
#
# Options (environment variables, set before the command):
#   $env:WEADP_TARGET = 'C:\path\to\team-root'   # also set up this project right away
#   $env:WEADP_REF    = 'main'                   # branch or tag of the kit to install
#   $env:WEADP_HOME   = "$HOME\.weadp-dev-agent" # where the kit is kept
#   $env:CLAUDE_HOME  = "$HOME\.claude"          # Claude Code user folder (skills go in its skills\)
#
# What it does: clones or updates the kit, installs its skills into ~/.claude/skills (so /setup-we-adp-dev,
# /init-agents-work, /developer-mcp and "list my trd" work in every project), and, with WEADP_TARGET, runs the
# setup for that project. It replaces only skill folders it installed itself; it never touches project files
# that already exist.

function Install-WeadpKit {
    $ErrorActionPreference = 'Stop'
    $repo = 'https://github.com/dev-encode/weadp-dev-agent.git'
    $ref = $env:WEADP_REF;       if (-not $ref) { $ref = 'main' }
    $kit = $env:WEADP_HOME;      if (-not $kit) { $kit = Join-Path $HOME '.weadp-dev-agent' }
    $claude = $env:CLAUDE_HOME;  if (-not $claude) { $claude = Join-Path $HOME '.claude' }
    $skills = @('setup-we-adp-dev', 'init-agents-work', 'save-trds-to-tasks', 'developer-mcp')
    $marker = '.weadp-kit'

    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Host 'WeADP kit: git is required. Install it from https://git-scm.com/download/win and run this again.' -ForegroundColor Red
        return
    }

    # git writes progress to stderr; keep Windows PowerShell 5.1 from treating that as an error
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
    if (-not $ok -or -not (Test-Path (Join-Path $kit '.claude/skills/init-agents-work/scripts/init-agent-work.ps1'))) {
        Write-Host "WeADP kit: could not get branch '$ref' of $repo. Check the branch name and your network." -ForegroundColor Red
        return
    }
    $commit = (& git -C $kit rev-parse --short HEAD)

    # skills -> ~/.claude/skills
    $dest = Join-Path $claude 'skills'
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    foreach ($s in $skills) {
        $src = Join-Path $kit ".claude/skills/$s"
        $dst = Join-Path $dest $s
        if ((Test-Path $dst) -and -not (Test-Path (Join-Path $dst $marker))) {
            Write-Host "  = skipped $s (a skill with this name exists and was not installed by the kit)" -ForegroundColor Yellow
            continue
        }
        if (Test-Path $dst) { Remove-Item -Recurse -Force $dst }
        Copy-Item -Recurse -Path $src -Destination $dst
        Set-Content -Path (Join-Path $dst $marker) -Value "installed by the WeADP kit installer, $ref @ $commit" -Encoding Ascii
        Write-Host "  + $s"
    }
    Write-Host "Installed the WeADP kit $ref @ $commit into $dest"

    # optional: set up a project now
    if ($env:WEADP_TARGET) {
        $script = Join-Path $kit '.claude/skills/init-agents-work/scripts/init-agent-work.ps1'
        Write-Host ''
        Write-Host "Setting up $($env:WEADP_TARGET)"
        $ps = 'pwsh'
        if (-not (Get-Command pwsh -ErrorAction SilentlyContinue)) { $ps = 'powershell.exe' }
        & $ps -NoProfile -ExecutionPolicy Bypass -File $script -Target $env:WEADP_TARGET -FirstTask -WithLayout -WithTrdSkills -Command 'install.ps1'
    }

    Write-Host ''
    Write-Host 'Next:'
    Write-Host '  1. Restart Claude Code (or open a new session) so it loads the skills.'
    Write-Host '  2. In your team root, run  /setup-we-adp-dev  (or /init-agents-work for another project).'
    Write-Host '  3. With the developer MCP server connected, say  list my trd'
    Write-Host 'Update later: run the same install command again.'
}
Install-WeadpKit
