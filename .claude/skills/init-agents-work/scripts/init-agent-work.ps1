<#
.SYNOPSIS
  Creates the agent team kit in a project: .claude/agents/, .agent-work/ (playbook, verification policy, board,
  task records, log) and the "Agent team" section of CLAUDE.md. Never overwrites an existing file.

.DESCRIPTION
  Templates come from ../templates next to this script. Values that are not passed are detected from the project
  (app folders, release branch, ports, migrations); what cannot be detected becomes TBD.
  Works in Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux). All paths use '/', which every
  platform accepts. On macOS/Linux run it with pwsh, or through init-agent-work.sh next to this file.

.EXAMPLE
  # From the team root, WeADP defaults, plus the first task record and the TRD skills:
  pwsh -File .claude/skills/init-agents-work/scripts/init-agent-work.ps1 -FirstTask -WithLayout -WithTrdSkills

.EXAMPLE
  # Another project, preview only:
  pwsh -File init-agent-work.ps1 -Target ~/work/MyApp -Project MyApp -DryRun
#>
[CmdletBinding()]
param(
    [string]$Target = (Get-Location).Path,
    [string]$Project = 'WeADP',
    [string]$BackendDir,
    [string]$FrontendDir,
    [Alias('ReleaseBranch')][string]$IntegrationBranch,
    [string]$BranchPattern = 'feature/<task-id>-<short-name>',
    [string]$BackendPorts,
    [string]$FrontendPorts,
    [string]$MigrationsDir,
    [string]$NextMigration,
    [string]$Command = 'init-agent-work.ps1',
    [switch]$FirstTask,      # write .agent-work/tasks/<yyyy-mm>/<mm-dd>/T-001.md for the setup itself
    [switch]$WithLayout,     # add the "Repository Layout" section to CLAUDE.md
    [switch]$WithTrdSkills,  # copy the TRD skills (developer-mcp, save-trds-to-tasks, trd-flow, task-status) and weadp-help into the target
    [switch]$NoGitignore,    # do not add .agent-work/ to the target's .gitignore
    [switch]$DryRun          # show what would happen, write nothing
)

$ErrorActionPreference = 'Stop'
$Utf8 = New-Object System.Text.UTF8Encoding($false)
$Templates = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../templates'))
$SkillsDir = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
$Target = [IO.Path]::GetFullPath($Target)
$created = New-Object System.Collections.Generic.List[string]
$skipped = New-Object System.Collections.Generic.List[string]
$problems = New-Object System.Collections.Generic.List[string]

if (-not (Test-Path (Join-Path $Templates 'agents/backend.md'))) { throw "Templates not found in $Templates" }
if (-not (Test-Path $Target -PathType Container)) { throw "Target folder does not exist: $Target" }

function Get-RelDir([string]$full) {
    # the target itself -> "./", child -> "name/", sibling -> "../name/"
    if ($full -eq $Target) { return './' }
    $parent = Split-Path $full -Parent
    $name = Split-Path $full -Leaf
    if ($parent -eq $Target) { return "$name/" }
    if ($parent -eq (Split-Path $Target -Parent)) { return "../$name/" }
    return ($full -replace '\\', '/') + '/'
}

function Find-AppDir([string[]]$markers, [string]$hint) {
    # Children of the target: any folder with a marker file.
    # Siblings (the parent often holds unrelated projects): only folders whose name contains the project name.
    $roots = @($Target)
    $up = Split-Path $Target -Parent
    if ($up) { $roots += $up }
    foreach ($root in $roots) {
        $isParent = ($root -ne $Target)
        $dirs = Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -ne $Target -and -not $_.Name.StartsWith('.') } |
            Where-Object { -not $isParent -or $_.Name -like "*$($Project.ToLower())*" }
        $hits = @($dirs | Where-Object { $d = $_.FullName; @($markers | Where-Object { Test-Path (Join-Path $d $_) }).Count -gt 0 })
        if ($hits.Count -eq 0) { continue }
        $best = @($hits | Where-Object { $_.Name -like "*$hint*" })
        if ($best.Count -gt 0) { return $best[0].FullName }
        return $hits[0].FullName
    }
    # the project root itself is the app (single-repo project)
    if (@($markers | Where-Object { Test-Path (Join-Path $Target $_) }).Count -gt 0) { return $Target }
    return $null
}

function Resolve-Full([string]$rel) {
    if (-not $rel) { return $null }
    $p = Join-Path $Target ($rel.TrimEnd('/', '\'))
    if (Test-Path $p -PathType Container) { return [IO.Path]::GetFullPath($p) }
    return $null
}

# ---------- detection ----------
$lower = $Project.ToLower()
if (-not $BackendDir) {
    $f = Find-AppDir @('settings.gradle', 'settings.gradle.kts', 'build.gradle', 'build.gradle.kts', 'pom.xml') 'backend'
    if ($f) { $BackendDir = Get-RelDir $f } else { $BackendDir = "$lower-backend/" }
}
if (-not $FrontendDir) {
    $f = Find-AppDir @('pnpm-workspace.yaml', 'turbo.json', 'next.config.js', 'next.config.mjs', 'next.config.ts', 'vite.config.ts', 'vite.config.js') 'frontend'
    if ($f) { $FrontendDir = Get-RelDir $f } else { $FrontendDir = "$lower-frontend/" }
}
$backendFull = Resolve-Full $BackendDir
$frontendFull = Resolve-Full $FrontendDir

function Invoke-GitLines([string]$repo, [string[]]$gitArgs) {
    # Windows PowerShell 5.1 turns a native command's stderr into a terminating error under 'Stop': relax it here.
    $eap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { return @(& git -C $repo @gitArgs 2>$null) }
    catch { return @() }
    finally { $ErrorActionPreference = $eap }
}

if (-not $IntegrationBranch) {
    $IntegrationBranch = 'TBD'
    if (Get-Command git -ErrorAction SilentlyContinue) {
        foreach ($repo in @($backendFull, $frontendFull, $Target)) {
            if (-not $repo -or -not (Test-Path (Join-Path $repo '.git'))) { continue }
            # local branches and the remote's (a fresh clone often has only origin/main)
            $local = Invoke-GitLines $repo @('for-each-ref', '--format=%(refname:short)', 'refs/heads')
            $remote = @(Invoke-GitLines $repo @('for-each-ref', '--format=%(refname:short)', 'refs/remotes/origin') |
                ForEach-Object { $_ -replace '^origin/', '' })
            $all = @($local) + @($remote)
            # Only the usual names. A repo without them (e.g. a release branch as the remote default) stays TBD:
            # a wrong guess here would send merges to the wrong branch.
            foreach ($b in @('develop', 'main', 'master')) { if ($all -contains $b) { $IntegrationBranch = $b; break } }
            if ($IntegrationBranch -ne 'TBD') { break }
        }
    }
}

function Get-ModuleDirs([string]$root) {
    # the root itself (single-module) plus its direct children (multi-module)
    if (-not $root) { return @() }
    $list = @(Get-Item -LiteralPath $root)
    $list += @(Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue | Where-Object { -not $_.Name.StartsWith('.') })
    return $list
}

function Get-SpringPort([string]$resources) {
    # the server.port, 'default' when an application file exists without one, or $null when there is none
    $found = $false
    foreach ($n in @('application.yml', 'application.yaml')) {
        $yml = Join-Path $resources $n
        if (-not (Test-Path $yml)) { continue }
        $found = $true
        $lines = [IO.File]::ReadAllLines($yml)
        # server.port only: the first "port:" indented under the top-level "server:" key
        # (other blocks such as redis or rabbitmq also have a "port:")
        $inServer = $false
        foreach ($line in $lines) {
            if ($line -match '^server:\s*$') { $inServer = $true; continue }
            if ($inServer -and $line -match '^\S') { $inServer = $false }
            if ($inServer -and $line -match '^\s+port:\s*(?:\$\{[A-Za-z_]+:)?(\d{2,5})') { return $Matches[1] }
            if ($line -match '^server\.port:\s*(?:\$\{[A-Za-z_]+:)?(\d{2,5})') { return $Matches[1] }
        }
    }
    $props = Join-Path $resources 'application.properties'
    if (Test-Path $props) {
        $found = $true
        foreach ($line in [IO.File]::ReadAllLines($props)) {
            if ($line -match '^\s*server\.port\s*[=:]\s*(?:\$\{[A-Za-z_]+:)?(\d{2,5})') { return $Matches[1] }
        }
    }
    if ($found) { return 'default' }
    return $null
}

if (-not $BackendPorts) {
    $BackendPorts = 'TBD'
    $ports = @()
    foreach ($d in (Get-ModuleDirs $backendFull)) {
        $port = Get-SpringPort (Join-Path $d.FullName 'src/main/resources')
        if ($port -eq 'default') { $ports += "$($d.Name) :8080 (Spring default, no server.port)" }
        elseif ($port) { $ports += "$($d.Name) :$port" }
    }
    if ($ports.Count -gt 0) { $BackendPorts = $ports -join ', ' }
}

if (-not $FrontendPorts) {
    $FrontendPorts = 'TBD'
    if ($frontendFull) {
        $apps = @()
        if (Test-Path (Join-Path $frontendFull 'apps')) { $apps = @(Get-ChildItem -LiteralPath (Join-Path $frontendFull 'apps') -Directory) }
        if ($apps.Count -eq 0) { $apps = @(Get-Item -LiteralPath $frontendFull) }   # single app at the root
        $ports = @()
        foreach ($a in $apps) {
            $pkg = Join-Path $a.FullName 'package.json'
            if (-not (Test-Path $pkg)) { continue }
            $m = Select-String -LiteralPath $pkg -Pattern '"dev"\s*:\s*"([^"]*)"' | Select-Object -First 1
            if (-not $m) { continue }
            $dev = $m.Matches[0].Groups[1].Value
            if ($dev -match '(?:-p|--port)[ =](\d{2,5})' -or $dev -match '\bPORT=(\d{2,5})') { $ports += "$($a.Name) :$($Matches[1])" }
            elseif ($dev -match '\bnext\b') { $ports += "$($a.Name) :3000 (Next.js default)" }
            elseif ($dev -match '\bvite\b') { $ports += "$($a.Name) :5173 (Vite default)" }
        }
        if ($ports.Count -gt 0) { $FrontendPorts = $ports -join ', ' }
    }
}

if (-not $MigrationsDir) {
    $MigrationsDir = 'TBD'
    $mig = $null
    foreach ($d in (Get-ModuleDirs $backendFull)) {
        $p = Join-Path $d.FullName 'src/main/resources/db/migration'
        if (Test-Path $p) { $mig = [IO.Path]::GetFullPath($p); break }
    }
    if ($mig) {
        $rel = $mig.Substring($backendFull.TrimEnd('\', '/').Length).TrimStart('\', '/').Replace('\', '/')
        $prefix = $BackendDir
        if ($prefix -eq './') { $prefix = '' }
        $MigrationsDir = '`' + $prefix + $rel + '/`'
        if (-not $NextMigration) {
            $nums = @(Get-ChildItem -LiteralPath $mig -Filter 'V*__*.sql' | ForEach-Object {
                if ($_.Name -match '^V(\d+)__') { [int]$Matches[1] } })
            if ($nums.Count -gt 0) { $NextMigration = 'V' + (($nums | Measure-Object -Maximum).Maximum + 1) }
        }
    }
}
if (-not $NextMigration) { $NextMigration = 'TBD' }

$now = Get-Date
$values = @{
    PROJECT = $Project; REPO_NAME = (Split-Path $Target -Leaf); DATE = $now.ToString('yyyy-MM-dd'); MMDD = $now.ToString('MM-dd')
    BACKEND_DIR = $BackendDir; FRONTEND_DIR = $FrontendDir; RELEASE_BRANCH = $IntegrationBranch
    BRANCH_PATTERN = $BranchPattern; BACKEND_PORTS = $BackendPorts; FRONTEND_PORTS = $FrontendPorts
    MIGRATIONS_DIR = $MigrationsDir; NEXT_MIGRATION = $NextMigration; COMMAND = $Command
}

function Expand-Template([string]$text, [hashtable]$vals) {
    return [regex]::Replace($text, '\{\{([A-Z0-9_]+)\}\}', {
        param($m)
        $k = $m.Groups[1].Value
        if ($vals.ContainsKey($k)) { return [string]$vals[$k] }
        return $m.Value
    })
}

function Write-KitFile([string]$rel, [string]$content) {
    $dest = Join-Path $Target $rel
    if (Test-Path $dest) { $skipped.Add($rel); return $false }
    $left = [regex]::Matches($content, '\{\{[A-Z0-9_]+\}\}') | ForEach-Object { $_.Value } | Select-Object -Unique
    if ($left) { $problems.Add("$rel has unreplaced placeholders: $($left -join ', ')") }
    if (-not $DryRun) {
        $dir = Split-Path $dest -Parent
        if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        [IO.File]::WriteAllText($dest, $content, $Utf8)
    }
    $created.Add($rel)
    return $true
}

function Copy-Template([string]$src, [string]$rel) {
    $text = [IO.File]::ReadAllText((Join-Path $Templates $src), $Utf8)
    return (Write-KitFile $rel (Expand-Template $text $values))
}

# ---------- write the kit ----------
foreach ($n in @('backend', 'frontend', 'testing', 'reviewer')) { [void](Copy-Template "agents/$n.md" ".claude/agents/$n.md") }
foreach ($n in @('TEAM-PLAYBOOK', 'VERIFICATION-POLICY', 'MASTER-TASKS')) { [void](Copy-Template "agent-work/$n.md" ".agent-work/$n.md") }
[void](Copy-Template 'agent-work/tasks/README.md' '.agent-work/tasks/README.md')
[void](Write-KitFile '.agent-work/log/.gitkeep' '')

$dayRel = '.agent-work/tasks/' + $now.ToString('yyyy-MM') + '/' + $now.ToString('MM-dd')
if (-not $DryRun) { New-Item -ItemType Directory -Path (Join-Path $Target $dayRel) -Force | Out-Null }

if ($WithTrdSkills) {
    foreach ($s in @('developer-mcp', 'save-trds-to-tasks', 'trd-flow', 'task-status', 'weadp-help')) {
        $src = Join-Path $SkillsDir $s
        $dst = Join-Path $Target ".claude/skills/$s"
        if (-not (Test-Path $src)) { $problems.Add("skill $s not found next to init-agents-work"); continue }
        if ((Test-Path $dst) -or ([IO.Path]::GetFullPath($dst) -eq $src)) { $skipped.Add(".claude/skills/$s/"); continue }
        if (-not $DryRun) { Copy-Item -LiteralPath $src -Destination $dst -Recurse }
        $created.Add(".claude/skills/$s/")
    }
}

# CLAUDE.md: create, or append the sections whose heading is missing
$claudeRel = 'CLAUDE.md'
$claudePath = Join-Path $Target $claudeRel
$sections = @()
if ($WithLayout) { $sections += , @('## Repository Layout', 'CLAUDE-layout.md') }
$sections += , @('## Agent team', 'CLAUDE-agent-team.md')
$existing = ''
if (Test-Path $claudePath) { $existing = [IO.File]::ReadAllText($claudePath, $Utf8) }
$add = ''
foreach ($sec in $sections) {
    if ($existing -match ('(?m)^' + [regex]::Escape($sec[0]) + '\s*$')) { $skipped.Add("CLAUDE.md section '$($sec[0])'"); continue }
    $add += "`n" + (Expand-Template ([IO.File]::ReadAllText((Join-Path $Templates $sec[1]), $Utf8)) $values)
    $created.Add("CLAUDE.md section '$($sec[0])'")
}
if ($add -and -not $DryRun) {
    if ($existing) { [IO.File]::WriteAllText($claudePath, $existing.TrimEnd() + "`n" + $add, $Utf8) }
    else { [IO.File]::WriteAllText($claudePath, "# CLAUDE.md`n" + $add, $Utf8) }
}

# .gitignore: keep .agent-work/ local (team decision)
if (-not $NoGitignore -and (Test-Path (Join-Path $Target '.git'))) {
    $gi = Join-Path $Target '.gitignore'
    $giText = ''
    if (Test-Path $gi) { $giText = [IO.File]::ReadAllText($gi, $Utf8) }
    if ($giText -notmatch '(?m)^/?\.agent-work/?\s*$') {
        if (-not $DryRun) {
            $sep = ''
            if ($giText) {
                $sep = "`n"
                if (-not $giText.EndsWith("`n")) { $sep = "`n`n" }
            }
            [IO.File]::WriteAllText($gi, $giText + $sep + "# agent team working files (local)`n.agent-work/`n", $Utf8)
        }
        $created.Add('.gitignore entry .agent-work/')
    }
}

# ---------- first task record ----------
if ($FirstTask) {
    $t1Rel = "$dayRel/T-001.md"
    if (Test-Path (Join-Path $Target $t1Rel)) {
        $skipped.Add($t1Rel)
    }
    else {
        $agentsOk = @('backend', 'frontend', 'testing', 'reviewer' | Where-Object {
            $DryRun -or (Test-Path (Join-Path $Target ".claude/agents/$_.md")) }).Count -eq 4
        $awOk = @('TEAM-PLAYBOOK', 'VERIFICATION-POLICY', 'MASTER-TASKS', 'tasks/README' | Where-Object {
            $DryRun -or (Test-Path (Join-Path $Target ".agent-work/$_.md")) }).Count -eq 4
        $pf = { param($ok) if ($ok) { 'PASS' } else { 'FAIL' } }
        $report = "Created:`n" + (($created | ForEach-Object { "- $_" }) -join "`n")
        if ($skipped.Count -gt 0) { $report += "`n`nSkipped (already existed):`n" + (($skipped | ForEach-Object { "- $_" }) -join "`n") }
        $tv = $values.Clone()
        $tv.AC1 = & $pf $agentsOk; $tv.AC2 = & $pf $awOk; $tv.AC3 = & $pf ($problems.Count -eq 0); $tv.AC4 = 'PASS'
        $tv.SETUP_REPORT = $report
        $text = [IO.File]::ReadAllText((Join-Path $Templates 'T-001.md'), $Utf8)
        if (Write-KitFile $t1Rel (Expand-Template $text $tv)) {
            $id = $now.ToString('MM-dd') + '/T-001'
            $link = $now.ToString('yyyy-MM') + '/' + $now.ToString('MM-dd') + '/T-001.md'
            $title = "Set up the $Project agent team"
            $dash = [string][char]0x2014   # the empty-row marker in the templates (kept ASCII-safe for PowerShell 5.1)
            $edits = @(
                @('.agent-work/tasks/README.md', '## Index', "| $dash | | | | |", "| $($values.DATE) | [$id]($link) | $title | LOW | Done (local) |"),
                @('.agent-work/MASTER-TASKS.md', '## Done', "| $dash | | | |", "| $id | $title | not committed | no |")
            )
            foreach ($e in $edits) {
                $p = Join-Path $Target $e[0]
                if ($DryRun -or -not (Test-Path $p)) { continue }
                $s = [IO.File]::ReadAllText($p, $Utf8)
                $h = $s.IndexOf($e[1])
                $i = -1
                if ($h -ge 0) { $i = $s.IndexOf($e[2], $h) }
                if ($i -ge 0) { $s = $s.Substring(0, $i) + $e[3] + $s.Substring($i + $e[2].Length) }
                else { $s = $s.TrimEnd() + "`n" + $e[3] + "`n" }
                [IO.File]::WriteAllText($p, $s, $Utf8)
            }
        }
    }
}

# ---------- report ----------
$mode = ''
if ($DryRun) { $mode = ' (dry run: nothing written)' }
Write-Host "Agent team kit for $Project in $Target$mode"
Write-Host ''
Write-Host 'Constants:'
foreach ($k in @('BACKEND_DIR', 'FRONTEND_DIR', 'RELEASE_BRANCH', 'BRANCH_PATTERN', 'BACKEND_PORTS', 'FRONTEND_PORTS', 'MIGRATIONS_DIR', 'NEXT_MIGRATION')) {
    Write-Host ("  {0,-19} {1}" -f $k, $values[$k])
}
if (-not $backendFull) { Write-Host "  (backend folder $BackendDir not found)" }
if (-not $frontendFull) { Write-Host "  (frontend folder $FrontendDir not found)" }
Write-Host ''
Write-Host "Created ($($created.Count)):"
$created | ForEach-Object { Write-Host "  + $_" }
Write-Host "Skipped, already there ($($skipped.Count)):"
$skipped | ForEach-Object { Write-Host "  = $_" }
if ($problems.Count -gt 0) {
    Write-Host 'Problems:'
    $problems | ForEach-Object { Write-Host "  ! $_" }
    exit 1
}
$tbd = @($values.Keys | Where-Object { $values[$_] -eq 'TBD' } | Sort-Object)
if ($tbd.Count -gt 0) { Write-Host ''; Write-Host "Still TBD (fill in .agent-work/TEAM-PLAYBOOK.md section 0): $($tbd -join ', ')" }
exit 0
