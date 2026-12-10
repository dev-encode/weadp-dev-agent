---
name: task-status
description: Use when the user asks for the status or progress of the tasks being worked on ("task status", "progress", "where are my tasks", "what is T-003 doing", "status of TRD-..."). Read-only - shows every task's stage from its task record, the git state of its TRD branch (pushed, merged into the base, would conflict) and the next step, and flags records that disagree with git. Changes nothing.
argument-hint: "[<TRD or mm-dd/T-nnn>]"
---

# task-status

Shows where every task stands. **Read-only:** it changes no file, no branch and no portal status. It is the same
view `/trd-flow status` gives.

## 1. Run the helper

From the team root (the folder that holds `.claude/` and `.agent-work/`):

- Windows: `powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/trd-flow/scripts/task-branch.ps1 status`
- macOS / Linux: `sh .claude/skills/trd-flow/scripts/task-branch.sh status` (needs PowerShell 7, `pwsh`)

It fetches from origin (only remote refs are updated; no working tree is touched), reads every task record in
`.agent-work/tasks/`, and prints:
- the base branch (from `.claude/trd-flow.json`) and the repos it looked at,
- one row per task: `| Task | TRD | Title | Stage | Risk | Branch | Git | Next |`,
- branches that are neither merged into the base nor named by any task record.

If the helper is missing, tell the user the skill `trd-flow` is not installed. If `pwsh` is missing on macOS or
Linux, show the install hint it printed. Add `-NoFetch` only when the user says they are offline.

## 2. Portal status (optional)

If the `developer` MCP is connected (`ToolSearch("select:mcp__developer__list_my_trds")` finds it), call
`list_my_trds` once (read-only) and add a **Portal** column with each TRD's `devStatus`. Flag a mismatch, for
example a record at `done` or `merged` whose TRD is not DONE, or a TRD that is RUNNING while its record says
`saved`. If the MCP is not connected, leave the column out and say so in one line.

## 3. Report

- If the user named a task or TRD, show only that one row, plus its last lines from the record's **Stage log**.
- Otherwise show the whole table, then group what needs attention:
  - **Needs the user:** blocked tasks, `would conflict` with the base, `TRD branch not found`, a branch whose local
    and origin copies have both moved.
  - **Record and git disagree:** "git says merged; record says ...", "record says merged; git does not", "record says
    pushed; local commits not pushed". Offer to correct the record; do not correct it without a yes.
  - **Next steps:** the Next column, task by task (for example "commit and push", "mark DONE on the portal",
    "merge into base"). These are done with `/trd-flow continue <task>`.
  - **Branches without a task record:** list them; never delete or merge them.

Stage order, for reading the table:
`saved -> started -> implementing -> verifying -> verified -> pushed -> done -> merged` (`blocked` can replace any).

## Rules

- Never switch, commit, push, merge, or change a portal status from this skill. Those are `trd-flow` steps, run only
  by MG, with the user's OK.
- Show branch names and hashes as printed; never print a secret value from a record.
