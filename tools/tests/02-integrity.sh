#!/bin/sh
#
# Integrity: a project whose common.in/ or rules.lock drifts is refused.
#
# Covers: an edited file in common.in/, a deleted file in common.in/, a file in
# common.in/ tracked in git, a missing rules.lock, a legacy un-converted
# rules.lock, and clean restoration via rules-import.sh --force.
set -eu

DIRECTORY_SCRIPT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RULES_ROOT=$(CDPATH= cd -- "$DIRECTORY_SCRIPT/../.." && pwd)
version=$(tr -d '[:space:]' < "$RULES_ROOT/VERSION")

fail() {
    echo "02-integrity: $1" >&2
    exit 1
}

expect_failure() {
    label=$1
    expected=$2
    shift 2
    if output=$("$@" 2>&1); then
        fail "$label: expected failure, got success: $output"
    fi
    printf '%s\n' "$output" | grep -qF "$expected" \
        || fail "$label: refusal did not say '$expected': $output"
}

DIRECTORY_TEST=$(mktemp -d)
trap 'rm -rf "$DIRECTORY_TEST"' EXIT HUP INT TERM

DIRECTORY_BUNDLE="$DIRECTORY_TEST/bundle"
sh "$RULES_ROOT/tools/rules-bundle.sh" --output-dir "$DIRECTORY_BUNDLE" >/dev/null
FILE_BUNDLE="$DIRECTORY_BUNDLE/project-rules-v$version.tar.gz"

new_project() {
    directory="$DIRECTORY_TEST/$1"
    mkdir -p "$directory"
    printf 'common.in/*\n!common.in/.gitkeep\n' > "$directory/.gitignore"
    sh "$RULES_ROOT/tools/rules-pin.sh" "$directory" --bundle "$FILE_BUNDLE" >/dev/null 2>&1 \
        || fail 'rules-pin failed while building fixture'
    printf '%s\n' "$directory"
}

DIRECTORY_A=$(new_project a)
DIRECTORY_B=$(new_project b)
DIRECTORY_C="$DIRECTORY_TEST/c"
DIRECTORY_D="$DIRECTORY_TEST/d"
mkdir -p "$DIRECTORY_C" "$DIRECTORY_D"

# 1. An edited file in common.in/ is drift, and rules-check names the file.
printf '\nlocal note\n' >> "$DIRECTORY_A/common.in/prompts/03-conventions.md"
expect_failure 'edited imported file' 'modified: common.in/prompts/03-conventions.md' \
    sh "$DIRECTORY_A/common.in/scripts/rules-check.sh" "$DIRECTORY_A"

# 2. A deleted file in common.in/ is reported as missing.
rm "$DIRECTORY_B/common.in/prompts/common/01-universal-rules.md"
expect_failure 'deleted imported file' 'missing: common.in/prompts/common/01-universal-rules.md' \
    sh "$DIRECTORY_B/common.in/scripts/rules-check.sh" "$DIRECTORY_B"

# 3. A project with no lock is refused outright.
expect_failure 'missing lock' 'no rules.lock' \
    sh "$RULES_ROOT/scripts/rules-check.sh" "$DIRECTORY_C"

# 4. A legacy un-converted lock is refused with a conversion hint.
printf 'version = 2026-10-22.1\n%064d  prompts/01-contract.md\n' 0 > "$DIRECTORY_D/rules.lock"
expect_failure 'legacy lock' 'rules-pin.sh --convert' \
    sh "$RULES_ROOT/scripts/rules-check.sh" "$DIRECTORY_D"

# 5. Force-Restore via rules-import --force restores conformance.
RULES_BUNDLE="$FILE_BUNDLE" sh "$DIRECTORY_A/scripts/rules-import.sh" "$DIRECTORY_A" --force >/dev/null \
    || fail 'rules-import --force failed'
sh "$DIRECTORY_A/common.in/scripts/rules-check.sh" "$DIRECTORY_A" >/dev/null \
    || fail 'project did not return to conformance after rules-import --force'

# 6. Tracking a file inside common.in/ (other than .gitkeep) is refused.
if command -v git >/dev/null 2>&1; then
    git -C "$DIRECTORY_A" init -q
    git -C "$DIRECTORY_A" add .gitignore rules.lock common.in/.gitkeep
    git -C "$DIRECTORY_A" add -f common.in/VERSION
    expect_failure 'tracked file in common.in' 'version-controlled: common.in/VERSION' \
        sh "$DIRECTORY_A/common.in/scripts/rules-check.sh" "$DIRECTORY_A"
fi

# 7. A customized inherited document must record the pinned version it was
#    customized from; missing, stale, and current markers.
DIRECTORY_E=$(new_project e)
mkdir -p "$DIRECTORY_E/documents"
FILE_DOC="$DIRECTORY_E/documents/06-project-pages.md"
printf '# Project Pages\n\n## How this project does it\n\n- local note.\n' > "$FILE_DOC"
expect_failure 'customized doc without marker' 'unrecorded customization' \
    sh "$DIRECTORY_E/common.in/scripts/rules-check.sh" "$DIRECTORY_E"
printf 'Customized from v9.9.9.\n' >> "$FILE_DOC"
expect_failure 'customized doc with stale marker' 'unrecorded customization' \
    sh "$DIRECTORY_E/common.in/scripts/rules-check.sh" "$DIRECTORY_E"
printf 'Customized from v%s.\n' "$version" >> "$FILE_DOC"
sh "$DIRECTORY_E/common.in/scripts/rules-check.sh" "$DIRECTORY_E" >/dev/null \
    || fail 'project did not conform with a current customization marker'

echo '02-integrity: ok'
exit 0
