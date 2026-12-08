#!/bin/sh
#
# Bundle packaging, pinning, HTTP/cache import, and legacy conversion.
#
# Exercises the full lifecycle without touching outside networks:
#   1. rules-bundle.sh produces deterministic bytes across repeated runs.
#   2. rules-pin.sh writes rules.lock and populates rules.out/.
#   3. rules-import.sh is idempotent, fetches over loopback HTTP when rules.out/
#      is clean, populates RULES_CACHE_DIR, and refuses a tampered archive.
#   4. rules-pin.sh --convert migrates a legacy vendored project and refuses to
#      delete a locally modified legacy file unless --force is passed.
set -eu

DIRECTORY_SCRIPT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RULES_ROOT=$(CDPATH= cd -- "$DIRECTORY_SCRIPT/../.." && pwd)
version=$(tr -d '[:space:]' < "$RULES_ROOT/VERSION")

fail() {
    echo "01-bundle-import: $1" >&2
    exit 1
}

DIRECTORY_TEST=$(mktemp -d)
PID_SERVER=
cleanup() {
    if [ -n "$PID_SERVER" ]; then
        kill "$PID_SERVER" 2>/dev/null || true
    fi
    rm -rf "$DIRECTORY_TEST"
}
trap cleanup EXIT HUP INT TERM

# 1. Deterministic bundle build.
DIRECTORY_BUNDLE_A="$DIRECTORY_TEST/bundle-a"
DIRECTORY_BUNDLE_B="$DIRECTORY_TEST/bundle-b"
sh "$RULES_ROOT/tools/rules-bundle.sh" --output-dir "$DIRECTORY_BUNDLE_A" >/dev/null \
    || fail 'first bundle build failed'
sh "$RULES_ROOT/tools/rules-bundle.sh" --output-dir "$DIRECTORY_BUNDLE_B" >/dev/null \
    || fail 'second bundle build failed'

FILE_TARBALL_A="$DIRECTORY_BUNDLE_A/project-rules-v$version.tar.gz"
FILE_TARBALL_B="$DIRECTORY_BUNDLE_B/project-rules-v$version.tar.gz"
cmp -s "$FILE_TARBALL_A" "$FILE_TARBALL_B" \
    || fail 'packing the same commit twice produced different bundle bytes'
for expected_artifact in SHA256SUMS MANIFEST.sha256 VERSION RELEASE-NOTES.md; do
    [ -f "$DIRECTORY_BUNDLE_A/$expected_artifact" ] \
        || fail "bundle output missing $expected_artifact"
done

# 2. Clean pin into an empty directory.
DIRECTORY_PROJECT="$DIRECTORY_TEST/project"
mkdir -p "$DIRECTORY_PROJECT"
sh "$RULES_ROOT/tools/rules-pin.sh" "$DIRECTORY_PROJECT" --bundle "$FILE_TARBALL_A" >/dev/null 2>&1 \
    || fail 'rules-pin refused an empty project directory'

[ -f "$DIRECTORY_PROJECT/rules.lock" ] || fail 'no rules.lock written'
grep -qxF "version = $version" "$DIRECTORY_PROJECT/rules.lock" \
    || fail 'rules.lock does not name the version'
[ -f "$DIRECTORY_PROJECT/scripts/rules-import.sh" ] \
    || fail 'scripts/rules-import.sh was not installed'

cmp -s "$RULES_ROOT/prompts/01-contract.md" "$DIRECTORY_PROJECT/rules.out/prompts/01-contract.md" \
    || fail 'imported rules.out/prompts/01-contract.md differs from source'

output=$(sh "$DIRECTORY_PROJECT/rules.out/scripts/rules-check.sh" "$DIRECTORY_PROJECT") \
    || fail "a freshly pinned project failed rules-check: $output"
printf '%s\n' "$output" | grep -qF "ok (v$version" \
    || fail "rules-check reported the wrong version: $output"

# Idempotent fast path on rules-import.
output=$(sh "$DIRECTORY_PROJECT/scripts/rules-import.sh" "$DIRECTORY_PROJECT") \
    || fail 'second rules-import failed'
printf '%s\n' "$output" | grep -qF "current (v$version)" \
    || fail "rules-import fast path did not report current: $output"

# 3. Fresh-clone simulation: wipe rules.out/ (keeping .gitkeep) and fetch over
#    loopback HTTP into an isolated cache directory.
if command -v python3 >/dev/null 2>&1 && (command -v curl >/dev/null 2>&1 || command -v wget >/dev/null 2>&1); then
    rm -rf "$DIRECTORY_PROJECT/rules.out"
    mkdir -p "$DIRECTORY_PROJECT/rules.out"
    : > "$DIRECTORY_PROJECT/rules.out/.gitkeep"

    PORT=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1]); s.close()')
    (cd "$DIRECTORY_BUNDLE_A" && python3 -m http.server "$PORT" --bind 127.0.0.1 >/dev/null 2>&1) &
    PID_SERVER=$!
    attempt=0
    until python3 -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:$PORT/', timeout=1)" 2>/dev/null; do
        attempt=$((attempt + 1))
        [ "$attempt" -lt 50 ] || fail "loopback HTTP server did not start on port $PORT"
        sleep 0.1
    done

    DIRECTORY_CACHE="$DIRECTORY_TEST/cache"
    RULES_CACHE_DIR="$DIRECTORY_CACHE" \
    RULES_STORE_DIR="$DIRECTORY_TEST/no-store" \
    RULES_URL="http://127.0.0.1:$PORT" \
        sh "$DIRECTORY_PROJECT/scripts/rules-import.sh" "$DIRECTORY_PROJECT" >/dev/null \
        || fail 'HTTP rules-import failed'

    [ -f "$DIRECTORY_CACHE/project-rules-v$version.tar.gz" ] \
        || fail 'HTTP rules-import did not populate RULES_CACHE_DIR'
    sh "$DIRECTORY_PROJECT/rules.out/scripts/rules-check.sh" "$DIRECTORY_PROJECT" >/dev/null \
        || fail 'HTTP-imported rules.out failed rules-check'

    kill "$PID_SERVER" 2>/dev/null || true
    PID_SERVER=

    # Subsequent import after wiping rules.out/ succeeds offline from RULES_CACHE_DIR.
    rm -rf "$DIRECTORY_PROJECT/rules.out"
    mkdir -p "$DIRECTORY_PROJECT/rules.out"
    RULES_CACHE_DIR="$DIRECTORY_CACHE" \
    RULES_STORE_DIR="$DIRECTORY_TEST/no-store" \
    RULES_URL="http://127.0.0.1:1" \
        sh "$DIRECTORY_PROJECT/scripts/rules-import.sh" "$DIRECTORY_PROJECT" >/dev/null \
        || fail 'offline cache rules-import failed'
fi

# 4. A tampered archive is refused before unpacking.
FILE_TAMPER="$DIRECTORY_TEST/tampered.tar.gz"
cp "$FILE_TARBALL_A" "$FILE_TAMPER"
printf 'tamper' >> "$FILE_TAMPER"
if RULES_BUNDLE="$FILE_TAMPER" sh "$DIRECTORY_PROJECT/scripts/rules-import.sh" "$DIRECTORY_PROJECT" --force >/dev/null 2>&1; then
    fail 'rules-import accepted a tampered bundle'
fi

# 5. Legacy conversion (--convert): removes unmodified legacy vendored files,
#    refuses locally edited ones unless --force is passed.
DIRECTORY_LEGACY="$DIRECTORY_TEST/legacy"
mkdir -p "$DIRECTORY_LEGACY/prompts/common" "$DIRECTORY_LEGACY/tests/lib"
printf 'legacy contract\n' > "$DIRECTORY_LEGACY/prompts/01-contract.md"
printf 'legacy universal\n' > "$DIRECTORY_LEGACY/prompts/common/01-universal-rules.md"
hash_contract=$(sha256sum "$DIRECTORY_LEGACY/prompts/01-contract.md" | cut -d' ' -f1)
hash_universal=$(sha256sum "$DIRECTORY_LEGACY/prompts/common/01-universal-rules.md" | cut -d' ' -f1)
cat > "$DIRECTORY_LEGACY/rules.lock" <<EOF
version = 2026-10-22.1
$hash_contract  prompts/01-contract.md
$hash_universal  prompts/common/01-universal-rules.md
EOF

# Without --convert, legacy lock is refused.
if sh "$RULES_ROOT/tools/rules-pin.sh" "$DIRECTORY_LEGACY" --bundle "$FILE_TARBALL_A" >/dev/null 2>&1; then
    fail 'rules-pin overwrote a legacy lock without --convert'
fi

# Local edit on a legacy vendored file is refused without --force.
printf 'local edit\n' >> "$DIRECTORY_LEGACY/prompts/01-contract.md"
if sh "$RULES_ROOT/tools/rules-pin.sh" "$DIRECTORY_LEGACY" --bundle "$FILE_TARBALL_A" --convert >/dev/null 2>&1; then
    fail 'rules-pin --convert deleted a locally edited legacy vendored file without --force'
fi

# Restore unmodified legacy file and convert cleanly.
printf 'legacy contract\n' > "$DIRECTORY_LEGACY/prompts/01-contract.md"
sh "$RULES_ROOT/tools/rules-pin.sh" "$DIRECTORY_LEGACY" --bundle "$FILE_TARBALL_A" --convert >/dev/null 2>&1 \
    || fail 'rules-pin --convert failed on clean legacy project'
[ ! -f "$DIRECTORY_LEGACY/prompts/01-contract.md" ] \
    || fail 'legacy vendored prompts/01-contract.md was not removed'
[ ! -d "$DIRECTORY_LEGACY/prompts/common" ] \
    || fail 'empty legacy prompts/common directory was not pruned'
[ -f "$DIRECTORY_LEGACY/tests/lib/test_helpers.sh" ] \
    || fail 'thin tests/lib/test_helpers.sh delegate was not installed'
sh "$DIRECTORY_LEGACY/rules.out/scripts/rules-check.sh" "$DIRECTORY_LEGACY" >/dev/null \
    || fail 'converted legacy project failed rules-check'

echo '01-bundle-import: ok'
exit 0
