# Task records

One file per task: `<yyyy-mm>/<mm-dd>/T-nnn.md`, in the folder of the day the task was opened. Task numbers restart at
`T-001` every day; outside its own folder a task is named `<mm-dd>/T-nnn`. MG keeps these files; members never edit them.

## Template

```markdown
# <mm-dd>/T-nnn — <title>

- **Opened:** <date> · **Risk:** LOW | MEDIUM | HIGH · **Branch:** <task branch> · **Base:** <hash>
- **User's words:** <verbatim when short>

## Brief sent
<scope in / out, numbers reserved, verification the member runs>

## Acceptance criteria
| AC | Result | Evidence (file:line, test, command) |
|---|---|---|

## Reports received
### <member> — <time>
<status block as reported, then MG's check of it>

## Commit and merge
- Commit: <hash> on <task branch> · pushed: yes/no
- Merged into <integration branch>: <hash> · pushed: yes/no

## Follow-ups
<neighbouring findings, copied to the board>
```

## Index

| Date | Task | Title | Risk | State |
|---|---|---|---|---|
| — | | | | |
