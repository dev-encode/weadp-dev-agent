#!/bin/sh
# macOS / Linux launcher for init-agent-work.ps1 (same options, e.g. -FirstTask -WithLayout -WithTrdSkills -DryRun).
# Needs PowerShell 7 (pwsh):  macOS: brew install --cask powershell   Linux: https://aka.ms/install-powershell
# Usage:  sh .claude/skills/init-agents-work/scripts/init-agent-work.sh -FirstTask -WithLayout -WithTrdSkills
DIR=$(cd "$(dirname "$0")" && pwd)
if command -v pwsh >/dev/null 2>&1; then
    exec pwsh -NoProfile -File "$DIR/init-agent-work.ps1" "$@"
fi
echo "init-agent-work: PowerShell 7 (pwsh) is not installed." >&2
echo "  macOS: brew install --cask powershell" >&2
echo "  Linux: https://aka.ms/install-powershell" >&2
exit 127
