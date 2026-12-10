# `developer` MCP tools

Tools are deferred in Claude Code: load the schema with `ToolSearch("select:mcp__developer__<name>")` before calling.
Check the schema you get; if it differs from this table, the schema wins.

| Tool | Options | Use |
|---|---|---|
| `list_my_trds` | `status` (WAIT = waiting, RUNNING = in development, DONE = done), `groupId` | List the user's TRDs. Without a status: everything not yet done. |
| `get_trd` | `trdNumber`, `groupId` | Body, completion conditions (AC), repository, and the development prompt. The plan is an index; each phase's full text comes from `get_trd_phase`. |
| `get_trd_phase` | `trdNumber`, `phaseNo`, `groupId` | One phase in full (file detail, task ACs, test cases, DB, handover, definition of done). Take it just before starting that phase. |
| `get_trd_file` | `trdNumber`, `path`, `groupId` | One screen mockup (to-be HTML or md) or a text attachment. Pass the path exactly as `get_trd` lists it; only that TRD's files open. |
| `update_trd_status` | `trdNumber`, `status` (RUNNING or DONE), `groupId`, `acResults` | Set in development or done. **It cannot be moved back to waiting.** DONE needs `acResults` for every AC. |
| `get_trd_review` | `trdNumber`, `groupId` | The review result per completion condition (passed, failed, not checked). |
| `get_dr` | DR number, TRD number, `groupId` | Fetch the request behind a TRD. |

`acResults` item: `{acNumber, result, evidence}` with `result` one of `PASS`, `MANUAL`, `FAIL`.
