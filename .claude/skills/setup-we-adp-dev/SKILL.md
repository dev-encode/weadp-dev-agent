---
name: setup-we-adp-dev
description: One-shot, no-questions setup of the WeADP team root, laid out like the WeUMS project - .claude/agents, the TRD skills, .agent-work (playbook, verification policy, board, task records with today's folder and a first task), and a root CLAUDE.md with the repository layout and agent team. Use when the user types /setup-we-adp-dev. Never overwrites existing files.
argument-hint: "[project name, default WeADP] [backend folder] [frontend folder]"
disable-model-invocation: true
---

# setup-we-adp-dev

Automatic setup of the team root, in the same shape as the WeUMS root: one root that holds the agent team
(`.claude/agents/`, `.claude/skills/`, `.agent-work/`, `CLAUDE.md`) next to two app folders (backend and frontend).
It runs on the current working directory, which is the team root.

**It asks no questions.** Everything is done by the kit script of the sibling skill `init-agents-work`:
`../init-agents-work/scripts/init-agent-work.ps1`, relative to this file (call it `$SCRIPT`). If it is missing,
stop and say so. (Use `/init-agents-work` for the interactive version.)

## Steps

1. **Run** the script once, from the team root, passing any arguments the user gave (`-Project`, `-BackendDir`,
   `-FrontendDir`; defaults are `WeADP`, then detected folders, else `weadp-backend/` and `weadp-frontend/`):
   ```
   pwsh -NoProfile -File "$SCRIPT" -FirstTask -WithLayout -WithTrdSkills -Command "/setup-we-adp-dev"
   ```
   - **Windows** without `pwsh`: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$SCRIPT" ...` (same switches).
   - **macOS / Linux:** `sh "<same folder>/init-agent-work.sh" -FirstTask -WithLayout -WithTrdSkills -Command "/setup-we-adp-dev"`.
     It needs PowerShell 7; exit code 127 means it is not installed: tell the user `brew install --cask powershell`
     (macOS) and stop.

   It writes, skipping anything that exists:
   - `.claude/agents/` — `backend`, `frontend`, `testing`, `reviewer`;
   - `.claude/skills/developer-mcp/`, `save-trds-to-tasks/`, `trd-flow/`, `task-status/`, `weadp-help/` — the TRD skills;
   - `.agent-work/` — playbook (constants filled from detection), verification policy, board, `tasks/README.md`,
     `log/`, today's folder `tasks/<yyyy-mm>/<mm-dd>/` with `T-001.md` recording this setup (also added to the task
     index and the board's Done table);
   - `CLAUDE.md` — the "Repository Layout" and "Agent team" sections (created, or appended if missing);
   - `.gitignore` — `.agent-work/` (the team keeps it local).

   Detection: app folders (child or sibling with `settings.gradle` / `pnpm-workspace.yaml`), release branch
   (`develop`, `main` or `master`, local or on origin), backend ports (`server.port`, else Spring's 8080), frontend ports (`-p` in each
   app's `dev` script), migrations folder and next `V<n>`. Not found -> `TBD`.

2. **Report** from the script's output, short: files created and skipped, the constants, app folders found or
   missing, and the `TBD`s left. Exit code 1 means a placeholder was left unreplaced: show the lines and stop.
   Next steps for the user:
   - fill the `TBD` constants in `.agent-work/TEAM-PLAYBOOK.md` §0,
   - have `testing` check the commands in `.agent-work/VERIFICATION-POLICY.md`,
   - review and commit `.claude/` and `CLAUDE.md` (the skill does not commit; `.agent-work/` stays local),
   - set the base branch with `/trd-flow base`; `/weadp-help` shows every skill and what to do next.

## The process the structure gives you (as in WeUMS)

- The main session is the Manager (MG): it takes the request, sets the risk (LOW, MEDIUM, HIGH), opens the task
  record `tasks/<yyyy-mm>/<mm-dd>/T-nnn.md` (numbers restart each day), updates the board, and briefs the members.
- `backend` and `frontend` build in their own app folder on the task's own branch; `testing` verifies; `reviewer`
  reads MEDIUM and HIGH diffs. Nobody but MG commits.
- Flow: fixed -> verified passed -> commit and push the task branch -> (TRD work: mark DONE) -> merge into the
  base branch (skill `trd-flow`; `task-status` shows progress). "list my trd" saves portal TRDs as tasks (skill `save-trds-to-tasks`).

## Rules

- Do not commit, push, build or run tests. Do not touch the app folders.
- Do not edit the templates; to change the kit for every project, edit `init-agents-work/templates/`.
- Never print secret values.
