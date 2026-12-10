# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

`weadp-dev-agent` holds the WeADP **agent team kit**: the sub-agent definitions and the rules the Manager follows. It
is based on the WeUMS team kit and uses the same stack (Spring Boot / Gradle backend, Next.js / pnpm frontend).
The application code lives in separate app folders named in [.agent-work/TEAM-PLAYBOOK.md](.agent-work/TEAM-PLAYBOOK.md) §0.

## Agent team

Multi-agent work follows [.agent-work/TEAM-PLAYBOOK.md](.agent-work/TEAM-PLAYBOOK.md) (rules, team table, structure
change log) and [.agent-work/VERIFICATION-POLICY.md](.agent-work/VERIFICATION-POLICY.md) (risk levels and the real test
commands). The main session is the Manager (MG): it owns the board
[.agent-work/MASTER-TASKS.md](.agent-work/MASTER-TASKS.md), the task records in
`.agent-work/tasks/<yyyy-mm>/<mm-dd>/T-nnn.md`, the branches and the commits. Flow per task: fixed -> verified passed ->
commit and push the task's work branch -> merge into the base branch (skill `trd-flow`).

- **Members:** sub-agents in [.claude/agents/](.claude/agents/): `backend`, `frontend`, `testing`, `reviewer`.
- **Skills:** [.claude/skills/](.claude/skills/): `setup-we-adp-dev` (one-shot team root setup), `init-agents-work` (interactive setup
  and the templates), `save-trds-to-tasks` ("list my trd"), `developer-mcp` (start, done, review a TRD; Manager only), `trd-flow` (`/trd-flow`: start a TRD on its own branch ->
  verify -> commit and push -> DONE -> merge into the base branch; also sets the base branch), `task-status`
  (progress of every task, read-only), `weadp-help` (`/weadp-help`: how to use the kit, and the next step).
- **Branches:** every task has its own branch, which is its work record; the base branch is for merges only
  (MG merges finished tasks into it). **One authoritative folder per app; a task ID never becomes a directory name.**
  A git worktree exists only when the user has approved it, by name and place.
- **Never commit or push** unless the user asks. Builders and Testing never commit; only MG does, after verification.
- **Open items before the first task:** fill the `TBD` constants in the playbook §0 (folders, release branch,
  ports, migration number) and have Testing measure the baseline in the verification policy.
- When the team structure changes, update these files the same day (checklist in the playbook §6).
