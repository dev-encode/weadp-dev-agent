# weadp-dev-agent

The WeADP **agent team kit**: sub-agents, skills and the rules the Manager session follows. It is based on the WeUMS
team kit and targets the same stack (Spring Boot / Gradle backend, Next.js / pnpm frontend).

## What is in it

| Path | What |
|---|---|
| `.claude/agents/` | Sub-agents: `backend`, `frontend`, `testing`, `reviewer` |
| `.claude/skills/setup-we-adp-dev/` | `/setup-we-adp-dev`: one-shot, no-questions setup of the WeADP team root |
| `.claude/skills/init-agents-work/` | `/init-agents-work`: interactive setup of the kit in any project; holds the templates |
| `.claude/skills/init-agents-work/scripts/init-agent-work.ps1` | The script both setup skills run; also usable by hand (below) |
| `.claude/skills/save-trds-to-tasks/` | "list my trd": lists the portal TRDs and saves each new one as a task record |
| `.claude/skills/developer-mcp/` | Start, finish and review a TRD with the `developer` MCP server (Manager only) |
| `.agent-work/` | Playbook, verification policy, board (`MASTER-TASKS.md`), task records (`tasks/`) |
| `CLAUDE.md` | Guidance for Claude Code in this repo |
| `install.ps1`, `install.sh` | One-command install into a project's `.claude/`, for Windows and macOS/Linux (see Install) |

## Install

Run the command **in your project folder**. It adds the kit to that folder's `.claude/` and touches nothing else:
`.claude/skills/` (the four skills) and `.claude/agents/` (`backend`, `frontend`, `testing`, `reviewer`).
If `.claude/` already exists, the kit is **added** to it: an existing file is never replaced, nothing is deleted.
Needs `git`.

**Windows** (PowerShell):
```powershell
cd C:\path\to\your-project
irm https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.ps1 | iex
```

**macOS / Linux**:
```sh
cd ~/path/to/your-project
curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh
```

Then restart Claude Code in that folder and run `/setup-we-adp-dev`: it creates `.agent-work/` (kept out of git) and
the `CLAUDE.md` sections. On macOS/Linux that step needs PowerShell 7 (`brew install --cask powershell`). Commit
`.claude/` so the whole team gets the agents and skills with the project.

| Option | Windows (set before the command) | macOS / Linux (`... \| sh -s -- <option>`) |
|---|---|---|
| Install into another folder | `$env:WEADP_TARGET = 'C:\path'` | `--target DIR` |
| Project name in the agent files (default `WeADP`) | `$env:WEADP_PROJECT = 'MyApp'` | `--project NAME` |
| Skills for your user only (`~/.claude/skills`), no project | `$env:WEADP_GLOBAL = '1'` | `--global` |
| Update kit files you have not changed | `$env:WEADP_UPDATE = '1'` | `--update` |
| Kit branch or tag (default `main`) | `$env:WEADP_REF = 'main'` | `--ref REF` |

It refuses to run in your home folder or a drive root. The downloaded kit is kept in `~/.weadp-dev-agent`.

### Update

Run in the same project folder:

```powershell
# Windows
$env:WEADP_UPDATE = '1'; irm https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.ps1 | iex; $env:WEADP_UPDATE = $null
```
```sh
# macOS / Linux
curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh -s -- --update
```

An update replaces a kit file only if you have not changed it: its content must match a version the kit shipped
(checked against the kit's git history, so it also works for projects installed before the update option existed).
A file you edited, or a file of your own, is always kept and listed as "kept as you have it"; to take the kit version
of such a file, delete it and run the command again. Nothing is ever deleted. A normal install (without update)
never replaces anything, and tells you when kit files you have not changed have a newer version.


To uninstall: delete the four kit skill folders and the four agent files from `.claude/`, and `~/.weadp-dev-agent`.

## How the team works

The main session is the Manager (MG). It sets the risk (LOW, MEDIUM, HIGH), opens a task record, briefs the members,
and is the only one who commits. Flow per task: fixed -> verified passed -> commit and push the task branch ->
merge into the integration branch. Full rules: [.agent-work/TEAM-PLAYBOOK.md](.agent-work/TEAM-PLAYBOOK.md) and
[.agent-work/VERIFICATION-POLICY.md](.agent-work/VERIFICATION-POLICY.md).

## Getting started

1. Open this folder in Claude Code, so the agents and skills load.
2. Run `/setup-we-adp-dev` (or `/init-agents-work` for another project). It never overwrites existing files.
   Without Claude, run the script yourself from the team root (add `-DryRun` to preview):
   ```powershell
   # Windows (PowerShell 7, or Windows PowerShell 5.1 with: powershell -ExecutionPolicy Bypass -File ...)
   pwsh -File .claude/skills/init-agents-work/scripts/init-agent-work.ps1 -FirstTask -WithLayout -WithTrdSkills
   ```
   ```sh
   # macOS / Linux (needs PowerShell 7: brew install --cask powershell)
   sh .claude/skills/init-agents-work/scripts/init-agent-work.sh -FirstTask -WithLayout -WithTrdSkills
   ```
   `.agent-work/` is local to each machine, so every teammate runs this once after cloning.
3. Fill the `TBD` constants in `.agent-work/TEAM-PLAYBOOK.md` section 0.
4. Have the `testing` agent check the commands in `.agent-work/VERIFICATION-POLICY.md` against the real modules.
5. With the `developer` MCP server connected, say "list my trd" to save your TRDs as tasks.

## Notes

- `.agent-work/` is listed in `.gitignore` (team decision): the board, task records and playbook stay local to each
  machine, and the script recreates them from `.claude/skills/init-agents-work/templates/`, which is what is shared.
  To change the kit for everyone, edit the templates.
- Never commit `.env*` files or secret values; agents read them by key name only.
