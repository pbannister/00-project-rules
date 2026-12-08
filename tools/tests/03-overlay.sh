#!/bin/sh
#
# The local layer: extending is allowed, restating is not, deviations expire.
set -eu

DIRECTORY_SCRIPT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RULES_ROOT=$(CDPATH= cd -- "$DIRECTORY_SCRIPT/../.." && pwd)

fail() {
    echo "03-overlay: $1" >&2
    exit 1
}

DIRECTORY_TEST=$(mktemp -d)
trap 'rm -rf "$DIRECTORY_TEST"' EXIT HUP INT TERM

sh "$RULES_ROOT/tools/rules-pin.sh" "$DIRECTORY_TEST" >/dev/null 2>&1 \
    || fail 'rules-pin failed while building fixture'

shared_line=$(awk 'length($0) >= 40 {print; exit}' "$DIRECTORY_TEST/common.in/prompts/03-conventions.md")
[ -n "$shared_line" ] || fail 'no usable shared line in common.in/prompts/03-conventions.md'

# 1. A local file that merely extends the rules is accepted.
mkdir -p "$DIRECTORY_TEST/prompts"
cat > "$DIRECTORY_TEST/prompts/10-project.md" <<'EOF'
# Project Conventions

This project adds one rule of its own.
EOF
output=$(sh "$DIRECTORY_TEST/common.in/scripts/rules-check.sh" "$DIRECTORY_TEST") \
    || fail "an ordinary local file was rejected: $output"

# 2. A local file that copies a shared sentence is refused, and named.
printf '%s\n' "$shared_line" >> "$DIRECTORY_TEST/prompts/10-project.md"
if output=$(sh "$DIRECTORY_TEST/common.in/scripts/rules-check.sh" "$DIRECTORY_TEST" 2>&1); then
    fail 'a local file restating shared text was accepted'
fi
printf '%s\n' "$output" | grep -qF 'restates shared rule text' \
    || fail "the restatement was not explained: $output"
printf '%s\n' "$output" | grep -qF 'prompts/10-project.md' \
    || fail "the restatement did not name the file: $output"

# 3. A recorded deviation anchored on live text in common.in/ is accepted.
cat > "$DIRECTORY_TEST/prompts/10-project.md" <<'EOF'
# Project Conventions

This project adds one rule of its own.
EOF
cat > "$DIRECTORY_TEST/prompts/20-deviations.md" <<EOF
## DEVIATION: no published site

- anchor: common.in/prompts/03-conventions.md
- quote: $shared_line
- reason: this project produces no site, so the page rules do not apply
- review: 2027-01-01
EOF
output=$(sh "$DIRECTORY_TEST/common.in/scripts/rules-check.sh" "$DIRECTORY_TEST") \
    || fail "a valid deviation was rejected: $output"
printf '%s\n' "$output" | grep -qF '1 deviation' || fail "the deviation was not counted: $output"

# 4. A deviation whose anchor text is gone is stale, and the check says so.
sed -i 's/^- quote: .*/- quote: text that appears in no pinned file at all/' \
    "$DIRECTORY_TEST/prompts/20-deviations.md"
if output=$(sh "$DIRECTORY_TEST/common.in/scripts/rules-check.sh" "$DIRECTORY_TEST" 2>&1); then
    fail 'a stale deviation anchor was accepted'
fi
printf '%s\n' "$output" | grep -qF 'anchor is stale' \
    || fail "the stale anchor was not explained: $output"

# 5. A deviation may not anchor a local file that is not in the shared bundle.
cat > "$DIRECTORY_TEST/prompts/20-deviations.md" <<'EOF'
## DEVIATION: anchoring a local file

- anchor: prompts/10-project.md
- quote: This project adds one rule of its own.
- reason: an anchor must be checkable against a pinned version
- review: 2027-01-01
EOF
if output=$(sh "$DIRECTORY_TEST/common.in/scripts/rules-check.sh" "$DIRECTORY_TEST" 2>&1); then
    fail 'a deviation anchored on a local file was accepted'
fi
printf '%s\n' "$output" | grep -qF 'not a pinned shared file' \
    || fail "the unpinned anchor was not explained: $output"

echo '03-overlay: ok'
exit 0
