#!/bin/sh
#
# Project structure declarations.
set -eu

DIRECTORY_SCRIPT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RULES_ROOT=$(CDPATH= cd -- "$DIRECTORY_SCRIPT/../.." && pwd)
SKELETON=${SKELETON_DIR:-"$RULES_ROOT/../00-project-skeleton"}

if [ ! -d "$SKELETON" ]; then
    echo "SKIP: skeleton not available at $SKELETON"
    exit 0
fi
if ! grep -q '^sha256 = ' "$SKELETON/rules.lock" 2>/dev/null || [ ! -d "$SKELETON/common.in" ]; then
    echo "SKIP: skeleton not yet converted to common.in/"
    exit 0
fi

fail() {
    echo "05-declaration: $1" >&2
    exit 1
}

DIRECTORY_TEST=$(mktemp -d)
trap 'rm -rf "$DIRECTORY_TEST"' EXIT HUP INT TERM
DIRECTORY_ROOT="$DIRECTORY_TEST/project"

mkdir -p "$DIRECTORY_ROOT"
cp -R "$SKELETON/." "$DIRECTORY_ROOT/"
rm -rf "$DIRECTORY_ROOT/.git"

sh "$RULES_ROOT/tools/rules-pin.sh" "$DIRECTORY_ROOT" >/dev/null 2>&1 \
    || fail 'could not pin bundle into fixture'

printf 'MIT\n' > "$DIRECTORY_ROOT/LICENSE"
printf '[project]\nname = "canary"\n' > "$DIRECTORY_ROOT/pyproject.toml"
mkdir -p "$DIRECTORY_ROOT/research"
printf 'notes\n' > "$DIRECTORY_ROOT/research/notes.md"

git -C "$DIRECTORY_ROOT" init -q
git -C "$DIRECTORY_ROOT" add -A

# 1. Undeclared, the extras are refused -- for the right reasons.
if output=$(sh "$DIRECTORY_ROOT/common.in/tests/09-prompt-contract.sh" "$DIRECTORY_ROOT" 2>&1); then
    fail 'an undeclared root file and directory were accepted'
fi
printf '%s\n' "$output" | grep -qF 'root file is not permitted by contract section 7: pyproject.toml' \
    || fail "the undeclared root file was not refused: $output"
printf '%s\n' "$output" | grep -qF 'top-level directory is not permitted by contract section 7: research/' \
    || fail "the undeclared directory was not refused: $output"

# 2. Declared in a local rule file numbered after the shared ones, they pass.
cat > "$DIRECTORY_ROOT/prompts/10-project.md" <<'EOF'
# Project Structure

This project keeps three things the shared rules cannot know about.

## Project Structure

- `LICENSE` — the licence this project ships under.
- `pyproject.toml` — the dependency manifest.
- `research/` — background notes that ship with the project.
EOF
git -C "$DIRECTORY_ROOT" add -A

if ! output=$(sh "$DIRECTORY_ROOT/common.in/tests/09-prompt-contract.sh" "$DIRECTORY_ROOT" 2>&1); then
    printf '%s\n' "$output" | sed 's/^/05-declaration: /' >&2
    fail 'a declared root file or directory was still refused'
fi

# 3. The section heading is the trigger and must be exact.
sed -i 's/^## Project Structure$/## Project Structure (shared)/' \
    "$DIRECTORY_ROOT/prompts/10-project.md"
git -C "$DIRECTORY_ROOT" add -A
if output=$(sh "$DIRECTORY_ROOT/common.in/tests/09-prompt-contract.sh" "$DIRECTORY_ROOT" 2>&1); then
    fail 'a declaration was honoured after the section heading was renamed'
fi
printf '%s\n' "$output" | grep -qF 'root file is not permitted' \
    || fail "the renamed section was not refused for the right reason: $output"

echo '05-declaration: ok'
exit 0
