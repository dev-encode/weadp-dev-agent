## Agent team

Multi-agent work follows [.agent-work/TEAM-PLAYBOOK.md](.agent-work/TEAM-PLAYBOOK.md) (rules, team table, structure
change log) and [.agent-work/VERIFICATION-POLICY.md](.agent-work/VERIFICATION-POLICY.md) (risk levels and the real test
commands). The main session is the Manager (MG): it owns the board
[.agent-work/MASTER-TASKS.md](.agent-work/MASTER-TASKS.md), the task records in
`.agent-work/tasks/<yyyy-mm>/<mm-dd>/T-nnn.md`, the branches and the commits. Flow per task: fixed -> verified passed ->
commit and push the task's work branch -> merge into the base branch (shared in `.claude/trd-flow.json`; skill `trd-flow` runs the flow, `task-status` shows progress; `/weadp-help` explains every skill).

- **Members:** sub-agents in [.claude/agents/](.claude/agents/): `backend`, `frontend`, `testing`, `reviewer`.
- **Branches:** every task has its own branch, which is its work record; the base branch is for merges only
  (MG merges finished tasks into it). **One authoritative folder per app; a task ID never becomes a directory name.**
  A git worktree exists only when the user has approved it, by name and place.
- **Never commit or push** unless the user asks. Builders and Testing never commit; only MG does, after verification.
- When the team structure changes, update these files the same day (checklist in the playbook §6).
