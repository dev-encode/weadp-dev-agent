<#
.SYNOPSIS
  Git steps of the task workflow, done the same way every time: base branch, task branch, sync, merge, status.

.DESCRIPTION
  Actions (run from the team root, the folder that holds .claude/ and .agent-work/):
    base   [-Name <base> [-From <release> -Create]] [-Repo <dir>]
           Show the base branch, or set it. -Create makes it on origin from origin/<From> (only with the user's OK).
           The base branch is shared with the team in .claude/trd-flow.json.
    start  -Repo <dir> -Branch <task branch>
           Switch to the task's branch: the branch the TRD names as its work record, which already exists (locally
           or on origin). It never creates a task branch: a branch that is not found stops the flow.
    check  -Repo <dir> -Branch <task branch>
           Changes nothing: says whether the task branch would merge into origin/<base> cleanly, and which files
           would conflict.
    sync   -Repo <dir> -Branch <task branch>
           Only on the user's word: merge the latest origin/<base> into the task branch to resolve a conflict there.
           A conflict is aborted and reported.
    merge  -Repo <dir> -Branch <task branch> [-Push] [-Task <id>]
           Merge the pushed task branch into the base branch with --no-ff (and push the base with -Push).
           A conflict is aborted and reported; the tree goes back to the task branch.
    status [-Repo <dir>] [-NoFetch]
           Progress of every task: task records in .agent-work/tasks plus each branch's git state.

  Output lines start with OK:, STOP: or CONFLICT:. Exit codes: 0 ok, 1 stopped (a check failed), 2 conflict,
  3 wrong usage. It never force-pushes, never deletes a branch, never resets work that is not its own. The only
  branch it ever creates is the base branch, and only with -Create.
  Works in Windows PowerShell 5.1 and PowerShell 7+ (Windows, macOS, Linux).
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)][string]$Action,
    [string]$Root = (Get-Location).Path,
    [string]$Repo,
    [string]$Branch,
    [string]$Name,
    [string]$From,
    [string]$Task,
    [switch]$Create,
    [switch]$Push,
    [switch]$NoFetch
)

$ErrorActionPreference = 'Stop'
$Utf8 = New-Object System.Text.UTF8Encoding($false)
$Root = [IO.Path]::GetFullPath($Root)
$ConfigPath = Join-Path $Root '.claude/trd-flow.json'

function Say([string]$kind, [string]$msg) { Write-Output "${kind}: $msg" }
function Stop-Flow([string]$msg) { Say 'STOP' $msg; exit 1 }

function Invoke-Git([string]$dir, [string[]]$gitArgs) {
    # Windows PowerShell 5.1 turns a native command's stderr into an error under 'Stop': relax it for git.
    $eap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        # a blank stderr line becomes an ErrorRecord whose text is the exception type name: keep it blank
        $out = @(& git -C $dir @gitArgs 2>&1 | ForEach-Object { if ($_ -is [System.Management.Automation.ErrorRecord]) { $_.Exception.Message } else { "$_" } })
        $code = $LASTEXITCODE
    }
    finally { $ErrorActionPreference = $eap }
    $text = (@($out | Where-Object { $_ -and $_.Trim() -and $_ -ne 'System.Management.Automation.RemoteException' }) -join "`n").Trim()
    return [pscustomobject]@{ Code = $code; Out = $out; Text = $text }
}
function Git-Ok([string]$dir, [string[]]$gitArgs) { return ((Invoke-Git $dir $gitArgs).Code -eq 0) }
function Git-Line([string]$dir, [string[]]$gitArgs) {
    $r = Invoke-Git $dir $gitArgs
    if ($r.Code -ne 0) { return $null }
    return ($r.Out | Select-Object -First 1)
}

function Read-Config {
    if (-not (Test-Path $ConfigPath)) { return [pscustomobject]@{ baseBranch = ''; releaseBranch = ''; repos = @() } }
    $c = [IO.File]::ReadAllText($ConfigPath, $Utf8) | ConvertFrom-Json
    if (-not $c.repos) { $c | Add-Member -Force -NotePropertyName repos -NotePropertyValue @() }
    return $c
}
function Write-Config($c) {
    $dir = Split-Path $ConfigPath -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
    $obj = [ordered]@{ baseBranch = $c.baseBranch; releaseBranch = $c.releaseBranch; repos = @($c.repos) }
    [IO.File]::WriteAllText($ConfigPath, ((ConvertTo-Json $obj -Depth 3) -replace "`r", '') + "`n", $Utf8)
}

function Resolve-Repo([string]$r) {
    if (-not $r) { return $null }
    $p = $r
    if (-not [IO.Path]::IsPathRooted($p)) { $p = Join-Path $Root $p }
    if (-not (Test-Path (Join-Path $p '.git'))) { Stop-Flow "not a git repository: $r" }
    return [IO.Path]::GetFullPath($p)
}
function Get-RepoKey([string]$full) {
    # how the repo is written in the config: relative to the team root, with '/'
    if ($full.TrimEnd('\', '/') -eq $Root.TrimEnd('\', '/')) { return './' }
    $rootParent = Split-Path $Root -Parent
    if ((Split-Path $full -Parent) -eq $Root) { return (Split-Path $full -Leaf) + '/' }
    if ((Split-Path $full -Parent) -eq $rootParent) { return '../' + (Split-Path $full -Leaf) + '/' }
    return ($full -replace '\\', '/') + '/'
}
function Get-Repos($cfg) {
    if ($Repo) { return @(Resolve-Repo $Repo) }
    $list = @()
    foreach ($r in @($cfg.repos)) { if ($r) { $list += (Resolve-Repo $r) } }
    if ($list.Count -gt 0) { return $list }
    # not configured: the team root if it is a repo, plus child folders that are repos
    if (Test-Path (Join-Path $Root '.git')) { $list += $Root }
    Get-ChildItem -LiteralPath $Root -Directory -ErrorAction SilentlyContinue |
        Where-Object { -not $_.Name.StartsWith('.') -and (Test-Path (Join-Path $_.FullName '.git')) } |
        ForEach-Object { $list += $_.FullName }
    return $list
}

function Require-Base($cfg) {
    if (-not $cfg.baseBranch) { Stop-Flow "no base branch set. Run: task-branch base -Name <base> (skill: /trd-flow base <name>)" }
    return $cfg.baseBranch
}
function Require-Clean([string]$dir) {
    $r = Invoke-Git $dir @('status', '--porcelain', '--untracked-files=no')
    if ($r.Text) { Stop-Flow "uncommitted changes in $(Get-RepoKey $dir):`n$($r.Text)" }
}
function Fetch([string]$dir) {
    $r = Invoke-Git $dir @('fetch', '--quiet', '--prune', 'origin')
    if ($r.Code -ne 0) { Stop-Flow "git fetch failed in $(Get-RepoKey $dir): $($r.Text)" }
}
function Remote-Has([string]$dir, [string]$b) { return (Git-Ok $dir @('rev-parse', '--verify', '--quiet', "refs/remotes/origin/$b")) }
function Local-Has([string]$dir, [string]$b) { return (Git-Ok $dir @('rev-parse', '--verify', '--quiet', "refs/heads/$b")) }
function Current([string]$dir) { return (Git-Line $dir @('branch', '--show-current')) }
function Merge-Preview([string]$dir, [string]$ref, [string]$baseRef) {
    # would <ref> merge into <baseRef>? Changes nothing (git merge-tree, git 2.38+). State: merged, clean, conflict, unknown
    $p = [ordered]@{ State = 'unknown'; Ahead = ''; Files = '' }
    $p.Ahead = Git-Line $dir @('rev-list', '--count', "$baseRef..$ref")
    if (Git-Ok $dir @('merge-base', '--is-ancestor', $ref, $baseRef)) { $p.State = 'merged'; return [pscustomobject]$p }
    $r = Invoke-Git $dir @('merge-tree', '--write-tree', '--name-only', '--no-messages', $baseRef, $ref)
    if ($r.Code -eq 0) { $p.State = 'clean' }
    elseif ($r.Code -eq 1) { $p.State = 'conflict'; $p.Files = (@($r.Out | Select-Object -Skip 1 | Where-Object { $_ }) | Sort-Object -Unique) -join ', ' }
    return [pscustomobject]$p
}

$cfg = Read-Config
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Stop-Flow 'git is not installed' }

switch ($Action) {

    'base' {
        if (-not $Name) {
            if ($cfg.baseBranch) { Say 'OK' "base branch: $($cfg.baseBranch) (release branch: $($cfg.releaseBranch); repos: $(@($cfg.repos) -join ', '))"; exit 0 }
            Stop-Flow 'no base branch set. Run: task-branch base -Name <base> [-From <release> -Create]'
        }
        $repos = @(Get-Repos $cfg)
        if ($repos.Count -eq 0) { Stop-Flow 'no git repository found; pass -Repo <dir>' }
        foreach ($d in $repos) {
            Fetch $d
            if (Remote-Has $d $Name) { Say 'OK' "$(Get-RepoKey $d): origin/$Name exists"; continue }
            if (-not $Create) { Stop-Flow "$(Get-RepoKey $d): origin/$Name does not exist. With the user's OK, create it: task-branch base -Name $Name -From <release branch> -Create" }
            if (-not $From) { Stop-Flow '-Create needs -From <release branch> (e.g. develop or main)' }
            if (-not (Remote-Has $d $From)) { Stop-Flow "$(Get-RepoKey $d): origin/$From does not exist" }
            # create the branch on origin straight from origin/<From>: the working tree is not touched
            $r = Invoke-Git $d @('push', 'origin', "refs/remotes/origin/${From}:refs/heads/$Name")
            if ($r.Code -ne 0) { Stop-Flow "$(Get-RepoKey $d): could not create origin/$Name : $($r.Text)" }
            Fetch $d
            Say 'OK' "$(Get-RepoKey $d): created origin/$Name from origin/$From"
        }
        $cfg.baseBranch = $Name
        if ($From) { $cfg.releaseBranch = $From }
        $cfg.repos = @($repos | ForEach-Object { Get-RepoKey $_ })
        Write-Config $cfg
        Say 'OK' "base branch set to $Name in .claude/trd-flow.json (commit it so the team shares it)"
        exit 0
    }

    'start' {
        if (-not $Repo -or -not $Branch) { Say 'STOP' 'usage: task-branch start -Repo <dir> -Branch <task branch>'; exit 3 }
        $d = Resolve-Repo $Repo
        if (@($cfg.baseBranch, $cfg.releaseBranch, 'main', 'master', 'develop') -contains $Branch) { Stop-Flow "'$Branch' is a shared branch, not a task branch" }
        Require-Clean $d
        Fetch $d
        $loc = Local-Has $d $Branch; $rem = Remote-Has $d $Branch
        if (-not $loc -and -not $rem) {
            Stop-Flow "$Branch is not in $(Get-RepoKey $d), locally or on origin. It is the TRD's work-record branch and must already exist: check the branch name in the TRD (and the repo). Task branches are never created here."
        }
        if ((Current $d) -ne $Branch) {
            if ($loc) { $r = Invoke-Git $d @('switch', '--quiet', $Branch) }
            else { $r = Invoke-Git $d @('switch', '--quiet', '--track', '-c', $Branch, "origin/$Branch") }
            if ($r.Code -ne 0) { Stop-Flow "could not switch to ${Branch}: $($r.Text)" }
        }
        $note = ''
        if ($loc -and $rem) {
            $ahead = Git-Line $d @('rev-list', '--count', "origin/$Branch..$Branch")
            $behind = Git-Line $d @('rev-list', '--count', "$Branch..origin/$Branch")
            if ([int]$behind -gt 0 -and [int]$ahead -eq 0) {
                $r = Invoke-Git $d @('merge', '--ff-only', '--quiet', "origin/$Branch")
                if ($r.Code -ne 0) { Stop-Flow "could not fast-forward $Branch to origin/${Branch}: $($r.Text)" }
                $note = " (fast-forwarded $behind commit(s) from origin)"
            }
            elseif ([int]$behind -gt 0) { Stop-Flow "$Branch and origin/$Branch have both moved ($ahead local / $behind remote commits). Tell the user; do not work on it until that is settled." }
        }
        $src = 'local'; if (-not $loc) { $src = "origin/$Branch" }
        Say 'OK' "on $Branch ($src) @ $(Git-Line $d @('rev-parse', '--short', 'HEAD'))$note"
        exit 0
    }

    'check' {
        if (-not $Repo -or -not $Branch) { Say 'STOP' 'usage: task-branch check -Repo <dir> -Branch <task branch>'; exit 3 }
        $base = Require-Base $cfg
        $d = Resolve-Repo $Repo
        Fetch $d
        if (-not (Remote-Has $d $base)) { Stop-Flow "origin/$base does not exist" }
        $ref = "refs/heads/$Branch"
        if (-not (Local-Has $d $Branch)) { if (Remote-Has $d $Branch) { $ref = "refs/remotes/origin/$Branch" } else { Stop-Flow "$Branch is not in $(Get-RepoKey $d)" } }
        $p = Merge-Preview $d $ref "refs/remotes/origin/$base"
        switch ($p.State) {
            'merged' { Say 'OK' "$Branch is already merged into $base" }
            'clean' { Say 'OK' "$Branch merges cleanly into $base ($($p.Ahead) commit(s) to merge)" }
            'conflict' { Say 'CONFLICT' "$Branch would conflict with $base in: $($p.Files)"; exit 2 }
            default { Say 'OK' "$Branch has $($p.Ahead) commit(s) to merge; conflicts cannot be predicted with this git (needs 2.38+)" }
        }
        exit 0
    }

    'sync' {
        if (-not $Repo -or -not $Branch) { Say 'STOP' 'usage: task-branch sync -Repo <dir> -Branch <task branch>'; exit 3 }
        $base = Require-Base $cfg
        $d = Resolve-Repo $Repo
        if ((Current $d) -ne $Branch) { Stop-Flow "$(Get-RepoKey $d) is on '$(Current $d)', not on $Branch" }
        Require-Clean $d
        Fetch $d
        if (-not (Remote-Has $d $base)) { Stop-Flow "origin/$base does not exist" }
        if (Git-Ok $d @('merge-base', '--is-ancestor', "origin/$base", 'HEAD')) { Say 'OK' "$Branch already has the latest $base"; exit 0 }
        $r = Invoke-Git $d @('merge', '--no-edit', "origin/$base")
        if ($r.Code -ne 0) {
            $files = @((Invoke-Git $d @('diff', '--name-only', '--diff-filter=U')).Out | Where-Object { $_ }) -join ', '
            if (Git-Ok $d @('rev-parse', '--verify', '--quiet', 'MERGE_HEAD')) { [void](Invoke-Git $d @('merge', '--abort')) }
            if (-not $files) { Stop-Flow "git merge failed (not a conflict): $($r.Text)" }
            Say 'CONFLICT' "merging the latest $base into $Branch conflicts in: $files. Merge aborted, nothing changed."
            exit 2
        }
        Say 'OK' "merged the latest origin/$base into $Branch (re-run the targeted checks)"
        exit 0
    }

    'merge' {
        if (-not $Repo -or -not $Branch) { Say 'STOP' 'usage: task-branch merge -Repo <dir> -Branch <task branch> [-Push]'; exit 3 }
        $base = Require-Base $cfg
        $d = Resolve-Repo $Repo
        Require-Clean $d
        Fetch $d
        if (-not (Remote-Has $d $base)) { Stop-Flow "origin/$base does not exist" }
        if (-not (Local-Has $d $Branch)) { Stop-Flow "no local branch $Branch" }
        if (-not (Remote-Has $d $Branch)) { Stop-Flow "$Branch is not pushed. Push it first: git push -u origin $Branch" }
        $local = Git-Line $d @('rev-parse', $Branch); $remote = Git-Line $d @('rev-parse', "origin/$Branch")
        if ($local -ne $remote) { Stop-Flow "$Branch and origin/$Branch differ. Push the task branch first." }
        if (Git-Ok $d @('merge-base', '--is-ancestor', $Branch, "origin/$base")) { Say 'OK' "$Branch is already merged into $base"; exit 0 }

        # bring the local base to origin/<base>, then merge
        if (Local-Has $d $base) {
            $r = Invoke-Git $d @('switch', '--quiet', $base)
            if ($r.Code -ne 0) { Stop-Flow "could not switch to ${base}: $($r.Text)" }
            $r = Invoke-Git $d @('merge', '--ff-only', '--quiet', "origin/$base")
            if ($r.Code -ne 0) {
                [void](Invoke-Git $d @('switch', '--quiet', $Branch))
                Stop-Flow "local $base has commits that are not on origin/$base. Nobody works on the base branch: check it by hand."
            }
        }
        else {
            $r = Invoke-Git $d @('switch', '--quiet', '--track', '-c', $base, "origin/$base")
            if ($r.Code -ne 0) { Stop-Flow "could not create local ${base}: $($r.Text)" }
        }
        $label = $Branch
        if ($Task) { $label = "$Task ($Branch)" }
        $r = Invoke-Git $d @('merge', '--no-ff', '--no-edit', '-m', "Merge $label into $base", $Branch)
        if ($r.Code -ne 0) {
            $files = @((Invoke-Git $d @('diff', '--name-only', '--diff-filter=U')).Out | Where-Object { $_ }) -join ', '
            if (Git-Ok $d @('rev-parse', '--verify', '--quiet', 'MERGE_HEAD')) { [void](Invoke-Git $d @('merge', '--abort')) }
            [void](Invoke-Git $d @('switch', '--quiet', $Branch))
            if (-not $files) { Stop-Flow "git merge failed (not a conflict), back on ${Branch}: $($r.Text)" }
            Say 'CONFLICT' "merging $Branch into $base conflicts in: $files. Merge aborted; back on $Branch, nothing changed. Tell the user: resolving it needs their call (with their OK: sync, fix, verify, push, merge again)."
            exit 2
        }
        $merge = Git-Line $d @('rev-parse', '--short', 'HEAD')
        if ($Push) {
            $r = Invoke-Git $d @('push', 'origin', $base)
            if ($r.Code -ne 0) {
                # someone pushed to the base meanwhile: undo only our own merge commit, keep everything else
                [void](Invoke-Git $d @('reset', '--keep', 'HEAD~1'))
                [void](Invoke-Git $d @('switch', '--quiet', $Branch))
                Stop-Flow "push of $base was rejected (it moved on origin). The local merge was undone; run merge again."
            }
            Say 'OK' "merged $Branch into $base ($merge) and pushed origin/$base"
        }
        else { Say 'OK' "merged $Branch into $base ($merge), not pushed (use -Push)" }
        exit 0
    }

    'status' {
        $base = $cfg.baseBranch
        $repos = @(Get-Repos $cfg)
        if (-not $NoFetch) { foreach ($d in $repos) { [void](Invoke-Git $d @('fetch', '--quiet', '--prune', 'origin')) } }

        # task records
        $records = @()
        $tasksDir = Join-Path $Root '.agent-work/tasks'
        if (Test-Path $tasksDir) {
            foreach ($f in Get-ChildItem -LiteralPath $tasksDir -Recurse -File -Filter 'T-*.md' | Sort-Object FullName) {
                $lines = [IO.File]::ReadAllLines($f.FullName, $Utf8)
                $fields = @{}
                foreach ($l in $lines) {
                    if ($l -match '^\|\s*([^|]+?)\s*\|\s*(.*?)\s*\|\s*$' -and $Matches[1] -notmatch '^(Field|-+|AC|When)$') {
                        if (-not $fields.ContainsKey($Matches[1])) { $fields[$Matches[1]] = $Matches[2] }
                    }
                }
                $title = ($lines | Where-Object { $_ -match '^# ' } | Select-Object -First 1) -replace '^#\s*', ''
                $trd = ''
                if ($title -match '(TRD-[A-Za-z0-9-]+)') { $trd = $Matches[1] }
                $short = ($title -split '\s+[\u00B7\u2014]\s+')[-1]   # text after the last middle dot or em dash separator
                $id = (Split-Path (Split-Path $f.FullName -Parent) -Leaf) + '/' + [IO.Path]::GetFileNameWithoutExtension($f.Name)
                $records += [pscustomobject]@{
                    Id = $id; Trd = $trd; Title = $short; Stage = [string]$fields['Stage']; Risk = (([string]$fields['Risk']) -split '\s')[0]
                    Branch = (([string]$fields['Branch (work record)']) -replace '`', '').Trim(); RepoHint = (([string]$fields['Repo and folder']) -replace '`', '').Trim()
                }
            }
        }

        function Git-State([string]$b) {
            if (-not $b -or $b -match '^(TBD|none|-|\u2014)') { return $null }
            foreach ($d in $repos) {
                $loc = Local-Has $d $b; $rem = Remote-Has $d $b
                if (-not $loc -and -not $rem) { continue }
                $ref = "refs/remotes/origin/$b"; if ($loc) { $ref = "refs/heads/$b" }
                $s = [ordered]@{ Repo = (Get-RepoKey $d); Local = $loc; Pushed = $false; Ahead = ''; Merge = ''; Files = ''; BehindOrigin = $false; Merged = $false; Last = ''; Current = ((Current $d) -eq $b) }
                if ($loc -and $rem) {
                    $s.Pushed = ((Git-Line $d @('rev-parse', $ref)) -eq (Git-Line $d @('rev-parse', "refs/remotes/origin/$b")))
                    if (-not $s.Pushed -and (Git-Ok $d @('merge-base', '--is-ancestor', $ref, "refs/remotes/origin/$b"))) { $s.Pushed = $true; $s.BehindOrigin = $true }
                }
                elseif ($rem) { $s.Pushed = $true }
                if ($base -and (Remote-Has $d $base)) {
                    $p = Merge-Preview $d $ref "refs/remotes/origin/$base"
                    $s.Ahead = $p.Ahead; $s.Merge = $p.State; $s.Files = $p.Files; $s.Merged = ($p.State -eq 'merged')
                }
                $s.Last = Git-Line $d @('log', '-1', '--format=%cr', $ref)
                return [pscustomobject]$s
            }
            return 'missing'
        }

        $baseText = 'not set'
        if ($base) { $baseText = "$base (release: $($cfg.releaseBranch))" }
        Write-Output "Base branch: $baseText"
        Write-Output "Repos: $(@($repos | ForEach-Object { Get-RepoKey $_ }) -join ', ')"
        Write-Output ''
        Write-Output '| Task | TRD | Title | Stage | Risk | Branch | Git | Next |'
        Write-Output '|---|---|---|---|---|---|---|---|'
        $known = @{}
        foreach ($t in $records) {
            if ($t.Branch) { $known[$t.Branch] = $true }
            $g = Git-State $t.Branch
            $stage = $t.Stage; if (-not $stage) { $stage = '-' }
            $git = 'no branch yet'; $next = ''
            if ($g -is [string] -and $g -eq 'missing') { $git = 'branch not found'; if (@('saved', '-') -notcontains $stage) { $next = 'branch missing: check' } else { $next = 'TRD branch not found: check its name' } }
            elseif ($g) {
                $parts = @("$($g.Repo)")
                if ($g.Current) { $parts += 'checked out' }
                if ($g.Merged) { $parts += 'merged into base' }
                else {
                    if ($g.BehindOrigin) { $parts += 'local copy behind origin' } elseif ($g.Pushed) { $parts += 'pushed' } else { $parts += 'not pushed' }
                    if ($g.Ahead -ne '') { $parts += "$($g.Ahead) commit(s) to merge" }
                    if ($g.Merge -eq 'clean') { $parts += 'merges cleanly' }
                    elseif ($g.Merge -eq 'conflict') { $parts += "would conflict in: $($g.Files)" }
                }
                if ($g.Last) { $parts += "last commit $($g.Last)" }
                $git = $parts -join ', '
                if ($g.Merged -and $stage -ne 'merged') { $next = "git says merged; record says $stage" }
                elseif (-not $g.Merged -and $stage -eq 'merged') { $next = 'record says merged; git does not' }
                elseif (-not $g.Pushed -and @('pushed', 'done', 'merged') -contains $stage) { $next = 'record says pushed; local commits not pushed' }
                elseif ($g.Merge -eq 'conflict') { $next = 'would conflict with the base: tell the user' }
            }
            if (-not $next) {
                $next = switch ($stage) {
                    'saved' { 'start it (needs the user''s OK)' } 'started' { 'brief the builder' } 'implementing' { 'wait for the builder' }
                    'verifying' { 'wait for testing / reviewer' } 'verified' { 'commit and push' } 'pushed' { 'mark DONE on the portal' }
                    'done' { 'merge into base' } 'merged' { '-' } 'blocked' { 'see the record' } default { '' }
                }
            }
            $title = $t.Title; if ($title.Length -gt 40) { $title = $title.Substring(0, 39) + '...' }
            $branchText = '-'; if ($t.Branch) { $branchText = $t.Branch }
            Write-Output "| $($t.Id) | $($t.Trd) | $title | $stage | $($t.Risk) | $branchText | $git | $next |"
        }
        # task-looking branches without a record
        $shared = @($base, $cfg.releaseBranch, 'main', 'master', 'develop', 'HEAD') | Where-Object { $_ }
        $orphans = @()
        foreach ($d in $repos) {
            $names = @((Invoke-Git $d @('for-each-ref', '--format=%(refname:short)', 'refs/heads')).Out)
            $names += @((Invoke-Git $d @('for-each-ref', '--format=%(refname:short)', 'refs/remotes/origin')).Out | ForEach-Object { $_ -replace '^origin/', '' })
            foreach ($n in ($names | Sort-Object -Unique)) {
                if ($n -and $n -ne 'origin' -and -not $known.ContainsKey($n) -and $shared -notcontains $n) {
                    if ($base -and (Git-Ok $d @('merge-base', '--is-ancestor', $n, "refs/remotes/origin/$base"))) { continue }
                    $orphans += "$(Get-RepoKey $d) $n"
                }
            }
        }
        if ($records.Count -eq 0) { Write-Output '| (no task records in .agent-work/tasks) | | | | | | | |' }
        if ($orphans.Count -gt 0) {
            Write-Output ''
            Write-Output 'Branches not merged into the base and without a task record:'
            $orphans | Sort-Object -Unique | ForEach-Object { Write-Output "  - $_" }
        }
        exit 0
    }

    default {
        Write-Output 'usage: task-branch <base|start|check|sync|merge|status> [options]   (see the header of this script)'
        exit 3
    }
}
