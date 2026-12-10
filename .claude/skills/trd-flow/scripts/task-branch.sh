#!/bin/sh
# macOS / Linux launcher for task-branch.ps1 (same actions and options), e.g.:
#   sh .claude/skills/trd-flow/scripts/task-branch.sh status
# Needs PowerShell 7 (pwsh):  macOS: brew install --cask powershell   Linux: https://aka.ms/install-powershell
DIR=$(cd "$(dirname "$0")" && pwd)
if command -v pwsh >/dev/null 2>&1; then
    exec pwsh -NoProfile -File "$DIR/task-branch.ps1" "$@"
fi
echo "task-branch: PowerShell 7 (pwsh) is not installed." >&2
echo "  macOS: brew install --cask powershell" >&2
echo "  Linux: https://aka.ms/install-powershell" >&2
exit 127
