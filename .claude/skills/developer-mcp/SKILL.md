---
name: developer-mcp
description: Work with the developer-portal MCP server `developer` (TRD tools) for the WeADP team - start a TRD (mark RUNNING and brief), mark it DONE with acResults, read the portal review, or look up a TRD. Use only when the user types /developer-mcp (it changes TRD status on the portal, which cannot be undone, so it is never started by the model on its own). "List my trd" and saving TRDs as tasks belong to the skill save-trds-to-tasks. Only the Manager (main session) uses it; sub-agents never call the status tool.
argument-hint: "[start <TRD> | done <TRD> | review <TRD>]"
disable-model-invocation: true
---

# developer-mcp

How the WeADP Manager (MG, the main session) uses the developer portal's MCP server `developer`. The rules are the
same as in the WeUMS project; only the project constants differ. The tool reference is in
[tools.md](tools.md) (next to this file); read it when you need the exact options.

## Before anything

1. **Is the server connected?** Load a tool schema with `ToolSearch("select:mcp__developer__list_my_trds")`. If no
   such tool exists, stop and tell the user: the `developer` MCP server is not connected in this session, so the
   TRD tools are unavailable until it is added (`claude mcp` or /mcp). Do not invent a URL or token.
2. **Workgroup.** The portal's `groupId` for WeADP is `TBD`. If it is not recorded in `.agent-work/TEAM-PLAYBOOK.md`
   §0 (row "Developer portal group"), call `list_my_trds` without it, read the `groupId` the TRDs carry, and ask the
   user to confirm it once; then write it into §0. Never guess a group.
3. Paths below are relative to the team root (the repo with `.agent-work/`); call `.agent-work/` `AW`.
   Task records are written by MG only (template: [../save-trds-to-tasks/task-record.md](../save-trds-to-tasks/task-record.md)).

## Modes (the argument, or infer from the user's words)

Portal group and connection checks above apply to every mode.

### list, save  ("list my trd")
Not here: use the skill **save-trds-to-tasks**. It lists the TRDs and saves each new one as a task record
(`.agent-work/tasks/<yyyy-mm>/<mm-dd>/T-nnn.md`). Run it first; `start` below expects the task record to exist.

### start <TRD>
Normally run as part of `/trd-flow start`, which first checks out the TRD's own (existing) branch.
1. Re-list first: **never start a TRD whose `planStatus` is PLANNING or QA_PLANNING** (it changes; check now).
2. One TRD at a time per builder. RUNNING is one-way (it cannot go back to waiting): confirm it is the right TRD.
3. Read `get_trd`, then `get_trd_phase` for the phase about to start. Put scope, acceptance criteria (AC) and design
   rules into the brief; members cannot be assumed to have this MCP.
4. Call `update_trd_status` RUNNING, make sure the task record exists (write it before briefing), then brief the
   builder as the playbook §5 says. Open questions inside a TRD go to the board's "Waiting on the user" with a
   recommended answer; members never decide them.

### done <TRD>
Only after the task is **verified passed** and its branch is committed and pushed (playbook §3), and MG has checked
every AC with evidence.
1. Build `acResults` for **every** AC as `{acNumber, result, evidence}`: `PASS`, `MANUAL` (only real data or a look
   after deployment can show it; say what the code already shows) or `FAIL`. Evidence is file:line, test, command.
2. Any `FAIL` blocks DONE: fix first and tell the user.
3. Call `update_trd_status` DONE with `acResults`, then merge the task branch (playbook §3) and update the task
   record and board. Commit messages of TRD work begin with the TRD number.

### review <TRD>
Call `get_trd_review` (result per completion condition: passed, failed, not checked). A failed condition reopens the
task on the board. The review does not judge the conditions again: MG's own AC check was the verdict.

## Rules

- `update_trd_status` is MG's alone; no sub-agent calls it.
- Large `get_trd` results are written to a file by the harness: pull the fields out with `python3 -I` (`python -I` on Windows), do not read the
  whole file into context.
- Do not call paid or external services, and do not change anything on the portal other than the TRD status.
- Do not commit or push unless the playbook flow says MG does, after verification (or the user asks).
