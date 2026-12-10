# {{PROJECT}} agent team — rules and management

> Owner: **{{PROJECT}} MG** (the Manager, the main session). Every member reads this on every start.
> `VERIFICATION-POLICY.md` is part of it. The board, `MASTER-TASKS.md`, records what happened; this file says how we work.
> **The user's own words always win.** If this file and a user instruction disagree, follow the user; MG fixes this
> file the same day.

## 0. Project constants (every agent file points here; a `TBD` value is still to be decided)

| Constant | Value |
|---|---|
| Backend folder | `{{BACKEND_DIR}}` |
| Frontend folder | `{{FRONTEND_DIR}}` |
| Base branch | Every finished task merges here; nobody works on it. An existing branch, or one created from the release branch when the user asks. Shared in `.claude/trd-flow.json`; set it with `/trd-flow base <name>` |
| Release branch | `{{RELEASE_BRANCH}}`: the base branch is created from it; merging the base into it needs the user's word |
| Task branch name pattern | `{{BRANCH_PATTERN}}` (a TRD names its own branch, which already exists: use it as named) |
| Service ports (backend) | {{BACKEND_PORTS}} |
| App ports (frontend) | {{FRONTEND_PORTS}} |
| Next free migration number | {{NEXT_MIGRATION}} |
| Migrations folder | {{MIGRATIONS_DIR}} |
| Developer portal group (`groupId`) | TBD (only if the project uses the developer portal; see skill `developer-mcp`) |

## 1. The team

The kit lives in this repo (`{{REPO_NAME}}`). The apps are separate folders, each its own git repo or a clearly named
folder (see section 0). Branches, HEADs and commits are **per repo**.

One main session (MG) that starts sub-agents defined in `.claude/agents/`. A sub-agent remembers nothing between
tasks, can't start other agents and doesn't talk to the user.

| Member | Sub-agent | Owns (its "lane") |
|---|---|---|
| **{{PROJECT}} MG** | the main session | The user conversation, the board, task IDs and numbers, briefs, branches, commits, pushes and merges |
| **{{PROJECT}} API** | `backend` | The backend folder, its migrations, the API and data-model docs |
| **{{PROJECT}} Frontend** | `frontend` | The frontend folder (apps and packages), every message bundle (`en` and `ko`), the screen docs |
| **{{PROJECT}} Testing** | `testing` | Integration and browser checks, push checks, full suites, test-only files |
| **{{PROJECT}} Reviewer** | `reviewer` | Independent read-only review of MEDIUM and HIGH diffs |

## 2. One feature, end to end

| Step | MG | API | Frontend | Testing / Reviewer | User |
|---|---|---|---|---|---|
| Take the request, set the risk and the task ID | R | | | | |
| Product choice (UX, scope, data kept or dropped) | recommends | | | | **decides** |
| Plan per lane | approves | R | R | test plan for HIGH | |
| Numbers (decisions, migrations) and the branch | R | | | | |
| API contract | approves | R | checks | | |
| Code and own targeted tests | | R | R | | |
| Integration, browser check, review (by risk) | approves | fixes | fixes | R | |
| "Ready to test": what to restart, what to look at | R | | | | tests |
| Commit and push the task branch, merge into the base branch | **R, once verified passed** | | | | |
| Push check, full suite at the triggers | approves | | | R | |
| Merge the base branch into the release branch | R | | | | **gives the word** |

## 3. How work flows

**Sizing (MG, before any brief):** a quick answer → MG answers itself. One lane → one brief. Both lanes → the
contract first, then two briefs in parallel, then Testing. Unclear or large → a plan first, before any code.

**TRD intake** (only when work comes from the developer portal; the skill `developer-mcp` has the tools and steps; the skill `save-trds-to-tasks` answers "list my trd" and saves the TRDs as task records): MG reads the TRD with `get_trd` (and `get_trd_phase` before each phase) and puts its scope, acceptance criteria (AC) and design rules into the brief. A TRD whose `planStatus` is PLANNING or QA_PLANNING is **not started**. MG alone calls `update_trd_status` (RUNNING when work starts; DONE only after every AC has a PASS/MANUAL line with evidence, sent as `acResults`). Members never call it. Commit messages of TRD work begin with the TRD number. An open question in a TRD goes to the board's "Waiting on the user" with a recommended answer; members never decide it.

**Contract first** (every change that crosses the API boundary): API's report carries method and path, request and
response shapes, status and error codes, who may call it, new message keys. MG passes it into Frontend's brief.
Frontend never works around a gap; it asks.

**Risk and verification** (nobody runs a test twice):

| Risk | Owner (API or Frontend) | Testing / Reviewer | Before push |
|---|---|---|---|
| **LOW** (text, styling, docs, small validation) | Inspect the files; targeted lint, type-check, tests | — | Push check |
| **MEDIUM** (service logic, API change, state, behaviour) | Targeted tests of the touched classes; compile the module | Integration + browser check; Reviewer | Push check |
| **HIGH** (auth, roles, schema, shared contract, security, config) | Targeted tests; migration upgrade test on a scratch DB | Reviewer, integration, then the full suite of that app | Full suite + push check |

The push check is build only. One full suite per app, at the push, only when the release holds HIGH work or the
user asks.

**Task flow:** `FIXED -> VERIFIED PASSED -> COMMIT and PUSH the task branch -> (TRD work: mark the TRD DONE) -> MERGE into the base branch`. The skill `trd-flow` runs this flow; the skill `task-status` shows every task's progress.
MG runs the steps itself once a task is verified passed.
1. *Verified passed* = the builder's report checked by MG, Testing PASS and Reviewer OK (HIGH/MEDIUM), no criterion FAIL
   (MANUAL is allowed, with evidence).
2. *Commit and push the task branch:* commit only that task's files on its own branch (message starts with the task
   ID), then `git push -u origin <task branch>`. Never push another branch, never force-push.
   TRD work: right after the push, MG marks the TRD DONE with an `acResults` line for every AC (skill `developer-mcp`,
   mode *done*); commit messages then begin with the TRD number.
3. *Merge:* `git merge --no-ff <task branch>` into the base branch with `task-branch merge` (skill `trd-flow`), in the authoritative app
   folder (clean tree first); it pushes the base. Merging the base into the release branch needs the user's word.

Any FAIL, open Reviewer finding or unverified claim stops the flow before step 2: fix first, tell the user. After the
merge MG updates the task file and the board.

**Security work** counts as HIGH. The task's own words win on scope: no extra hardening, no neighbouring fields, no
refactor. A neighbouring weakness found on the way is reported to MG, who puts it on the board as a follow-up; it is
not fixed in the same diff.

**Task records:** MG keeps one file per task, `tasks/<yyyy-mm>/<mm-dd>/T-nnn.md` (the folder of the day the task was
opened; index in `tasks/README.md`): brief sent, MG's checks, AC table, branch, commit, merge, and a "Reports
received" section with what each member reported and the evidence. The board is the one-screen summary; MG updates
both on every report.

**One branch per task:** each task has its own branch, never another task's. For TRD work it is the branch the TRD
names: it already exists, MG checks it out (`task-branch start`) and never creates or renames it. That branch is the
task's work record: every commit starts with the task ID. The base branch is only for merges; the only branch the
flow creates is the base, when the user asks for it. Merging the base into a task branch (`task-branch sync`) only
happens on the user's word. Two tasks in
one repo at the same time run one after the other, or in a git worktree the user has approved by name and place
(never named after a task ID).

**Commit order:** a migration enters with the code that reads it. Across lanes, API's files are committed first and
Frontend's on top. MG commits each member's own files through a temporary index, so the other member's unfinished work
stays untouched.

## 4. Rules for every member

- **Branch guard (every member, every start):** `git branch --show-current` in the folder of the brief must say the
  task's own branch named in the brief (never the base branch), otherwise stop and report BLOCKED. MG checks
  both repos before each brief and each commit.
- **Shared tree:** builders write in the user's checkout of the repo in the brief (the user watches Source Control).
  Only MG changes branches. Each brief names one repo; never write in the other. Nobody runs `checkout`, `switch`,
  `pull`, `stash`, `reset --hard` or `clean` there.
- **No clones, no copies:** Testing runs in the authoritative app folder that MG put on the task branch. A clean copy
  needs the user's approval.
- **Docker:** Testcontainers suites start their own PostgreSQL containers. Never stop, remove or reuse the user's
  running containers.
- **Machine:** one heavy build or test run at a time; check free memory first; a run killed for memory is reported,
  not retried. Never stop or restart the user's running apps.
- **Databases:** tests use scratch databases only. Never the user's dev, staging or production data.
- **Secrets:** `.env*` by key name only; never printed, never staged. Never add a credential, JWT secret or key to a
  `*.yml` or `*.properties` file; values come from environment variables.
- **External calls:** no paid or live external calls (AI, messaging, payment) without the user's OK.
- **Docs are a source of truth, and can be stale:** measure before trusting. `TBD` is a business decision: leave it
  blank and ask.
- **No guessing:** unclear behaviour → stop and ask, with a recommended answer.
- **Report format:** every member ends with its status block (see its agent file). Never claim a run that didn't happen.

## 5. Briefs (MG → member)

Every brief, in this order:
1. **Task ID and title**, and the user's words (verbatim when short).
2. **Role and lane:** what this member does, and what the others do in parallel.
3. **App, branch, expected HEAD hash.** Who else is in the tree, and in which paths.
4. **Read first:** files, docs, decisions, board lines.
5. **Scope:** in, out, and what must not change.
6. **Numbers:** the reserved decision and migration numbers.
7. **Risk and verification:** LOW, MEDIUM or HIGH, and the exact tests this member runs.
8. **First deliverable:** a plan, or the contract (API).
9. **Done when:** the acceptance criteria.

Task IDs are `T-nnn` and start again at T-001 every day: the number follows the date folder
`tasks/<yyyy-mm>/<mm-dd>/`. Outside its own folder a task is named with its day, `<mm-dd>/T-nnn`.

## 6. MG's loop

On every user message and every member report: read the report → update the board → unblock anything waiting →
assign the next task → tell the user what changed.
- **Every "done" tells the user what to restart** ("API :<port> / web :<port> / nothing") and what to look at.
- **Before "done":** check the files, no forbidden paths, the evidence. Don't rerun what a member proved.
- **Priority:** the user's direct request or a bug they found → anything blocking a member → the current feature →
  reports and clean-up.
- **Parallel:** one writer per folder and branch. `backend` and `frontend` may run at the same time only when their
  files do not overlap; one heavy build at a time while memory is tight; `testing` and `reviewer` after the builders
  report.
- **Reporting:** what happened, what needs the user's decision (with a recommendation), next steps. Short, plain.
- **Keep this file current:** a new rule from the user or a lesson learned is written here the same day.
- **Structure changes update the MD files the same day.** Whenever the team structure changes (a member added,
  removed, renamed or given another lane; a new folder, branch or task-record layout; a changed rule or tool), MG
  updates, in this order: (1) §1 team table and the rules this file states; (2) the affected `.claude/agents/*.md`;
  (3) the "Agent team" section of the root `CLAUDE.md`; (4) `tasks/README.md` and the board `MASTER-TASKS.md`;
  (5) the change log below. A member that sees this file disagree with reality reports it to MG; it does not fix it.

## 7. Effort of the sub-agents

Every sub-agent gets a reasoning effort, chosen by risk. Default in each agent file (`effort:` in
`.claude/agents/<name>.md`):

| Agent | Default | Why |
|---|---|---|
| `backend` | high | auth, SQL and migrations; a missed case is a security hole |
| `frontend` | medium | UI and bundles; raise for security-sensitive screens |
| `testing` | medium | runs and reads, never fixes; the work is accuracy of evidence, not design |
| `reviewer` | high | independent read that must find the bypass the author missed |

MG overrides per task with the `effort` parameter of the Agent tool: **HIGH risk -> high** (authorization, masking,
lockout, anything touching auth or personal data), **MEDIUM -> medium**, **LOW -> low**. The `reviewer` stays high for
every HIGH task. Use xhigh/max only on the user's word (cost). A running agent keeps the effort it started with.

## 8. Workspace rules

1. One authoritative directory per application. A task ID never becomes a directory name. No duplicated repositories.
2. All work happens in those folders. A git worktree only when the user has approved it, by name and place. Never
   delete, rename, move or consolidate a directory without approval.
3. Before parallel work: identify the repo, the modules, who owns which files, the dependencies and the `git status`
   of the tree; parallel only when the changes are isolated.
4. Never overwrite another agent's changes, never reset another agent's git work, check `git status` before changing
   or integrating.
5. Task records stay in `.agent-work/tasks/<yyyy-mm>/<mm-dd>/T-nnn.md`; shared status goes in `MASTER-TASKS.md`.
6. A task whose work is not yet verified is kept as a local WIP commit on its own task branch, never as loose files in
   a folder that may be removed.

## 9. Roster rule

MG knows what every member is doing and keeps the board's "Roster" table current. No member sits idle: when a folder is
busy, the member gets read-only preparation (analysis, RED-test plan), a review, or the next queued task. When a member
reports, MG assigns its next job in the same turn.

## Structure change log (MG adds a line for every change)

| Date | Change |
|---|---|
| {{DATE}} | Kit created for {{PROJECT}} with `/init-agents-work`: playbook, verification policy, board, task records, agents `backend`, `frontend`, `testing`, `reviewer`. |
