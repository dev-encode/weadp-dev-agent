---
name: trd-flow
description: Run one TRD task through the WeADP flow - start it on the TRD's own branch, implement, verify, commit and push that branch, mark the TRD DONE, and merge the branch into the base branch. Also sets up the base branch (`/trd-flow base`). Use only when the user types /trd-flow (it marks TRDs RUNNING and DONE on the portal, commits, pushes and merges, so it is never started by the model on its own). Progress of every task is the skill task-status.
argument-hint: "[base [<name>] | start <TRD or mm-dd/T-nnn> | continue <TRD or mm-dd/T-nnn> | status]"
disable-model-invocation: true
---

# trd-flow

The Manager (MG, the main session) runs every TRD task the same way:

`saved -> started -> implementing -> verifying -> verified -> pushed -> done -> merged`

Each stage below has a check. A check that fails, a `STOP:` or a `CONFLICT:` from the helper, ends the flow for that
task: set its Stage to `blocked`, say why, and tell the user. Never work around a check.

**Branches.** Every TRD from the portal names its own branch: that branch is the task's work record and it
already exists. The flow **never creates a task branch**: it checks the TRD's branch out, works on it, pushes it,
and merges it into the **base branch**. The base branch is the only branch the flow creates, and only when the user
asks for it. Nobody works on the base branch; it only receives merges.

## The helper

All git steps go through `task-branch` (next to this file, in `scripts/`), run from the team root (the folder that
holds `.claude/` and `.agent-work/`):

- Windows: `powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/trd-flow/scripts/task-branch.ps1 <action> ...`
- macOS / Linux: `sh .claude/skills/trd-flow/scripts/task-branch.sh <action> ...` (needs PowerShell 7, `pwsh`)

| Action | What it does |
|---|---|
| `base` | Shows the base branch. `-Name <b>` sets an existing one; `-Name <b> -From <release> -Create` creates it on origin first |
| `start -Repo <dir> -Branch <b>` | Checks the TRD's existing branch out (local, or from origin). Not found: STOP, nothing is created |
| `check -Repo <dir> -Branch <b>` | Changes nothing: would the branch merge into the base cleanly? Which files would conflict? |
| `merge -Repo <dir> -Branch <b> -Task <mm-dd/T-nnn> -Push` | Merges the pushed branch into the base with `--no-ff` and pushes the base |
| `sync -Repo <dir> -Branch <b>` | Merges the latest base into the task branch. **Only on the user's word** (it puts other tasks' work into this TRD's branch) |
| `status` | Every task's stage and git state (skill `task-status` presents it) |

Output lines start with `OK:`, `STOP:` or `CONFLICT:`; exit codes 0 ok, 1 stop, 2 conflict, 3 wrong usage. It never
force-pushes, never deletes a branch and never creates a task branch.

`-Repo` is the app folder of the task record's "Repo and folder" field, relative to the team root.

## Recording each stage

At every stage, in the task record `AW/tasks/<yyyy-mm>/<mm-dd>/T-nnn.md` (`AW` = `.agent-work/`):
1. set the **Stage** row (and the **State** row in words),
2. add a line to the **Stage log** table: `| <yyyy-mm-dd hh:mm> | <stage> | <what happened, hash or OK/STOP line> |`,
3. update the task's row in `AW/MASTER-TASKS.md` the same turn.

Keep the field names of the record exactly as in the template: `task-branch status` reads them.

## `/trd-flow base [<name>]`: the base branch

1. Run `task-branch base`. It prints the base branch from `.claude/trd-flow.json`, or that none is set.
2. To set one, ask the user (one `AskUserQuestion`): **use an existing branch** (they name it) or **create a new one**
   (recommend `base/<sprint-or-epic>`, created from the release branch in `AW/TEAM-PLAYBOOK.md` §0).
   - Existing: `task-branch base -Name <name>`. It stops if `origin/<name>` does not exist in each repo.
   - New, only with the user's OK: `task-branch base -Name <name> -From <release branch> -Create`. It creates the
     branch on origin from `origin/<release>` without touching the working tree.
3. `.claude/trd-flow.json` is meant to be committed so the whole team merges into the same base. Committing it is a
   commit: ask the user first.

## `/trd-flow start <TRD or task>`: stages 0 to 2

**0. Preflight.** `task-branch base` names a base branch that exists on origin (otherwise run `/trd-flow base`
first). The task record exists (otherwise run "list my trd", skill `save-trds-to-tasks`). The record's Branch row
names a branch (not `TBD`). The developer MCP is connected (skill `developer-mcp`, "Before anything").

**1. Confirm once.** Show the TRD, title, branch, repo, risk and base, and ask the user (one `AskUserQuestion`) to
start it. Say plainly what that one yes covers: mark the TRD RUNNING (one-way), then for this task only, once it is
verified: commit and push its branch, mark the TRD DONE, merge into the base and push the base. Nothing else needs
a new question unless a check fails. Merging the base into the release branch is **not** covered: that always needs
the user's word.

**2. Start.**
1. Re-list the TRD (`list_my_trds`): never start one whose `planStatus` is PLANNING or QA_PLANNING.
2. `task-branch start -Repo <dir> -Branch <TRD branch>`. A STOP (dirty tree, branch not found, branch moved on both
   sides) blocks the task **before** the portal changes: tell the user, Stage `blocked`.
3. `get_trd` and `get_trd_phase`, then `update_trd_status` RUNNING (skill `developer-mcp`, mode *start*).
4. Record: Stage `started`, Base branch, Start commit (the hash `start` printed), then brief the builder (playbook
   §5; the brief names the branch, the repo and the base). Stage `implementing`.

## `/trd-flow continue <TRD or task>`: stages 3 to 7

Run the stages from the task's current Stage. Stop at the first check that fails.

**3. Implement.** The builder works in the app folder on the TRD's branch (branch guard: `git branch --show-current`
must say that branch). Its report goes into "Reports received".

**4. Verify.** By the task's risk, as `AW/VERIFICATION-POLICY.md` says (Testing; Reviewer for MEDIUM and HIGH). MG
checks every AC with evidence and fills the AC table. Then `task-branch check -Repo <dir> -Branch <b>`:
- `OK: ... merges cleanly` (or "cannot be predicted" on git older than 2.38): go on.
- `CONFLICT:` the branch would conflict with the base. Stop and tell the user which files. Resolving it is their
  call; with their OK, `task-branch sync`, fix, verify again, then continue.

All passed: Stage `verified`. Any FAIL: Stage `implementing` (back to the builder) or `blocked`.

**5. Commit and push.** In the app folder, on the TRD's branch: stage **only this task's files** (never `.env*`,
never another task's work), commit with a message that starts with the TRD number, then
`git push -u origin <branch>`. Never force-push; a rejected push means the branch moved on origin: stop and tell
the user. Record the commit hash. Stage `pushed`.

**6. Mark DONE.** `update_trd_status` DONE with `acResults` for every AC (skill `developer-mcp`, mode *done*). Any
FAIL blocks DONE. Stage `done`.

**7. Merge into the base.** `task-branch merge -Repo <dir> -Branch <b> -Task <mm-dd/T-nnn> -Push`:
- `OK: merged ... and pushed`: record the merge hash. Stage `merged`. Move the task to "Done" on the board.
- `OK: ... already merged`: Stage `merged`.
- `CONFLICT:` the merge was aborted and the folder is back on the TRD's branch; nothing changed. Stage `blocked`;
  tell the user which files (with their OK: `sync`, fix, verify, push, merge again).
- `STOP:` (branch not pushed, base pushed by someone else meanwhile, local base has stray commits): follow the
  message; never force anything.

## `/trd-flow status`

Use the skill `task-status`.

## Rules

- One builder per TRD, one task per folder at a time; only MG switches branches, commits, pushes and merges.
- Portal status changes (`update_trd_status`) are MG's alone and follow `developer-mcp`.
- Never merge the base branch into the release branch, never delete a branch, never force-push, never rewrite a
  pushed branch, unless the user says so in words.
- A task the user did not start through step 1 is not committed, pushed or merged by this flow.
