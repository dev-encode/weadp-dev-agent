# Agent Team Execution & Verification Policy

> Binding for every agent and for the Manager. TEAM-PLAYBOOK.md points here.

## 1. Primary Objective

Optimize development speed without sacrificing code quality.

Agents must avoid unnecessary testing, rebuilding, and verification of unrelated backend and frontend components.

**Core principle: Verify only what has changed and what could be affected by that change.**

Do not automatically execute a complete backend and frontend build after every task.

## 2. Manager Agent Responsibilities

Before delegating a task, the Manager Agent must:

1. Understand the requested change.
2. Identify affected files, modules, APIs, and dependencies.
3. Classify the task risk: LOW, MEDIUM, or HIGH.
4. Define the required verification scope.
5. Tell each assigned agent exactly what to test.
6. Avoid duplicate testing between agents.
7. Review evidence and results before marking the task complete.

The Manager Agent must not independently rerun all tests if the responsible agent has already provided sufficient
verification evidence.

## 3. Risk-Based Verification

### LOW RISK
Examples: text changes, UI styling, simple component changes, small validation adjustments, documentation changes.

Required: inspect changed files; run relevant lightweight checks; run targeted tests if applicable.

Do NOT run: full Gradle build; full Next.js production build; full backend and frontend integration tests.

### MEDIUM RISK
Examples: service logic changes, repository changes, API changes, frontend state management, component behavior changes.

Required: run affected unit tests; compile affected backend modules where applicable; run relevant frontend checks;
verify affected API or integration behavior.

Do NOT automatically run unrelated application builds.

### HIGH RISK
Examples: authentication and authorization, database schema changes, shared API contracts, security-sensitive changes,
cross-module architecture changes, major dependency or configuration changes.

Required: run relevant module tests; verify dependent components; run broader integration tests; run full builds when
justified by the change.

## 4. Backend Agent Rules (Spring Boot / Gradle)

- Identify the affected Gradle module first.
- Prefer targeted tests over the entire test suite.
- Prefer incremental compilation.
- Reuse the Gradle daemon.
- Avoid unnecessary clean builds.
- Do not rebuild unrelated modules.
- Do not run the entire Gradle test suite for a small isolated fix.
- Run full Gradle build at integration or release checkpoints.

Only use actual project test classes and module names.

## 5. Frontend Agent Rules (Next.js / TypeScript)

- Identify changed components and dependencies.
- Run targeted ESLint checks.
- Run relevant unit tests.
- Run TypeScript checks when appropriate.
- Do not run a complete production build for every UI adjustment.
- Do not run Next.js builds for backend-only changes.
- Run the full production build at meaningful integration checkpoints.

Use the project's existing package manager and scripts.

## 6. Cross-Agent Coordination

- Backend Agent verifies backend changes.
- Frontend Agent verifies frontend changes.
- Manager Agent coordinates integration verification.
- Do not let multiple agents execute duplicate full builds.
- Avoid concurrent resource-intensive builds.
- Reuse existing successful verification results when the code has not changed.
- If one agent modifies shared files, notify other affected agents.

## 7. Full Verification Triggers

Run full backend and frontend verification when:

1. A major feature is completed.
2. An API contract changes and dependent frontend behavior must be verified.
3. Shared architecture or configuration changes.
4. Database or authentication changes require broader integration.
5. A release candidate is prepared.
6. A targeted test identifies a broader regression.

Full verification is NOT required after every small task.

## 8. Task Completion Report

Every agent must report:

- Files changed.
- What was implemented.
- Tests executed.
- Build commands executed, if any.
- Verification results.
- Known issues or unverified risks.

If a full build was not executed, state why.

Never claim that a full build or test suite passed when it was not executed.

## 9. Execution Priority

1. Understand the task.
2. Make the smallest appropriate code change.
3. Run the smallest relevant verification.
4. Inspect the changes.
5. Report results.
6. Escalate verification only when necessary.

**Success means delivering correct changes efficiently, not executing the maximum number of tests.**

---

## How this applies in this project

**Status: TEMPLATE.** The commands below are generic Gradle/pnpm templates for this stack. Before the first task,
Testing checks them against the real project folders and module names, and MG replaces every `TBD` and every name
that does not exist. Run backend commands from the backend folder, frontend commands from the frontend folder
(see TEAM-PLAYBOOK §0).

### Backend (Gradle, Java 17, JUnit Platform)
| Need | Command |
|---|---|
| One test class | `./gradlew :<module>:test --tests "<fully.qualified.TestClass>"` |
| One test method | `./gradlew :<module>:test --tests "*TestClass.someMethod"` |
| Compile a module (no tests) | `./gradlew :<module>:compileJava :<module>:compileTestJava` |
| Module tests | `./gradlew :<module>:test` |
| Push check (build only) | `./gradlew build -x test` |
| Full suite (HIGH push) | `./gradlew test` |

- A change in a shared library module is verified in every module that uses the touched class.
- Tests marked Testcontainers need **Docker running**. No Docker: report BLOCKED, never skip.
- Migrations live in one folder only. Next free number: {{NEXT_MIGRATION}}.

### Frontend (pnpm + Turborepo, Next.js)
| Need | Command |
|---|---|
| Type-check one app | `pnpm --filter <@scope/app> type-check` |
| Lint one app | `pnpm --filter <@scope/app> lint` |
| Shared packages | `pnpm type-check` (all) |
| Push check | `pnpm --filter <@scope/app> build`, by Testing, in the authoritative app folder, with MG's go |

- If an app sets `typescript.ignoreBuildErrors: true`, **a successful `next build` proves nothing about types.** Always
  run `type-check` separately before saying a change is clean.
- If an app has no `test` script, `pnpm test` runs nothing. Do not report it as a pass.
- Message bundles: `en` and `ko`, kept in parity in the same change.

### Known baseline failures
None recorded yet. Testing measures the baseline on the branch HEAD before the first task and MG writes it here.
Report a baseline failure, never chase it.
