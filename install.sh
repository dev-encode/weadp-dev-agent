#!/bin/sh
# WeADP agent team kit - installer for macOS and Linux.
#
# Run it IN YOUR PROJECT FOLDER; it adds the kit to that folder's .claude/ and nothing else:
#   cd ~/work/your-project
#   curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh
#
# Update to the newest kit (same folder):
#   curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh -s -- --update
#
# Writes only:  .claude/skills/  (setup-we-adp-dev, init-agents-work, save-trds-to-tasks, developer-mcp,
#               trd-flow, task-status, weadp-help)
#               .claude/agents/  (backend, frontend, testing, reviewer)
# Install adds missing files only. --update also replaces kit files you have NOT changed (their content matches a
# version the kit shipped). A file you changed, or your own file, is never replaced; nothing is ever deleted.
# .agent-work/ and CLAUDE.md are created later by running /setup-we-adp-dev in Claude Code.
#
# Options (after "sh -s --"):
#   --update        update kit files you have not changed
#   --target DIR    install into DIR instead of the current folder
#   --project NAME  project name used in the agent files (default: WeADP)
#   --global        skills for your user only (~/.claude/skills), no project
#   --ref REF       branch or tag of the kit (default: main)
# Env: WEADP_REPO (kit repository), WEADP_HOME (default ~/.weadp-dev-agent), CLAUDE_HOME (default ~/.claude)
set -e

REPO="${WEADP_REPO:-https://github.com/dev-encode/weadp-dev-agent.git}"
REF="${WEADP_REF:-main}"
KIT="${WEADP_HOME:-$HOME/.weadp-dev-agent}"
CLAUDE_HOME_DIR="${CLAUDE_HOME:-$HOME/.claude}"
TARGET="${WEADP_TARGET:-}"
PROJECT="${WEADP_PROJECT:-WeADP}"
GLOBAL="${WEADP_GLOBAL:-}"
UPDATE="${WEADP_UPDATE:-}"

while [ $# -gt 0 ]; do
    case "$1" in
        --update)  UPDATE=1; shift ;;
        --target)  TARGET="$2"; shift 2 ;;
        --project) PROJECT="$2"; shift 2 ;;
        --global)  GLOBAL=1; shift ;;
        --ref)     REF="$2"; shift 2 ;;
        *) echo "WeADP kit: unknown option $1 (use --update, --target DIR, --project NAME, --global, --ref REF)" >&2; exit 2 ;;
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

# ---- download or update the kit (full history: needed to recognise files you have not changed) ----
if [ -d "$KIT/.git" ]; then
    echo "Updating the kit in $KIT ($REF)"
    if [ "$(git -C "$KIT" rev-parse --is-shallow-repository 2>/dev/null)" = "true" ]; then
        git -C "$KIT" fetch --quiet --unshallow origin || true
    fi
    git -C "$KIT" fetch --quiet origin "$REF" && git -C "$KIT" checkout --quiet --force FETCH_HEAD || {
        echo "WeADP kit: could not get branch '$REF'. Check the branch name and your network." >&2; exit 1; }
else
    echo "Downloading the kit to $KIT ($REF)"
    git clone --quiet --branch "$REF" "$REPO" "$KIT" || {
        echo "WeADP kit: could not get branch '$REF' of $REPO. Check the branch name and your network." >&2; exit 1; }
fi
COMMIT=$(git -C "$KIT" rev-parse --short HEAD)
KIT_SKILLS="$KIT/.claude/skills"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
# every version of every kit file ever shipped ("path blob" lines), and the current one
git -C "$KIT" log --format= --raw --no-abbrev --no-renames HEAD -- .claude/skills \
    | awk -F'\t' '{ split($1, m, " "); if (m[4] !~ /^0+$/) print $2 " " m[4] }' | sort -u > "$TMP/history"
git -C "$KIT" ls-tree -r HEAD -- .claude/skills | awk -F'\t' '{ split($1, m, " "); print $2 " " m[3] }' > "$TMP/current"

if [ "$UPDATE" = "1" ]; then echo "Updating the WeADP kit ($REF @ $COMMIT) in $CLAUDE_DIR"
else echo "Adding the WeADP kit ($REF @ $COMMIT) to $CLAUDE_DIR"; fi

ADDED=0; UPDATED=0; SAME=0; KEPT=0; OUTDATED=0
: > "$TMP/kept"

# ---- skills ----
for s in setup-we-adp-dev init-agents-work save-trds-to-tasks developer-mcp trd-flow task-status weadp-help; do
    [ -d "$KIT_SKILLS/$s" ] || continue   # an older kit version without this skill
    a=0; u=0; k=0
    (cd "$KIT_SKILLS/$s" && find . -type f) > "$TMP/list"
    while IFS= read -r f; do
        f=${f#./}
        kitrel=".claude/skills/$s/$f"
        d="$CLAUDE_DIR/skills/$s/$f"
        if [ ! -e "$d" ]; then
            mkdir -p "$(dirname "$d")"; cp "$KIT_SKILLS/$s/$f" "$d"; a=$((a + 1)); continue
        fi
        blob=$(git -C "$KIT" hash-object --path="$kitrel" -- "$d")
        if grep -qxF "$kitrel $blob" "$TMP/current"; then SAME=$((SAME + 1)); continue; fi
        if grep -qxF "$kitrel $blob" "$TMP/history"; then
            if [ "$UPDATE" = "1" ]; then cp "$KIT_SKILLS/$s/$f" "$d"; u=$((u + 1)); else OUTDATED=$((OUTDATED + 1)); fi
            continue
        fi
        k=$((k + 1)); echo "skills/$s/$f" >> "$TMP/kept"
    done < "$TMP/list"
    ADDED=$((ADDED + a)); UPDATED=$((UPDATED + u)); KEPT=$((KEPT + k))
    printf '  skills/%-20s %s added, %s updated, %s kept as you have it\n' "$s" "$a" "$u" "$k"
done

# ---- agents (project install only): project name filled in ----
render() { sed "s/{{PROJECT}}/$PROJECT/g"; }
if [ "$GLOBAL" != "1" ]; then
    mkdir -p "$CLAUDE_DIR/agents"
    for n in backend frontend testing reviewer; do
        tplrel=".claude/skills/init-agents-work/templates/agents/$n.md"
        d="$CLAUDE_DIR/agents/$n.md"
        render < "$KIT/$tplrel" > "$TMP/new"
        if [ ! -e "$d" ]; then
            cp "$TMP/new" "$d"; ADDED=$((ADDED + 1)); printf '  %-27s added\n' "agents/$n.md"; continue
        fi
        tr -d '\r' < "$d" > "$TMP/cur"
        if cmp -s "$TMP/cur" "$TMP/new"; then SAME=$((SAME + 1)); printf '  %-27s up to date\n' "agents/$n.md"; continue; fi
        pristine=0
        for b in $(grep "^$tplrel " "$TMP/history" | cut -d' ' -f2); do
            git -C "$KIT" cat-file -p "$b" | render > "$TMP/old"
            if cmp -s "$TMP/cur" "$TMP/old"; then pristine=1; break; fi
        done
        if [ $pristine = 1 ] && [ "$UPDATE" = "1" ]; then
            cp "$TMP/new" "$d"; UPDATED=$((UPDATED + 1)); printf '  %-27s updated\n' "agents/$n.md"
        elif [ $pristine = 1 ]; then
            OUTDATED=$((OUTDATED + 1)); printf '  %-27s newer version available\n' "agents/$n.md"
        else
            KEPT=$((KEPT + 1)); echo "agents/$n.md" >> "$TMP/kept"; printf '  %-27s kept as you have it\n' "agents/$n.md"
        fi
    done
fi

echo "Done: $ADDED added, $UPDATED updated, $SAME already up to date, $KEPT kept as you have it. Nothing was deleted; nothing outside .claude was touched."
if [ -s "$TMP/kept" ]; then
    echo "Kept because they differ from every kit version (your changes or your own files):"
    sed 's/^/  = /' "$TMP/kept"
    echo "  To take the kit version of one of them, delete it and run the command again."
fi
if [ "$OUTDATED" -gt 0 ]; then
    echo ""
    echo "$OUTDATED kit file(s) you have not changed have a newer version. To update them:"
    echo "  curl -fsSL https://raw.githubusercontent.com/dev-encode/weadp-dev-agent/main/install.sh | sh -s -- --update"
fi

echo ""
echo "Next:"
echo "  1. Restart Claude Code (or open a new session) in this folder so it loads the agents and skills."
[ "$UPDATE" = "1" ] || echo "  2. Run  /setup-we-adp-dev  to create .agent-work and the CLAUDE.md sections."
[ "$UPDATE" = "1" ] || echo "     (On macOS/Linux that step needs PowerShell 7: brew install --cask powershell)"
echo "  With the developer MCP server connected, say  list my trd"
[ "$GLOBAL" = "1" ] || echo "  Commit .claude/ so the team shares it."
