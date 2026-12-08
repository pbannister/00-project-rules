#!/bin/sh
#
# End to end: the shared bundle imported into 00-project-skeleton is a
# conformant project.
set -eu

DIRECTORY_SCRIPT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RULES_ROOT=$(CDPATH= cd -- "$DIRECTORY_SCRIPT/../.." && pwd)
SKELETON=${SKELETON_DIR:-"$RULES_ROOT/../00-project-skeleton"}

if [ ! -d "$SKELETON" ]; then
    echo "SKIP: skeleton not available at $SKELETON"
    exit 0
fi
if [ ! -d "$SKELETON/common.in" ]; then
    echo "SKIP: skeleton not yet converted to common.in/"
    exit 0
fi

fail() {
    echo "04-skeleton-integration: $1" >&2
    exit 1
}

DIRECTORY_TEST=$(mktemp -d)
trap 'rm -rf "$DIRECTORY_TEST"' EXIT HUP INT TERM

cp -R "$SKELETON/." "$DIRECTORY_TEST/"
rm -rf "$DIRECTORY_TEST/.git" "$DIRECTORY_TEST/common.in"
mkdir -p "$DIRECTORY_TEST/common.in"
: > "$DIRECTORY_TEST/common.in/.gitkeep"

version=$(tr -d '[:space:]' < "$RULES_ROOT/VERSION")
pinned_version=$(sed -n 's/^version = //p' "$DIRECTORY_TEST/rules.lock" 2>/dev/null | head -n 1 | tr -d '[:space:]')
has_bundle_lock=0
if grep -q '^sha256 = ' "$DIRECTORY_TEST/rules.lock" 2>/dev/null; then
    has_bundle_lock=1
fi

if [ "$has_bundle_lock" -eq 0 ]; then
    echo "SKIP: skeleton not yet converted to bundle model"
    exit 0
fi

# Verify that the skeleton's rules-import.sh matches this repository's canonical copy.
cmp -s "$RULES_ROOT/tools/rules-import.sh" "$DIRECTORY_TEST/scripts/rules-import.sh" \
    || fail '00-project-skeleton/scripts/rules-import.sh differs from 00-project-rules/tools/rules-import.sh'

cp "$DIRECTORY_TEST/rules.lock" "$DIRECTORY_TEST/rules.lock.before"
sh "$RULES_ROOT/tools/rules-pin.sh" "$DIRECTORY_TEST" >/dev/null 2>&1 \
    || fail 'rules-pin into the skeleton failed'

if [ "$pinned_version" = "$version" ]; then
    cmp -s "$DIRECTORY_TEST/rules.lock.before" "$DIRECTORY_TEST/rules.lock" \
        || fail "skeleton pins $version but rules.lock digests changed"
fi
rm -f "$DIRECTORY_TEST/rules.lock.before"

sh "$DIRECTORY_TEST/common.in/scripts/rules-check.sh" "$DIRECTORY_TEST" >/dev/null \
    || fail 'the skeleton with imported common.in failed rules-check'

# The skeleton keeps only its own documents; the inherited set is imported.
[ -f "$DIRECTORY_TEST/common.in/documents/README.md" ] \
    || fail 'the skeleton did not import common.in/documents/README.md'
[ ! -f "$DIRECTORY_TEST/documents/00-pattern-of-interaction.md" ] \
    || fail 'the skeleton still tracks an inherited document in documents/'

if output=$(cd "$DIRECTORY_TEST" && sh common.in/tests/09-prompt-contract.sh 2>&1); then
    :
else
    printf '%s\n' "$output" | sed 's/^/04-skeleton-integration: /' >&2
    fail 'the shared validator rejected 00-project-skeleton with this bundle imported'
fi

if output=$(cd "$DIRECTORY_TEST" && sh common.in/tests/13-corpus-coverage.sh 2>&1); then
    :
else
    printf '%s\n' "$output" | sed 's/^/04-skeleton-integration: /' >&2
    fail 'corpus coverage failed against 00-project-skeleton'
fi

if [ -f "$DIRECTORY_TEST/scripts/context-budget.sh" ]; then
    if output=$(cd "$DIRECTORY_TEST" && sh scripts/context-budget.sh 2>&1); then
        :
    else
        printf '%s\n' "$output" | sed 's/^/04-skeleton-integration: /' >&2
        fail 'context-budget failed against 00-project-skeleton'
    fi
fi

echo '04-skeleton-integration: ok'
exit 0
