# weadp-dev-agent

The WeADP **agent team kit**: sub-agents, skills and the rules the Manager session follows. It is based on the WeUMS
team kit and targets the same stack (Spring Boot / Gradle backend, Next.js / pnpm frontend).

## Quick start

Open a terminal **in your project folder** and run the command for your system. Needs `git`.

### Install

**Windows** (PowerShell):
```powershell
irm https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.ps1 | iex
```

**macOS / Linux**:
```sh
curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh
```

### Update

**Windows** (PowerShell):
```powershell
$env:WEADP_UPDATE = '1'; irm https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.ps1 | iex; $env:WEADP_UPDATE = $null
```

**macOS / Linux**:
```sh
curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh -s -- --update
```

### Then

1. Restart Claude Code in the project folder, so it loads the agents and skills.
2. Run `/setup-we-adp-dev`: it creates `.agent-work/` (kept out of git) and the `CLAUDE.md` sections.
   On macOS/Linux this step needs PowerShell 7: `brew install --cask powershell`.
3. Fill the `TBD` values in `.agent-work/TEAM-PLAYBOOK.md` section 0.
4. Commit `.claude/` and `CLAUDE.md`, so the whole team gets the agents and skills with the project.
5. Set the base branch every finished task merges into: `/trd-flow base` (use an existing branch, or create one
   from the release branch).
6. With the `developer` MCP server connected, say **list my trd** to save your TRDs as tasks, start one with
   `/trd-flow start <task>`, and ask for **task status** at any time.
7. Lost? `/weadp-help` shows every skill, a normal day's commands, and your project's next step.

## What install and update do

**Install** writes only inside the project's `.claude/` folder:

- `.claude/skills/`: `setup-we-adp-dev`, `init-agents-work`, `save-trds-to-tasks`, `developer-mcp`, `trd-flow`, `task-status`, `weadp-help`
- `.claude/agents/`: `backend`, `frontend`, `testing`, `reviewer` (with the project name filled in)

If `.claude/` already exists, the kit is **added** to it: only missing files are copied, an existing file is never
replaced, and nothing is deleted. Running it again tells you when kit files you have not changed have a newer
version. It refuses to run in your home folder or a drive root.

**Update** also replaces kit files **you have not changed**: a file is replaced only if its content matches a version
the kit shipped (checked against the kit's git history, so it also works for projects installed before the update
option existed). A file you edited, or a file of your own, is always kept and listed as "kept as you have it". To take
the kit version of such a file, delete it and run the update again. Nothing is ever deleted.

The downloaded kit is kept in `~/.weadp-dev-agent`.

### Options

| Option | Windows (set before the command) | macOS / Linux (add after `sh -s --`) |
|---|---|---|
| Update kit files you have not changed | `$env:WEADP_UPDATE = '1'` | `--update` |
| Install into another folder | `$env:WEADP_TARGET = 'C:\path'` | `--target DIR` |
| Project name in the agent files (default `WeADP`) | `$env:WEADP_PROJECT = 'MyApp'` | `--project NAME` |
| Skills for your user only (`~/.claude/skills`), no project | `$env:WEADP_GLOBAL = '1'` | `--global` |
| Kit branch or tag (default `main`) | `$env:WEADP_REF = 'main'` | `--ref REF` |

Example, macOS/Linux, project name `MyApp`:
```sh
curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh -s -- --project MyApp
```
Example, Windows, same:
```powershell
$env:WEADP_PROJECT = 'MyApp'; irm https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.ps1 | iex
```
On Windows an `$env:` value stays set until the PowerShell window is closed; clear it with `$env:WEADP_PROJECT = $null`.

### Uninstall

Delete the seven kit skill folders and the four agent files from `.claude/`, and the `~/.weadp-dev-agent` folder.

## What is in the kit

| Path | What |
|---|---|
| `.claude/agents/` | Sub-agents: `backend`, `frontend`, `testing`, `reviewer` |
| `.claude/skills/setup-we-adp-dev/` | `/setup-we-adp-dev`: one-shot, no-questions setup of `.agent-work/` and `CLAUDE.md` |
| `.claude/skills/init-agents-work/` | `/init-agents-work`: interactive setup (asks only what it cannot detect); holds the templates |
| `.claude/skills/init-agents-work/scripts/` | `init-agent-work.ps1` (+ `.sh` launcher): the script both setup skills run |
| `.claude/skills/save-trds-to-tasks/` | **list my trd**: lists the portal TRDs and saves each new one as a task record |
| `.claude/skills/developer-mcp/` | `/developer-mcp`: start, finish and review a TRD (Manager only) |
| `.claude/skills/trd-flow/` | `/trd-flow`: runs one TRD from start to merge into the base branch; `/trd-flow base` sets the base branch |
| `.claude/skills/trd-flow/scripts/` | `task-branch.ps1` (+ `.sh` launcher): the git steps (start, check, merge, status) |
| `.claude/skills/weadp-help/` | `/weadp-help [topic]`: how to use the kit, and the next step for this project (read-only) |
| `.claude/skills/task-status/` | **task status**: every task's stage, its branch's git state and the next step (read-only) |
| `install.ps1`, `install.sh` | The install and update commands above |

`.agent-work/` (playbook, verification policy, board `MASTER-TASKS.md`, task records) is created in each project by
`/setup-we-adp-dev` and stays local to each machine (it is in `.gitignore`). It is recreated from
`.claude/skills/init-agents-work/templates/`, which is what the team shares: to change the kit for everyone, edit the
templates.

## How the team works

The main session is the Manager (MG). It sets the risk (LOW, MEDIUM, HIGH), opens a task record, briefs the members,
and is the only one who commits. Flow per task: fixed -> verified passed -> commit and push the task branch ->
merge into the base branch.

**Branches.** Each TRD names its own branch (its work record); it already exists, and the flow checks it out and
works on it, never creating a task branch. Every finished task merges into one **base branch** (an existing branch,
or one created from the release branch when you ask), set once with `/trd-flow base` and shared in
`.claude/trd-flow.json`. Merging the base into the release branch is always your call.

```
list my trd  ->  /trd-flow start <task>  ->  implement  ->  verify  ->  commit + push the TRD branch
             ->  mark the TRD DONE  ->  merge into the base branch (pushed)        task status: any time
```

Full rules: `.agent-work/TEAM-PLAYBOOK.md` and
`.agent-work/VERIFICATION-POLICY.md` in your project after setup.

## Set up without Claude Code

The setup script can run by hand from the project folder (add `-DryRun` to preview):
```powershell
# Windows (PowerShell 7, or Windows PowerShell 5.1: powershell -ExecutionPolicy Bypass -File ...)
pwsh -File .claude/skills/init-agents-work/scripts/init-agent-work.ps1 -FirstTask -WithLayout
```
```sh
# macOS / Linux (needs PowerShell 7)
sh .claude/skills/init-agents-work/scripts/init-agent-work.sh -FirstTask -WithLayout
```
`.agent-work/` is local to each machine, so every teammate runs this (or `/setup-we-adp-dev`) once after cloning.

## Notes

- Never commit `.env*` files or secret values; agents read them by key name only.
