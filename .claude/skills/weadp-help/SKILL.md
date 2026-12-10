---
name: weadp-help
description: Guide to the WeADP agent team kit - what each skill and agent does, the order to use them, and the commands to type. Use when the user types /weadp-help, or asks how to use these skills or this kit ("how do I use the skills", "what can the team do", "which command do I run", "help with trd-flow"). Read-only - it checks the project's setup state to suggest the next step and changes nothing.
argument-hint: "[setup | trd | flow | status | agents | install | all]"
---

# weadp-help

Explain the kit to the user, briefly, and tell them **what to do next in this project**. Read-only: never run a
setup, a flow step, a commit or a portal call from here. (`/help` is Claude Code's own command, so the kit's guide
is `/weadp-help`.)

## 1. Check where the project stands (read-only, quick)

From the team root (the folder with `.claude/`), look at:

| Check | How | Means |
|---|---|---|
| Kit installed | `.claude/skills/trd-flow/` and `.claude/agents/backend.md` exist | Otherwise: install (section "install") |
| Team set up | `.agent-work/TEAM-PLAYBOOK.md` exists | Otherwise: `/setup-we-adp-dev` |
| Constants filled | `TBD` rows left in the playbook section 0 | Fill them (folders, release branch, ports) |
| Base branch | `baseBranch` in `.claude/trd-flow.json` | Not set: `/trd-flow base` |
| Portal connected | `ToolSearch("select:mcp__developer__list_my_trds")` finds the tool | Not connected: add the `developer` MCP server (`claude mcp` or /mcp) |
| Tasks | `T-*.md` files under `.agent-work/tasks/` | None: say **list my trd** |

Show the result as a short checklist (done / to do) and name **one next step**.

## 2. Show the guide

With no argument, show **"The skills"** and **"A normal day"** below, then the next step from section 1. With an
argument, show only that part (`all` shows everything). Keep the commands exactly as written; do not add commands
that are not here.

### The skills

| Type this | What it does | Who / when |
|---|---|---|
| `/setup-we-adp-dev` | One-shot team setup: `.agent-work/` (playbook, verification policy, board, task records), the `CLAUDE.md` sections, `.gitignore`. Asks nothing | Once per machine, after install or clone |
| `/init-agents-work` | Same setup, interactive: shows what it detected and asks only for what it could not | Instead of the above, when you want to choose values |
| **list my trd** | Lists your developer-portal TRDs and saves each new one as a task record (`.agent-work/tasks/<yyyy-mm>/<mm-dd>/T-nnn.md`). Starts nothing | Whenever new TRDs are assigned |
| `/trd-flow base` | Shows or sets the **base branch** every finished task merges into: an existing branch, or a new one created from the release branch when you say so | Once per sprint or epic |
| `/trd-flow start <task>` | Starts one TRD: checks out the TRD's own branch (it already exists; the flow never creates task branches), marks the TRD RUNNING, briefs the builder. You confirm once | Per task |
| `/trd-flow continue <task>` | Carries a started task on: verify -> commit and push the TRD branch -> mark DONE -> merge into the base branch (pushed). Stops on any failure or conflict | Per task, after the builder reports |
| **task status** (or `/task-status`) | Progress of every task: stage, the branch's git state (pushed, would conflict, merged), the next step; flags records that disagree with git. Changes nothing | Any time |
| `/developer-mcp start / done / review <TRD>` | The portal steps on their own (RUNNING, DONE with AC results, read the review). `trd-flow` uses them for you | Rarely by hand |
| `/weadp-help [topic]` | This guide | Any time |

`<task>` is a task ID such as `12-10/T-001`, or the TRD number.

### A normal day

```
list my trd                      save new TRDs as tasks
task status                      see what is where
/trd-flow start 12-10/T-001      start one (you confirm once)
   ... the builder works on the TRD's branch; Testing / Reviewer verify by risk ...
/trd-flow continue 12-10/T-001   verify -> commit + push -> DONE -> merge into the base
task status                      check it shows "merged"
```

### setup

1. Install the kit in the project folder (section "install"), restart Claude Code there.
2. `/setup-we-adp-dev` (or `/init-agents-work` to answer questions). On macOS / Linux it needs PowerShell 7:
   `brew install --cask powershell`.
3. Fill the `TBD` rows in `.agent-work/TEAM-PLAYBOOK.md` section 0.
4. `/trd-flow base` to set the base branch; commit `.claude/` (including `.claude/trd-flow.json`) and `CLAUDE.md`
   so the team shares them. `.agent-work/` stays local (it is in `.gitignore`).
5. Connect the `developer` MCP server, then **list my trd**.

### trd

- Each TRD names its own branch: that branch is the task's work record and already exists. The kit uses it as named.
- Saving (**list my trd**) never changes the portal. Starting marks the TRD RUNNING, which cannot be undone, so
  `/trd-flow start` always asks you first.
- A TRD still in PLANNING or QA_PLANNING is not started.
- DONE is sent only after every acceptance criterion has a PASS or MANUAL result with evidence.

### flow

Stages of a task: `saved -> started -> implementing -> verifying -> verified -> pushed -> done -> merged`
(`blocked` can replace any). Each stage is written to the task record's Stage row and Stage log.

- Verification depends on risk: LOW (the builder's own checks), MEDIUM (plus Testing and Reviewer), HIGH (plus the
  full suite). Details: `.agent-work/VERIFICATION-POLICY.md`.
- Before DONE the flow checks the TRD branch would merge into the base cleanly. A conflict stops it and names the
  files; bringing the base into the TRD branch (`sync`) happens only when you say so.
- The merge into the base is `--no-ff` and the base is pushed. Merging the base into the release branch is always
  your call.
- Nothing is ever force-pushed or deleted.

### status

**task status** prints one row per task: `Task | TRD | Title | Stage | Risk | Branch | Git | Next`. Ask about one
task ("status of 12-10/T-003") to see only it with its Stage log. Messages to know:

| Message | Means |
|---|---|
| `TRD branch not found: check its name` | The branch in the task record is not in the repo, locally or on origin |
| `would conflict in: <files>` | Merging into the base would conflict; you decide how to resolve it |
| `git says merged; record says ...` | The record is behind; it can be corrected (with your yes) |
| `local copy behind origin` | Someone pushed to the branch; `start` brings it up to date |
| Branches without a task record | Listed only; never deleted or merged |

### agents

The main session is the **Manager (MG)**: it talks to you, keeps the board and the task records, and is the only
one that switches branches, commits, pushes and merges. Sub-agents in `.claude/agents/`:

| Agent | Does |
|---|---|
| `backend` | Backend code, migrations, the API contract, its own targeted tests |
| `frontend` | Screens, message bundles (en and ko), screen docs |
| `testing` | Integration and browser checks, push checks, full suites. Never fixes product code |
| `reviewer` | Read-only review of MEDIUM and HIGH diffs |

Members work only on the branch MG checked out for them and never commit. Rules: `.agent-work/TEAM-PLAYBOOK.md`.

### install

In the project folder (needs `git`):

- Windows: `irm https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.ps1 | iex`
- macOS / Linux: `curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh`

Update (replaces only kit files you have not changed; never deletes):

- Windows: `$env:WEADP_UPDATE = '1'; irm https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.ps1 | iex; $env:WEADP_UPDATE = $null`
- macOS / Linux: `curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh -s -- --update`

Restart Claude Code afterwards so it loads new skills.

## Rules

- Read-only: no file writes, no git changes, no portal calls other than the connection check.
- Answer a specific question directly from the guide above; if the guide does not cover it, say so and point to
  `.agent-work/TEAM-PLAYBOOK.md` or the skill's own `SKILL.md`.
