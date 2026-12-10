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
| `install.ps1`, `install.sh` | One-command install for Windows and macOS/Linux (see Install) |

## Install (each teammate, once)

Needs `git`. Installs the skills into `~/.claude/skills/`, so `/setup-we-adp-dev`, `/init-agents-work`,
`/developer-mcp` and "list my trd" work in every project. Run the same command again to update.

**Windows** (PowerShell):
```powershell
irm https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.ps1 | iex
```

**macOS / Linux**:
```sh
curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh
```

To also set up a project right away, give it the team root:
```powershell
$env:WEADP_TARGET = 'C:\work\team-root'; irm https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.ps1 | iex
```
```sh
curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh -s -- --target ~/work/team-root
```
Setting up a project on macOS/Linux needs PowerShell 7 (`brew install --cask powershell`); installing the skills does
not. Other options: `WEADP_REF` / `--ref` (branch or tag, default `main`), `WEADP_HOME` (where the kit is kept,
default `~/.weadp-dev-agent`). The installer only replaces skill folders it installed itself (they hold a
`.weadp-kit` file) and never overwrites project files. Restart Claude Code afterwards so it loads the skills.

To uninstall: delete the four skill folders from `~/.claude/skills/` and the `~/.weadp-dev-agent` folder.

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
