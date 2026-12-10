#!/bin/sh
# WeADP agent team kit - installer for macOS and Linux.
#
# Run it IN YOUR PROJECT FOLDER; it adds the kit to that folder's .claude/ and nothing else:
#   cd ~/work/your-project
#   curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh
#
# Writes only:  .claude/skills/  (setup-we-adp-dev, init-agents-work, save-trds-to-tasks, developer-mcp)
#               .claude/agents/  (backend, frontend, testing, reviewer)
# If .claude/ already exists, the kit is ADDED to it: an existing file is never replaced, nothing is deleted.
# .agent-work/ and CLAUDE.md are created later by running /setup-we-adp-dev in Claude Code.
#
# Options (after "sh -s --"):
#   --target DIR    install into DIR instead of the current folder
#   --project NAME  project name used in the agent files (default: WeADP)
#   --global        skills for your user only (~/.claude/skills), no project
#   --ref REF       branch or tag of the kit (default: main)
# Env: WEADP_HOME (default ~/.weadp-dev-agent), CLAUDE_HOME (default ~/.claude)
set -e

REPO="https://github.com/dev-encode/weadp-dev-agent.git"
REF="${WEADP_REF:-main}"
KIT="${WEADP_HOME:-$HOME/.weadp-dev-agent}"
CLAUDE_HOME_DIR="${CLAUDE_HOME:-$HOME/.claude}"
TARGET="${WEADP_TARGET:-}"
PROJECT="${WEADP_PROJECT:-WeADP}"
GLOBAL="${WEADP_GLOBAL:-}"

while [ $# -gt 0 ]; do
    case "$1" in
        --target)  TARGET="$2"; shift 2 ;;
        --project) PROJECT="$2"; shift 2 ;;
        --global)  GLOBAL=1; shift ;;
        --ref)     REF="$2"; shift 2 ;;
        *) echo "WeADP kit: unknown option $1 (use --target DIR, --project NAME, --global, --ref REF)" >&2; exit 2 ;;
    esac
done

# ---- where to install ----
if [ "$GLOBAL" = "1" ]; then
    CLAUDE_DIR="$CLAUDE_HOME_DIR"
else
    [ -n "$TARGET" ] || TARGET="$PWD"
    [ -d "$TARGET" ] || { echo "WeADP kit: folder not found: $TARGET" >&2; exit 1; }
    TARGET=$(cd "$TARGET" && pwd)
    case "$TARGET" in
        "$HOME"|/|/tmp|/usr|/usr/*|/bin|/etc|/System|/System/*|/Applications)
            echo "WeADP kit: '$TARGET' is not a project folder." >&2
            echo "  cd into your project folder and run the command again," >&2
            echo "  or add --global to install the skills for your user only." >&2
            exit 1 ;;
    esac
    CLAUDE_DIR="$TARGET/.claude"
fi

command -v git >/dev/null 2>&1 || { echo "WeADP kit: git is required (macOS: xcode-select --install)." >&2; exit 1; }

# ---- download or update the kit ----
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
KIT_SKILLS="$KIT/.claude/skills"
echo "Adding the WeADP kit ($REF @ $COMMIT) to $CLAUDE_DIR"

ADDED=0; KEPT=0
LIST=$(mktemp)
# ---- skills: copy only files that are missing ----
for s in setup-we-adp-dev init-agents-work save-trds-to-tasks developer-mcp; do
    a=0; k=0
    (cd "$KIT_SKILLS/$s" && find . -type f) > "$LIST"
    while IFS= read -r f; do
        f=${f#./}
        if [ -e "$CLAUDE_DIR/skills/$s/$f" ]; then k=$((k + 1)); continue; fi
        mkdir -p "$(dirname "$CLAUDE_DIR/skills/$s/$f")"
        cp "$KIT_SKILLS/$s/$f" "$CLAUDE_DIR/skills/$s/$f"
        a=$((a + 1))
    done < "$LIST"
    ADDED=$((ADDED + a)); KEPT=$((KEPT + k))
    printf '  skills/%-20s %s added, %s kept\n' "$s" "$a" "$k"
done
rm -f "$LIST"

# ---- agents (project install only): fill in the project name, never replace ----
if [ "$GLOBAL" != "1" ]; then
    mkdir -p "$CLAUDE_DIR/agents"
    for n in backend frontend testing reviewer; do
        d="$CLAUDE_DIR/agents/$n.md"
        if [ -e "$d" ]; then KEPT=$((KEPT + 1)); printf '  %-27s kept (already there)\n' "agents/$n.md"; continue; fi
        sed "s/{{PROJECT}}/$PROJECT/g" "$KIT_SKILLS/init-agents-work/templates/agents/$n.md" > "$d"
        ADDED=$((ADDED + 1))
        printf '  %-27s added\n' "agents/$n.md"
    done
fi
echo "Done: $ADDED files added, $KEPT existing files left unchanged. Nothing outside .claude was touched."

echo ""
echo "Next:"
echo "  1. Restart Claude Code (or open a new session) in this folder so it loads the agents and skills."
echo "  2. Run  /setup-we-adp-dev  to create .agent-work and the CLAUDE.md sections."
echo "     (On macOS/Linux that step needs PowerShell 7: brew install --cask powershell)"
echo "  3. With the developer MCP server connected, say  list my trd"
[ "$GLOBAL" = "1" ] || echo "  Commit .claude/ so the team shares it."
