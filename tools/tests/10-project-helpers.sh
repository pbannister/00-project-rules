#!/bin/sh
#
# Project-helpers contract: the shared helper exports PROJECT_ROOT before it
# sources tests/lib/project_helpers.sh, so an extension reads the repository
# root from the variable instead of re-deriving it from $0, which points one
# level down for a test under tests/ but two for a shared test under
# common.in/tests/.
set -eu

DIRECTORY_SCRIPT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RULES_ROOT=$(CDPATH= cd -- "$DIRECTORY_SCRIPT/../.." && pwd)

fail() {
    echo "10-project-helpers: $1" >&2
    exit 1
}

DIRECTORY_TEST=$(mktemp -d)
trap 'rm -rf "$DIRECTORY_TEST"' EXIT HUP INT TERM

mkdir -p "$DIRECTORY_TEST/tests/lib" "$DIRECTORY_TEST/common.in/tests"
cat > "$DIRECTORY_TEST/tests/lib/project_helpers.sh" <<EOF
printf '%s\n' "\${PROJECT_ROOT:-unset}" > "\$OUTPUT_FILE"
EOF
: > "$DIRECTORY_TEST/common.in/tests/x.sh"
: > "$DIRECTORY_TEST/tests/y.sh"

FILE_SHARED="$RULES_ROOT/tests/lib/test_helpers.sh"

# A shared test under common.in/tests/ sources the helper with $0 two levels
# below the root; PROJECT_ROOT must still name the repository root.
OUTPUT_FILE="$DIRECTORY_TEST/out-shared" \
    sh -c ". '$FILE_SHARED'" "$DIRECTORY_TEST/common.in/tests/x.sh" >/dev/null 2>&1 || true
value_shared=$(cat "$DIRECTORY_TEST/out-shared" 2>/dev/null || echo unset)
[ "$value_shared" = "$DIRECTORY_TEST" ] \
    || fail "shared caller saw PROJECT_ROOT='$value_shared', expected $DIRECTORY_TEST"

# A local test under tests/ sources it one level below the root; same root.
OUTPUT_FILE="$DIRECTORY_TEST/out-local" \
    sh -c ". '$FILE_SHARED'" "$DIRECTORY_TEST/tests/y.sh" >/dev/null 2>&1 || true
value_local=$(cat "$DIRECTORY_TEST/out-local" 2>/dev/null || echo unset)
[ "$value_local" = "$DIRECTORY_TEST" ] \
    || fail "local caller saw PROJECT_ROOT='$value_local', expected $DIRECTORY_TEST"

echo '10-project-helpers: ok'
exit 0
