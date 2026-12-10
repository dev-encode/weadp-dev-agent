# Task record template for a saved TRD

File: `.agent-work/tasks/<yyyy-mm>/<mm-dd>/T-nnn.md`. Replace every `<...>`. Never write a secret value.

```markdown
# T-nnn · <TRD number> · <title>

| Field | Value |
|---|---|
| Request | <DR / finding numbers from the TRD> |
| Repo and folder | <backend folder or frontend folder> |
| Branch (work record) | <exactly as the TRD's devPrompt names it, or TBD> |
| Base commit | <hash, or TBD until MG creates the branch> |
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

## Reports received
(none yet)

## Commit / push / DONE / merge
- Commit: — · pushed: no
- TRD marked DONE: no
- Merged into <integration branch>: no
```
