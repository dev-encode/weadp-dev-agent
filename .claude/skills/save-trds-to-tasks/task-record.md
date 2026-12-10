# Task record template for a saved TRD

File: `.agent-work/tasks/<yyyy-mm>/<mm-dd>/T-nnn.md`. Replace every `<...>`. Never write a secret value.
The field table is read by `task-branch status` (skill `task-status`): keep the field names exactly as written.

```markdown
# T-nnn · <TRD number> · <title>

| Field | Value |
|---|---|
| Stage | saved |
| Request | <DR / finding numbers from the TRD> |
| Repo and folder | <backend folder or frontend folder, e.g. weadp-backend/> |
| Branch (work record) | <the TRD's own branch, exactly as its devPrompt names it, or TBD> |
| Base branch | <from .claude/trd-flow.json, or TBD> |
| Start commit | <HEAD of the TRD's branch when the task starts, or TBD> |
| Risk | LOW / MEDIUM / HIGH — <reason if the TRD did not say> |
| Owner | unassigned |
| State | Saved <yyyy-mm-dd>, not started; TRD on portal: <devStatus> |

## Scope
**In:** <from the TRD>
**Out:** <from the TRD>

## Acceptance criteria
| AC | Criterion | Result | Evidence |
|---|---|---|---|
| 1 | <from the TRD> | pending | |

## Stage log
| When | Stage | Note |
|---|---|---|
| <yyyy-mm-dd hh:mm> | saved | from the portal, devStatus <devStatus> |

## Reports received
(none yet)

## Commit / push / DONE / merge
- Commit: — · pushed: no
- TRD marked DONE: no
- Merged into <base branch>: no
```

Stages, in order (skill `trd-flow` moves a task forward and adds a Stage log line each time):
`saved` -> `started` -> `implementing` -> `verifying` -> `verified` -> `pushed` -> `done` -> `merged`.
`blocked` can replace any stage (say why in the Stage log and the State field).
