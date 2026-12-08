#!/bin/sh
#
# rules-bundle.sh: package a versioned shared-rules bundle deterministically.
#
# Usage: rules-bundle.sh [--version V] [--output-dir DIR] [--from-tag]
#
# Writes into bundles.out/v<version>/ (or --output-dir):
#   project-rules-v<version>.tar.gz  deterministic archive of MANIFEST + metadata
#   SHA256SUMS                       digest of that archive
#   MANIFEST.sha256                  per-file SHA-256 digests inside the archive
#   VERSION                          the packaged version
#   RELEASE-NOTES.md                 generated release notes for GitHub Releases
#
# Unattended and deterministic: sorted member names, numeric owner 0:0, commit
# timestamp, and gzip -9n, so packing the same commit twice yields identical bytes.
set -eu
LC_ALL=C
export LC_ALL

DIRECTORY_SCRIPT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RULES_ROOT=$(CDPATH= cd -- "$DIRECTORY_SCRIPT/.." && pwd)

usage() {
    echo 'usage: rules-bundle.sh [--version V] [--output-dir DIR] [--from-tag]' >&2
    exit 2
}

fail() {
    echo "rules-bundle: $1" >&2
    exit 1
}

version_arg=''
output_arg=''
from_tag=0
while [ $# -gt 0 ]; do
    case "$1" in
        --version)
            [ $# -ge 2 ] || usage
            version_arg=$2
            shift
            ;;
        --output-dir)
            [ $# -ge 2 ] || usage
            output_arg=$2
            shift
            ;;
        --from-tag)
            from_tag=1
            ;;
        -h|--help)
            usage
            ;;
        *)
            usage
            ;;
    esac
    shift
done

if command -v sha256sum >/dev/null 2>&1; then
    hash_file() { sha256sum -- "$1" | cut -d' ' -f1; }
elif command -v shasum >/dev/null 2>&1; then
    hash_file() { shasum -a 256 -- "$1" | cut -d' ' -f1; }
else
    fail 'no sha256sum or shasum on PATH'
fi

for tool_name in tar gzip; do
    command -v "$tool_name" >/dev/null 2>&1 || fail "missing required tool: $tool_name"
done

[ -f "$RULES_ROOT/VERSION" ] || fail "no VERSION in $RULES_ROOT"
working_version=$(tr -d '[:space:]' < "$RULES_ROOT/VERSION")
version=${version_arg:-$working_version}
[ -n "$version" ] || fail 'empty VERSION'
printf '%s\n' "$version" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}\.[1-9][0-9]*$' \
    || fail "version is not <date>.<counter> (YYYY-MM-DD.N): $version"

DIRECTORY_OUTPUT=${output_arg:-"$RULES_ROOT/bundles.out/v$version"}
DIRECTORY_TEMP=$(mktemp -d)
trap 'rm -rf "$DIRECTORY_TEMP"' EXIT HUP INT TERM

DIRECTORY_SOURCE="$RULES_ROOT"
FILE_MTIME=$(git -C "$RULES_ROOT" log -1 --format=%ct 2>/dev/null || echo 1700000000)

if [ "$from_tag" -eq 1 ] || [ "$version" != "$working_version" ]; then
    git -C "$RULES_ROOT" rev-parse -q --verify "refs/tags/v$version" >/dev/null 2>&1 \
        || fail "tag v$version does not exist in $RULES_ROOT"
    DIRECTORY_SOURCE="$DIRECTORY_TEMP/source"
    mkdir -p "$DIRECTORY_SOURCE"
    git -C "$RULES_ROOT" archive "refs/tags/v$version" | tar -xf - -C "$DIRECTORY_SOURCE"
    FILE_MTIME=$(git -C "$RULES_ROOT" log -1 --format=%ct "refs/tags/v$version^{commit}")
elif git -C "$RULES_ROOT" rev-parse -q --verify "refs/tags/v$version" >/dev/null 2>&1; then
    FILE_MTIME=$(git -C "$RULES_ROOT" log -1 --format=%ct "refs/tags/v$version^{commit}")
fi

[ -f "$DIRECTORY_SOURCE/MANIFEST" ] || fail "no MANIFEST in source for v$version"

DIRECTORY_STAGE="$DIRECTORY_TEMP/stage"
mkdir -p "$DIRECTORY_STAGE"
: > "$DIRECTORY_TEMP/manifest.sha256"

while read -r rel; do
    [ -n "$rel" ] || continue
    case "$rel" in
        /*|*..*|*\ *) fail "MANIFEST contains an unusable path: $rel" ;;
    esac
    file_source="$DIRECTORY_SOURCE/$rel"
    [ -f "$file_source" ] || fail "MANIFEST names a missing file: $rel"
    file_dest="$DIRECTORY_STAGE/$rel"
    mkdir -p "$(dirname -- "$file_dest")"
    cp "$file_source" "$file_dest"
    case "$rel" in
        scripts/*.sh|tests/*.sh) chmod 755 "$file_dest" ;;
        *) chmod 644 "$file_dest" ;;
    esac
    printf '%s  %s\n' "$(hash_file "$file_dest")" "$rel" >> "$DIRECTORY_TEMP/manifest.sha256"
done < "$DIRECTORY_SOURCE/MANIFEST"

sort -k2 -o "$DIRECTORY_TEMP/manifest.sha256" "$DIRECTORY_TEMP/manifest.sha256"
cp "$DIRECTORY_TEMP/manifest.sha256" "$DIRECTORY_STAGE/MANIFEST.sha256"
sort "$DIRECTORY_SOURCE/MANIFEST" > "$DIRECTORY_STAGE/MANIFEST"
printf '%s\n' "$version" > "$DIRECTORY_STAGE/VERSION"
chmod 644 "$DIRECTORY_STAGE/MANIFEST.sha256" "$DIRECTORY_STAGE/MANIFEST" "$DIRECTORY_STAGE/VERSION"

NAME_ASSET="project-rules-v$version.tar.gz"
rm -rf "$DIRECTORY_OUTPUT"
mkdir -p "$DIRECTORY_OUTPUT"
FILE_TARBALL="$DIRECTORY_OUTPUT/$NAME_ASSET"

tar --create --file - \
    --directory "$DIRECTORY_STAGE" \
    --sort=name --owner=0 --group=0 --numeric-owner --mtime="@$FILE_MTIME" \
    . | gzip -9n > "$FILE_TARBALL"

digest_tarball=$(hash_file "$FILE_TARBALL")
printf '%s  %s\n' "$digest_tarball" "$NAME_ASSET" > "$DIRECTORY_OUTPUT/SHA256SUMS"
cp "$DIRECTORY_STAGE/MANIFEST.sha256" "$DIRECTORY_OUTPUT/MANIFEST.sha256"
printf '%s\n' "$version" > "$DIRECTORY_OUTPUT/VERSION"

repository_slug=$(git -C "$RULES_ROOT" remote get-url origin 2>/dev/null \
    | sed -e 's#.*github\.com[:/]##' -e 's#\.git$##' || true)
[ -n "$repository_slug" ] || repository_slug='pbannister/00-project-rules'

impact='unspecified'
if [ -f "$DIRECTORY_SOURCE/releases/v$version.md" ]; then
    impact_line=$(sed -n 's/^Impact: //p' "$DIRECTORY_SOURCE/releases/v$version.md" | head -n 1)
    [ -n "$impact_line" ] && impact=$impact_line
fi

cat > "$DIRECTORY_OUTPUT/RELEASE-NOTES.md" <<NOTES
# 00-project-rules v$version

Impact: \`$impact\`

## Bundle Assets

| File | Purpose |
| --- | --- |
| \`$NAME_ASSET\` | Versioned shared-rules bundle unpacked into \`rules.out/\` |
| \`SHA256SUMS\` | SHA-256 digest of \`$NAME_ASSET\` |
| \`MANIFEST.sha256\` | Per-file SHA-256 manifest inside the bundle |
| \`VERSION\` | Released version identifier |

## Pinning in a Project

\`\`\`ini
version = $version
repository = $repository_slug
asset = $NAME_ASSET
sha256 = $digest_tarball
manifest_sha256 = $(hash_file "$DIRECTORY_OUTPUT/MANIFEST.sha256")
\`\`\`

Run \`sh scripts/rules-import.sh\` (invoked automatically by \`make test\`) to fetch, verify, and unpack into \`rules.out/\`.

## Verifying the Download

\`\`\`sh
sha256sum -c SHA256SUMS
\`\`\`
NOTES

echo "rules-bundle: built $FILE_TARBALL ($digest_tarball)"
exit 0
