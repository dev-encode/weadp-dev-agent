---
name: save-trds-to-tasks
description: Use when the user says "list my trd" (or "list my TRDs", "get my trd", "save my trd into tasks"). Lists the developer-portal TRDs assigned to the user through the `developer` MCP server, then saves each TRD that has no task record yet as a task file under .agent-work/tasks/<yyyy-mm>/<mm-dd>/, numbering T-001 again every day. Never marks a TRD RUNNING and never briefs a builder.
---

# Save my TRDs into tasks

Trigger: the user says **"list my trd"** (also "list my TRDs", "get my trd", "save my trd into tasks"). Do both
parts, in this order: **list**, then **save**. Only the Manager (the main session) runs this; task records are
written by MG only. Paths are relative to the team root (the repo that holds `.agent-work/`); call
`.agent-work/` `AW`.

## 0. Is the portal connected?

Load `ToolSearch("select:mcp__developer__list_my_trds,mcp__developer__get_trd")`. If those tools do not exist, stop
and tell the user that the `developer` MCP server is not connected in this session (`claude mcp` or /mcp), so
nothing can be listed or saved. Do not invent a URL or token. The other portal steps (start, done, review) are in the
skill `developer-mcp`.

## 1. List

1. Call `mcp__developer__list_my_trds` with no `status` (every TRD not yet DONE). If the user named a status
   (WAIT, RUNNING, DONE), pass it. Pass `groupId` only if `AW/TEAM-PLAYBOOK.md` §0 records one; if it is `TBD`, read
   the `groupId` the TRDs carry and ask the user to confirm it once, then write it into §0.
2. Show a table: TRD number, repo, devStatus, planStatus, title. Show each `designView.url` as returned, unchanged.
   Always call the tool; never answer from an earlier listing (new TRDs appear, PLANNING becomes READY).

## 2. Save into tasks

**Numbering: task numbers start again every day and follow the date folder.**
`AW/tasks/<yyyy-mm>/<mm-dd>/T-nnn.md`, with `<yyyy-mm>/<mm-dd>` from **today's date** (system clock). The first task of
a day is `T-001`, then `T-002`, and so on. Because numbers repeat across days, a task is named in full as
`<mm-dd>/T-nnn` (for example `12-09/T-004`) whenever it is mentioned outside its own folder.

1. **Find what is already saved.** Grep `AW/tasks/` for each TRD number. A TRD that already has a record (any day) is
   **not saved again**: report it as "already saved as `<mm-dd>/T-nnn`".
2. **Next number for today.** List `AW/tasks/<yyyy-mm>/<mm-dd>/T-*.md`; next = highest + 1, or `001` if the folder
   is missing or empty (create the folder). Never reuse or renumber an earlier day's number.
3. **For each TRD to save**, in the order the portal listed them, call `mcp__developer__get_trd` (read-only) and write
   `T-nnn.md` from [task-record.md](task-record.md):
   - **Stage** `saved`, and a first line in the **Stage log**.
   - **Branch (work record)** exactly as the TRD's devPrompt names it: that is the TRD's own branch, which already
     exists; never invent or change one. If it names none, write `TBD` and flag it to the user.
   - **Base branch** from `.claude/trd-flow.json` (`baseBranch`); `TBD` if none is set yet (`/trd-flow base`).
   - **Repo and folder:** the backend or frontend folder from `AW/TEAM-PLAYBOOK.md` §0.
   - **Scope** (in and out) and **every AC** from the TRD, each with result `pending`.
   - **Risk:** from the TRD; if it does not say, LOW for docs or config only, MEDIUM or HIGH for runtime or security
     logic (state the reason).
   - **Never write a secret value** (token, password, key) into the file, even if the TRD quotes one; refer to file and
     line only.
4. **Index and board, same turn:**
   - `AW/tasks/README.md`: one row per new task in the Index table, ID shown as `<mm-dd>/T-nnn`, linked to
     `<yyyy-mm>/<mm-dd>/T-nnn.md`.
   - `AW/MASTER-TASKS.md`: add the task to the "In progress" table with state `Saved, not started`.
   - `AW/log/<yyyy-mm>.md`: one line, `Saved N TRDs into tasks <mm-dd>/T-aaa..T-bbb` (create the file if missing).
5. **Do not** change a TRD's status on the portal, create branches, brief or spawn any member, or touch the app
   folders. Saving is bookkeeping only. Starting work is a separate step (`/trd-flow start <task>`, which uses
   `developer-mcp` mode *start*): check out the TRD's branch, mark the TRD RUNNING, then brief.

## 3. Report to the user

One short table: TRD, task ID (`<mm-dd>/T-nnn`), risk, saved or already saved. Then list anything the user must decide
(a risk that needs a call, a TRD with no branch name, a TRD still in PLANNING that cannot be started). Ask which to
start (`/trd-flow start <task>`); do not start on your own. Progress later: skill `task-status`.

## Notes

- A TRD in status DONE is listed only when the user asks for DONE; saving a DONE TRD happens only on request.
- Large `get_trd` results are written to a file by the harness: pull the fields out with `python3 -I` (`python -I` on Windows), do not read the
  whole file into context.
