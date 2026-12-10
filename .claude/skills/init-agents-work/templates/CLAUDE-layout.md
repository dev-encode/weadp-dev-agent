## Repository Layout

This is the **{{PROJECT}} team root** (`{{REPO_NAME}}`). It holds the agent team kit, not the application code:

- [.claude/agents/](.claude/agents/) — the sub-agents: `backend`, `frontend`, `testing`, `reviewer`.
- [.agent-work/](.agent-work/) — how the team works: playbook, verification policy, the board
  (`MASTER-TASKS.md`), task records (`tasks/<yyyy-mm>/<mm-dd>/T-nnn.md`) and the log.
- App folders (separate git repos, never copied or renamed by an agent):
  - `{{BACKEND_DIR}}` — backend (Gradle, Spring Boot). Build and run from this folder.
  - `{{FRONTEND_DIR}}` — frontend (pnpm, Turborepo, Next.js). Build and run from this folder.

Open a separate shell per app; commands are not interchangeable. Branches, HEADs and commits are per repo.
