---
name: init-agents-work
description: Initialize the agent team kit (.agent-work playbook, verification policy, board, task records, and the backend/frontend/testing/reviewer sub-agents) in any project, asking only for what cannot be detected. Use when the user types /init-agents-work or asks to set up the agent team or .agent-work in a repo. Never overwrites existing files.
argument-hint: "[target folder] [project name]"
disable-model-invocation: true
---

# init-agents-work

Sets up the agent team kit in a target project. The work is done by the script
`scripts/init-agent-work.ps1` next to this file (call this folder `$SKILL`); the templates it uses are in
`$SKILL/templates/`. The script never overwrites a file, detects what it can, and writes `TBD` for the rest.

## Steps

1. **Target and name.** First argument = target folder (default: the current working directory). Second = project
   name (default: the folder name in readable form, e.g. `my-app` -> `MyApp`; ask once if it is not obvious).

2. **Preview.** Run the script with `-DryRun` and read its report (constants it detected, files it would create or
   skip):
   ```
   pwsh -NoProfile -File "$SKILL/scripts/init-agent-work.ps1" -Target "<target>" -Project "<name>" -DryRun
   ```
   Same script on every OS; pick the launcher for the machine:
   - **Windows:** the command above; without `pwsh`, `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ...`
     (Windows PowerShell 5.1 works too).
   - **macOS / Linux:** `sh "$SKILL/scripts/init-agent-work.sh" -Target "<target>" -Project "<name>" -DryRun`. It needs
     PowerShell 7; if it exits with 127, tell the user to install it (`brew install --cask powershell` on macOS) and
     stop.

3. **Ask only for gaps.** For constants the preview shows as `TBD` or got wrong (backend or frontend folder,
   integration branch, ports, migrations), ask with one `AskUserQuestion` call (max 4 questions). A value the user does
   not know stays `TBD`; never invent one.

4. **Run for real** with the answers as parameters: `-BackendDir`, `-FrontendDir` (folder with a trailing slash,
   relative to the target, e.g. `../my-backend/`), `-IntegrationBranch`, `-BranchPattern`, `-BackendPorts`,
   `-FrontendPorts`, `-MigrationsDir`, `-NextMigration`, and `-Command "/init-agents-work"`. Add `-FirstTask` to
   record the setup as `T-001`, `-WithLayout` for the "Repository Layout" section in `CLAUDE.md`, `-WithTrdSkills`
   if the project uses the developer portal.
   The script also adds `.agent-work/` to the target's `.gitignore` (the team keeps it local); pass `-NoGitignore`
   only if the user wants the board committed.

5. **Report** from the script's output, short: files created, files skipped, constants, `TBD`s left. Exit code 1 means
   a placeholder was left unreplaced: show the problem lines and stop. Next steps for the user: fill the `TBD`s in
   `.agent-work/TEAM-PLAYBOOK.md` §0, have `testing` check the commands in `VERIFICATION-POLICY.md`, review and commit
   `.claude/` and `CLAUDE.md` (the skill does not commit).

## Rules

- Do not commit, push, build or run tests. Do not touch the app folders.
- Do not edit the templates when initialising a project; they are the source. To change the kit for every project,
  edit `templates/` and say so.
- Never print secret values; the script does not read `.env*` files.
