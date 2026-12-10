#!/bin/sh
# WeADP agent team kit - installer for macOS and Linux.
#
#   curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh
#   curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh -s -- --target ~/work/team-root
#
# Options:  --target DIR   also set up this project right away (needs PowerShell 7: brew install --cask powershell)
#           --ref REF      branch or tag of the kit (default: main)
# Env:      WEADP_HOME (default ~/.weadp-dev-agent), CLAUDE_HOME (default ~/.claude)
#
# What it does: clones or updates the kit, installs its skills into ~/.claude/skills (so /setup-we-adp-dev,
# /init-agents-work, /developer-mcp and "list my trd" work in every project), and, with --target, runs the setup
# for that project. It replaces only skill folders it installed itself; it never touches project files that exist.
set -e

REPO="https://github.com/dev-encode/weadp-dev-agent.git"
REF="${WEADP_REF:-main}"
KIT="${WEADP_HOME:-$HOME/.weadp-dev-agent}"
CLAUDE="${CLAUDE_HOME:-$HOME/.claude}"
TARGET="${WEADP_TARGET:-}"
MARKER=".weadp-kit"

while [ $# -gt 0 ]; do
    case "$1" in
        --target) TARGET="$2"; shift 2 ;;
        --ref)    REF="$2"; shift 2 ;;
        -h|--help) sed -n '2,14p' "$0" 2>/dev/null || true; exit 0 ;;
        *) echo "WeADP kit: unknown option $1" >&2; exit 2 ;;
    esac
done

command -v git >/dev/null 2>&1 || { echo "WeADP kit: git is required (macOS: xcode-select --install)." >&2; exit 1; }

if [ -d "$KIT/.git" ]; then
    echo "Updating the kit in $KIT ($REF)"
    git -C "$KIT" fetch --quiet --depth 1 origin "$REF" && git -C "$KIT" checkout --quiet --force FETCH_HEAD || {
        echo "WeADP kit: could not get branch '$REF'. Check the branch name and your network." >&2; exit 1; }
else
    echo "Downloading the kit to $KIT ($REF)"
    git clone --quiet --depth 1 --branch "$REF" "$REPO" "$KIT" || {
        echo "WeADP kit: could not get branch '$REF' of $REPO. Check the branch name and your network." >&2; exit 1; }
fi
COMMIT=$(git -C "$KIT" rev-parse --short HEAD)

DEST="$CLAUDE/skills"
mkdir -p "$DEST"
for s in setup-we-adp-dev init-agents-work save-trds-to-tasks developer-mcp; do
    if [ -d "$DEST/$s" ] && [ ! -f "$DEST/$s/$MARKER" ]; then
        echo "  = skipped $s (a skill with this name exists and was not installed by the kit)"
        continue
    fi
    rm -rf "$DEST/$s"
    cp -R "$KIT/.claude/skills/$s" "$DEST/$s"
    echo "installed by the WeADP kit installer, $REF @ $COMMIT" > "$DEST/$s/$MARKER"
    echo "  + $s"
done
echo "Installed the WeADP kit $REF @ $COMMIT into $DEST"

if [ -n "$TARGET" ]; then
    echo ""
    echo "Setting up $TARGET"
    sh "$KIT/.claude/skills/init-agents-work/scripts/init-agent-work.sh" -Target "$TARGET" \
        -FirstTask -WithLayout -WithTrdSkills -Command install.sh \
        || echo "Project setup did not run (see above). The skills are installed; set up the project later with /setup-we-adp-dev."
fi

echo ""
echo "Next:"
echo "  1. Restart Claude Code (or open a new session) so it loads the skills."
echo "  2. In your team root, run  /setup-we-adp-dev  (or /init-agents-work for another project)."
echo "  3. With the developer MCP server connected, say  list my trd"
echo "Update later: run the same install command again."
