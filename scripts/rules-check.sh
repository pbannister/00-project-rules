#!/bin/sh
#
# rules-check.sh: verify that this project's imported shared-rules bundle in
# common.in/ matches rules.lock, is not version-controlled, and that no local
# rule file restates shared rule text or carries a stale deviation anchor.
#
# Read-only. Never reads standard input. Exits 0 when the project is
# conformant, 1 when it is not, 2 on a usage error.
#
# Usage: rules-check.sh [PROJECT_DIR]
set -eu
LC_ALL=C
export LC_ALL

DIRECTORY_SCRIPT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
if [ $# -ge 1 ]; then
    PROJECT_ROOT=$(CDPATH= cd -- "$1" && pwd)
elif [ "$(basename -- "$(dirname -- "$DIRECTORY_SCRIPT")")" = 'common.in' ]; then
    PROJECT_ROOT=$(CDPATH= cd -- "$DIRECTORY_SCRIPT/../.." && pwd)
else
    PROJECT_ROOT=$(CDPATH= cd -- "$DIRECTORY_SCRIPT/.." && pwd)
fi

FILE_LOCK="$PROJECT_ROOT/rules.lock"
DIRECTORY_RULES="$PROJECT_ROOT/common.in"

fail() {
    echo "rules-check: $1" >&2
    echo 'rules-check: FAILED' >&2
    exit 1
}

note() {
    echo "rules-check: $1" >&2
}

# --- setup ----------------------------------------------------------------

if [ ! -f "$FILE_LOCK" ]; then
    fail "no rules.lock in $PROJECT_ROOT: this project does not pin shared rules (see 00-project-rules/README.md)"
fi

if command -v sha256sum >/dev/null 2>&1; then
    hash_file() { sha256sum -- "$1" | cut -d' ' -f1; }
elif command -v shasum >/dev/null 2>&1; then
    hash_file() { shasum -a 256 -- "$1" | cut -d' ' -f1; }
else
    fail 'no sha256sum or shasum on PATH'
fi

version=$(sed -n 's/^version = //p' "$FILE_LOCK" | head -n 1 | tr -d '[:space:]')
[ -n "$version" ] || fail 'rules.lock declares no version line'

sha256_bundle=$(sed -n 's/^sha256 = //p' "$FILE_LOCK" | head -n 1 | tr -d '[:space:]')
sha256_manifest=$(sed -n 's/^manifest_sha256 = //p' "$FILE_LOCK" | head -n 1 | tr -d '[:space:]')

if [ -z "$sha256_bundle" ] || [ -z "$sha256_manifest" ]; then
    fail 'rules.lock uses the retired in-tree vendoring format or lacks bundle digests; convert with 00-project-rules/tools/rules-pin.sh --convert'
fi
printf '%s\n' "$sha256_bundle" | grep -Eq '^[0-9a-f]{64}$' \
    || fail "rules.lock sha256 is not a 64-hex digest: $sha256_bundle"
printf '%s\n' "$sha256_manifest" | grep -Eq '^[0-9a-f]{64}$' \
    || fail "rules.lock manifest_sha256 is not a 64-hex digest: $sha256_manifest"

if [ ! -d "$DIRECTORY_RULES" ] || [ ! -f "$DIRECTORY_RULES/MANIFEST.sha256" ]; then
    fail "common.in/ is not populated in $PROJECT_ROOT (run sh scripts/rules-import.sh)"
fi

if [ ! -f "$DIRECTORY_RULES/VERSION" ] || [ "$(tr -d '[:space:]' < "$DIRECTORY_RULES/VERSION")" != "$version" ]; then
    actual_version='missing'
    [ -f "$DIRECTORY_RULES/VERSION" ] && actual_version=$(tr -d '[:space:]' < "$DIRECTORY_RULES/VERSION")
    fail "common.in/VERSION ($actual_version) does not match rules.lock ($version); run sh scripts/rules-import.sh"
fi

if [ ! -f "$DIRECTORY_RULES/.bundle-sha256" ] || [ "$(tr -d '[:space:]' < "$DIRECTORY_RULES/.bundle-sha256")" != "$sha256_bundle" ]; then
    fail 'common.in/.bundle-sha256 does not match rules.lock sha256; run sh scripts/rules-import.sh --force'
fi

actual_manifest_hash=$(hash_file "$DIRECTORY_RULES/MANIFEST.sha256")
if [ "$actual_manifest_hash" != "$sha256_manifest" ]; then
    fail 'modified: common.in/MANIFEST.sha256 does not match rules.lock manifest_sha256'
fi

DIRECTORY_TEMP=$(mktemp -d)
trap 'rm -rf "$DIRECTORY_TEMP"' EXIT HUP INT TERM

awk 'length($1) == 64 && $2 != "" {print $1, $2}' "$DIRECTORY_RULES/MANIFEST.sha256" > "$DIRECTORY_TEMP/entries"
count_locked=$(wc -l < "$DIRECTORY_TEMP/entries" | tr -d ' ')
[ "$count_locked" -gt 0 ] || fail 'common.in/MANIFEST.sha256 lists no files'
awk '{print $2}' "$DIRECTORY_TEMP/entries" | sort > "$DIRECTORY_TEMP/locked"

# --- 1. every bundled file is present, unmodified, and untracked ----------

count_missing=0
count_drift=0
while read -r expected rel; do
    case "$rel" in
        /*|*..*|'') fail "MANIFEST.sha256 contains an unsafe path: $rel" ;;
    esac
    if [ ! -f "$DIRECTORY_RULES/$rel" ]; then
        note "missing: common.in/$rel"
        count_missing=$((count_missing + 1))
        continue
    fi
    actual=$(hash_file "$DIRECTORY_RULES/$rel")
    if [ "$actual" != "$expected" ]; then
        note "modified: common.in/$rel (an imported rule is not editable; upgrade the bundle pin through a task)"
        count_drift=$((count_drift + 1))
    fi
done < "$DIRECTORY_TEMP/entries"

if command -v git >/dev/null 2>&1 && git -C "$PROJECT_ROOT" rev-parse --git-dir >/dev/null 2>&1; then
    tracked_rules=$(git -C "$PROJECT_ROOT" ls-files -- common.in | grep -vxF 'common.in/.gitkeep' || true)
    if [ -n "$tracked_rules" ]; then
        for rel_tracked in $tracked_rules; do
            note "version-controlled: $rel_tracked (common.in/ must remain ignored except common.in/.gitkeep)"
            count_drift=$((count_drift + 1))
        done
    fi
fi

# --- 2. no local rule file restates shared rule text ---------------------

: > "$DIRECTORY_TEMP/shared"
while read -r rel; do
    case "$rel" in
        prompts/*|evals/*)
            [ -f "$DIRECTORY_RULES/$rel" ] || continue
            awk 'length($0) >= 40' "$DIRECTORY_RULES/$rel" >> "$DIRECTORY_TEMP/shared"
            ;;
    esac
done < "$DIRECTORY_TEMP/locked"
sort -u -o "$DIRECTORY_TEMP/shared" "$DIRECTORY_TEMP/shared"

find "$PROJECT_ROOT/prompts" -type f 2>/dev/null \
    | sed "s#^$PROJECT_ROOT/##" | sort > "$DIRECTORY_TEMP/local" || true

awk '
    /^prompts\/tasks\// { next }
    /^prompts\/episodes\// { next }
    /\.md$/ { print }
' "$DIRECTORY_TEMP/local" > "$DIRECTORY_TEMP/local.rules"

: > "$DIRECTORY_TEMP/restated"
while read -r rel; do
    awk -v F="$rel" 'length($0) >= 40 {print $0 "\001" F}' "$PROJECT_ROOT/$rel" \
        >> "$DIRECTORY_TEMP/restated"
done < "$DIRECTORY_TEMP/local.rules"

count_restated=0
restated_report=$(awk -F'\001' '
    NR == FNR { share[$0]; next }
    ($1 in share) { print $2 ": restates shared rule text: " substr($1, 1, 58) "..." }
' "$DIRECTORY_TEMP/shared" "$DIRECTORY_TEMP/restated" | sort -u)
if [ -n "$restated_report" ]; then
    printf '%s\n' "$restated_report" | sed 's/^/rules-check: /' >&2
    count_restated=$(printf '%s\n' "$restated_report" | wc -l | tr -d ' ')
fi

# --- 3. every deviation still points at text that exists ------------------
#
# Format (prompts/20-deviations.md):
#
#     ## DEVIATION: <short name>
#     - anchor: common.in/prompts/03-conventions.md
#     - quote: <one complete line, verbatim from the anchor>
#     - reason: <why this project differs>
#     - review: <YYYY-MM-DD>

FILE_DEVIATIONS="$PROJECT_ROOT/prompts/20-deviations.md"
count_deviation=0
count_anchor_fail=0
if [ -f "$FILE_DEVIATIONS" ]; then
    awk '
        /^## DEVIATION:/ { in_block = 1; anchor = ""; next }
        in_block && /^## / { in_block = 0; next }
        in_block && /^- anchor:/ { anchor = $0; sub(/^- anchor:[ \t]*/, "", anchor); next }
        in_block && /^- quote:/ {
            quote = $0
            sub(/^- quote:[ \t]*/, "", quote)
            if (anchor == "") { print "!\t<quote before anchor>"; exit }
            print anchor "\t" quote
            next
        }
    ' "$FILE_DEVIATIONS" > "$DIRECTORY_TEMP/deviations"

    while IFS="$(printf '\t')" read -r anchor quote; do
        [ -n "$anchor" ] || continue
        count_deviation=$((count_deviation + 1))
        case "$anchor" in
            /*|*..*)
                note "deviation anchors an unsafe path: $anchor"
                count_anchor_fail=$((count_anchor_fail + 1))
                continue
                ;;
            common.in/*)
                rel_anchor=${anchor#common.in/}
                ;;
            *)
                note "deviation anchors $anchor, which is not a pinned shared file"
                count_anchor_fail=$((count_anchor_fail + 1))
                continue
                ;;
        esac
        if ! grep -qxF -- "$rel_anchor" "$DIRECTORY_TEMP/locked"; then
            note "deviation anchors $anchor, which is not a pinned shared file"
            count_anchor_fail=$((count_anchor_fail + 1))
            continue
        fi
        if ! grep -qxF -- "$quote" "$DIRECTORY_RULES/$rel_anchor"; then
            note "deviation anchor is stale: $anchor no longer contains the quoted line (re-review prompts/20-deviations.md)"
            count_anchor_fail=$((count_anchor_fail + 1))
        fi
    done < "$DIRECTORY_TEMP/deviations"
fi

# --- 3.5 every customized inherited document records the pinned version -----
#
# A project document whose name matches an inherited document and that carries a
# `## How this project does it` section was customized from some bundle version.
# The `Customized from v<version>.` line under that section is the anchor: when
# a later bundle rewrites the inherited text the recorded version no longer
# matches the pin, so the check fails and someone re-reviews the customization
# instead of inheriting it silently (common.in/prompts/01-contract.md section 7).

count_custom=0
DIRECTORY_INHERITED="$DIRECTORY_RULES/documents"
if [ -d "$DIRECTORY_INHERITED" ]; then
    for file_bundle in "$DIRECTORY_INHERITED"/*.md; do
        [ -f "$file_bundle" ] || continue
        name_document=$(basename -- "$file_bundle")
        file_local="$PROJECT_ROOT/documents/$name_document"
        [ -f "$file_local" ] || continue
        grep -q '^## How this project does it' "$file_local" || continue
        if ! grep -qF -- "Customized from v$version." "$file_local"; then
            note "customized inherited document documents/$name_document does not record the pinned v$version it was customized from (re-review it; add the Customized from line under ## How this project does it)"
            count_custom=$((count_custom + 1))
        fi
    done
fi

# --- 4. report ------------------------------------------------------------

total=$((count_missing + count_drift + count_restated + count_anchor_fail + count_custom))
if [ "$total" -ne 0 ]; then
    fail "$total problem(s): $count_missing missing, $count_drift modified, $count_restated restated, $count_anchor_fail stale deviation(s), $count_custom unrecorded customization(s), at v$version"
fi

echo "rules-check: ok (v$version, $count_locked files, $count_deviation deviation(s))"
exit 0
