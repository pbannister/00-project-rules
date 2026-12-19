#!/bin/sh
#
# rules-pin.sh: pin a project to a versioned shared-rules bundle, populate its
# non-version-controlled common.in/ directory, and optionally convert an
# existing project from the retired in-tree vendoring scheme.
#
# Usage:
#   rules-pin.sh PROJECT_DIR [--version V] [--bundle FILE] [--dry-run] [--convert] [--prune-documents] [--force]
#
#   --version V   pin version V instead of this repository's VERSION
#   --bundle FILE use an existing project-rules-v<V>.tar.gz instead of building
#   --dry-run     report what would change and write nothing
#   --convert     migrate a project from legacy in-tree vendored files to common.in/
#   --prune-documents  remove a documents/ copy that is byte-identical to the bundle's
#                      or to the pre-inheritance snapshot in notes/legacy-documents/
#   --force       under --convert, remove a legacy vendored file even if locally edited;
#                 otherwise re-import common.in/ unconditionally
set -eu
LC_ALL=C
export LC_ALL

DIRECTORY_SCRIPT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RULES_ROOT=$(CDPATH= cd -- "$DIRECTORY_SCRIPT/.." && pwd)

usage() {
    echo 'usage: rules-pin.sh PROJECT_DIR [--version V] [--bundle FILE] [--dry-run] [--convert] [--prune-documents] [--force]' >&2
    exit 2
}

die() {
    echo "rules-pin: $1" >&2
    exit 1
}

project_arg=''
version_arg=''
bundle_arg=''
dry_run=0
convert=0
prune_documents=0
force=0
while [ $# -gt 0 ]; do
    case "$1" in
        --version)
            [ $# -ge 2 ] || usage
            version_arg=$2
            shift
            ;;
        --bundle)
            [ $# -ge 2 ] || usage
            bundle_arg=$2
            shift
            ;;
        --dry-run) dry_run=1 ;;
        --convert) convert=1 ;;
        --prune-documents) prune_documents=1 ;;
        --force) force=1 ;;
        -h|--help) usage ;;
        -*) usage ;;
        *)
            [ -z "$project_arg" ] || usage
            project_arg=$1
            ;;
    esac
    shift
done

[ -n "$project_arg" ] || usage
[ -d "$project_arg" ] || die "project directory not found: $project_arg"
PROJECT_ROOT=$(CDPATH= cd -- "$project_arg" && pwd)

if command -v sha256sum >/dev/null 2>&1; then
    hash_file() { sha256sum -- "$1" | cut -d' ' -f1; }
elif command -v shasum >/dev/null 2>&1; then
    hash_file() { shasum -a 256 -- "$1" | cut -d' ' -f1; }
else
    die 'no sha256sum or shasum on PATH'
fi

[ -f "$RULES_ROOT/VERSION" ] || die "no VERSION in $RULES_ROOT"
version=${version_arg:-$(tr -d '[:space:]' < "$RULES_ROOT/VERSION")}
[ -n "$version" ] || die 'empty VERSION'

if command -v git >/dev/null 2>&1 && [ -d "$RULES_ROOT/.git" ]; then
    if ! git -C "$RULES_ROOT" rev-parse -q --verify "refs/tags/v$version" >/dev/null 2>&1; then
        echo "rules-pin: warning: v$version is not a tag in $RULES_ROOT; a project should pin a released version" >&2
    fi
fi

DIRECTORY_TEMP=$(mktemp -d)
trap 'rm -rf "$DIRECTORY_TEMP"' EXIT HUP INT TERM

NAME_ASSET="project-rules-v$version.tar.gz"
if [ -n "$bundle_arg" ]; then
    [ -f "$bundle_arg" ] || die "bundle file not found: $bundle_arg"
    FILE_BUNDLE=$(CDPATH= cd -- "$(dirname -- "$bundle_arg")" && pwd)/$(basename -- "$bundle_arg")
else
    DIRECTORY_BUILD="$DIRECTORY_TEMP/bundle"
    sh "$RULES_ROOT/tools/rules-bundle.sh" --version "$version" --output-dir "$DIRECTORY_BUILD" >/dev/null
    FILE_BUNDLE="$DIRECTORY_BUILD/$NAME_ASSET"
fi

mkdir -p "$DIRECTORY_TEMP/inspect"
tar -xzf "$FILE_BUNDLE" -C "$DIRECTORY_TEMP/inspect"
[ -f "$DIRECTORY_TEMP/inspect/MANIFEST.sha256" ] || die 'bundle has no MANIFEST.sha256'

sha256_bundle=$(hash_file "$FILE_BUNDLE")
sha256_manifest=$(hash_file "$DIRECTORY_TEMP/inspect/MANIFEST.sha256")

repository_slug=$(git -C "$RULES_ROOT" remote get-url origin 2>/dev/null \
    | sed -e 's#.*github\.com[:/]##' -e 's#\.git$##' || true)
[ -n "$repository_slug" ] || repository_slug='pbannister/00-project-rules'

FILE_LOCK="$PROJECT_ROOT/rules.lock"
is_legacy_lock=0
old_version='none'
if [ -f "$FILE_LOCK" ]; then
    old_version=$(sed -n 's/^version = //p' "$FILE_LOCK" | head -n 1 | tr -d '[:space:]')
    old_sha256=$(sed -n 's/^sha256 = //p' "$FILE_LOCK" | head -n 1 | tr -d '[:space:]')
    if [ -z "$old_sha256" ] && awk 'length($1) == 64 && $2 != "" {found=1} END {exit !found}' "$FILE_LOCK"; then
        is_legacy_lock=1
    fi
fi

if [ "$is_legacy_lock" -eq 1 ] && [ "$convert" -eq 0 ]; then
    die "legacy in-tree vendored rules.lock detected in $PROJECT_ROOT; pass --convert (with --dry-run first) to migrate to common.in/"
fi

# Verify legacy vendored files before deleting any of them during --convert.
: > "$DIRECTORY_TEMP/legacy"
count_legacy=0
if [ "$is_legacy_lock" -eq 1 ]; then
    awk 'length($1) == 64 && $2 != "" {print $1, $2}' "$FILE_LOCK" > "$DIRECTORY_TEMP/legacy"
    while read -r expected_old rel_old; do
        [ -n "$rel_old" ] || continue
        [ -f "$PROJECT_ROOT/$rel_old" ] || continue
        count_legacy=$((count_legacy + 1))
        actual_old=$(hash_file "$PROJECT_ROOT/$rel_old")
        if [ "$actual_old" != "$expected_old" ] && [ "$force" -eq 0 ]; then
            die "refusing to remove locally modified legacy vendored file: $rel_old (inspect diff, then pass --force)"
        fi
    done < "$DIRECTORY_TEMP/legacy"
fi

# Repository state is needed by both the dry run and the conversion.
in_git=0
if command -v git >/dev/null 2>&1 && git -C "$PROJECT_ROOT" rev-parse --git-dir >/dev/null 2>&1; then
    in_git=1
fi

if [ "$dry_run" -eq 1 ]; then
    if [ "$is_legacy_lock" -eq 1 ]; then
        echo "rules-pin: dry run: would convert $PROJECT_ROOT from legacy v$old_version ($count_legacy vendored files removed) to bundle v$version"
    else
        echo "rules-pin: dry run: would pin $PROJECT_ROOT from $old_version to v$version ($sha256_bundle)"
    fi
    if { [ "$convert" -eq 1 ] || [ "$prune_documents" -eq 1 ]; } && [ -d "$DIRECTORY_TEMP/inspect/documents" ]; then
        for file_bundle in "$DIRECTORY_TEMP/inspect/documents"/*.md; do
            [ -f "$file_bundle" ] || continue
            name_document=$(basename -- "$file_bundle")
            file_local="$PROJECT_ROOT/documents/$name_document"
            [ -f "$file_local" ] || continue
            if cmp -s "$file_bundle" "$file_local" \
                    || { [ -f "$RULES_ROOT/notes/legacy-documents/$name_document" ] \
                        && cmp -s "$RULES_ROOT/notes/legacy-documents/$name_document" "$file_local"; }; then
                echo "rules-pin: dry run: would remove inherited document documents/$name_document"
            else
                echo "rules-pin: dry run: would keep locally edited document documents/$name_document" >&2
            fi
        done
    fi
    exit 0
fi

# Remove legacy in-tree vendored files when converting.
if [ "$is_legacy_lock" -eq 1 ]; then
    while read -r _expected_old rel_old; do
        [ -n "$rel_old" ] || continue
        [ -f "$PROJECT_ROOT/$rel_old" ] || continue
        if [ "$in_git" -eq 1 ] && git -C "$PROJECT_ROOT" ls-files --error-unmatch -- "$rel_old" >/dev/null 2>&1; then
            git -C "$PROJECT_ROOT" rm -qf -- "$rel_old"
        else
            rm -f "$PROJECT_ROOT/$rel_old"
        fi
        echo "rules-pin: remove legacy $rel_old"
    done < "$DIRECTORY_TEMP/legacy"

    # Prune empty subdirectories left behind under prompts/, while preserving
    # required top-level directories with .gitkeep placeholders.
    if [ -d "$PROJECT_ROOT/prompts" ]; then
        find "$PROJECT_ROOT/prompts" -depth -mindepth 1 -type d -exec rmdir {} \; 2>/dev/null || true
    fi
    for keep_dir in evals records; do
        mkdir -p "$PROJECT_ROOT/$keep_dir"
        if [ -z "$(ls -A "$PROJECT_ROOT/$keep_dir" 2>/dev/null)" ]; then
            : > "$PROJECT_ROOT/$keep_dir/.gitkeep"
        fi
    done

    # Install the thin project test_helpers.sh delegate when tests/ exists.
    if [ -d "$PROJECT_ROOT/tests" ]; then
        mkdir -p "$PROJECT_ROOT/tests/lib"
        cat > "$PROJECT_ROOT/tests/lib/test_helpers.sh" <<'SHIM'
#!/bin/sh
#
# test_helpers.sh: delegate to the imported shared test helpers in common.in/,
# importing the pinned bundle first when running a single test in a fresh tree.
_directory_project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if [ ! -f "$_directory_project_root/common.in/tests/lib/test_helpers.sh" ] \
        && [ -f "$_directory_project_root/scripts/rules-import.sh" ]; then
    sh "$_directory_project_root/scripts/rules-import.sh" "$_directory_project_root" --quiet
fi
. "$_directory_project_root/common.in/tests/lib/test_helpers.sh"
unset _directory_project_root
SHIM
    fi
fi

# During a conversion, note tests that still scratch outside tests.out/.
if [ "$convert" -eq 1 ] && [ -d "$PROJECT_ROOT/tests" ]; then
    if grep -q 'mktemp -d' "$PROJECT_ROOT"/tests/*.sh 2>/dev/null; then
        echo "rules-pin: note: tests scratch with mktemp -d; contract section 7 wants tests.out/<test-name>/ — reconcile before the next rules upgrade" >&2
    fi
fi

# Remove inherited documents during --convert. A legacy project copied the
# skeleton's documents into documents/; a byte-identical copy is now redundant
# because the same file arrives in common.in/documents/. A copy the project
# edited is left in place and named, so the local decision survives.
if { [ "$convert" -eq 1 ] || [ "$prune_documents" -eq 1 ]; } && [ -d "$DIRECTORY_TEMP/inspect/documents" ]; then
    for file_bundle in "$DIRECTORY_TEMP/inspect/documents"/*.md; do
        [ -f "$file_bundle" ] || continue
        name_document=$(basename -- "$file_bundle")
        file_local="$PROJECT_ROOT/documents/$name_document"
        [ -f "$file_local" ] || continue
        if ! cmp -s "$file_bundle" "$file_local" \
                && ! { [ -f "$RULES_ROOT/notes/legacy-documents/$name_document" ] \
                    && cmp -s "$RULES_ROOT/notes/legacy-documents/$name_document" "$file_local"; }; then
            echo "rules-pin: keep locally edited document documents/$name_document (review it: it differs from the bundle and the legacy snapshot, so confirm a local edit rather than a stale inherited copy)" >&2
            continue
        fi
        if [ "$in_git" -eq 1 ] && git -C "$PROJECT_ROOT" ls-files --error-unmatch -- "documents/$name_document" >/dev/null 2>&1; then
            git -C "$PROJECT_ROOT" rm -qf -- "documents/$name_document"
        else
            rm -f "$file_local"
        fi
        echo "rules-pin: remove inherited document documents/$name_document"
    done
    if [ -d "$PROJECT_ROOT/documents" ]; then
        find "$PROJECT_ROOT/documents" -depth -mindepth 1 -type d -exec rmdir {} \; 2>/dev/null || true
    fi
fi

# Clean up retired rules.out/ if migrating from v2026-12-08.1.
if [ -d "$PROJECT_ROOT/rules.out" ]; then
    if command -v git >/dev/null 2>&1 && git -C "$PROJECT_ROOT" rev-parse --git-dir >/dev/null 2>&1; then
        git -C "$PROJECT_ROOT" rm -qf -- rules.out/.gitkeep 2>/dev/null || true
    fi
    rm -rf "$PROJECT_ROOT/rules.out"
fi
if [ -f "$PROJECT_ROOT/.gitignore" ] && grep -qF 'rules.out' "$PROJECT_ROOT/.gitignore"; then
    sed -i 's/rules\.out/common.in/g' "$PROJECT_ROOT/.gitignore"
fi

# Ensure common.in/.gitkeep and .gitignore entries exist when the project tracks .gitignore.
mkdir -p "$PROJECT_ROOT/common.in"
[ -f "$PROJECT_ROOT/common.in/.gitkeep" ] || : > "$PROJECT_ROOT/common.in/.gitkeep"

if [ -f "$PROJECT_ROOT/.gitignore" ]; then
    if ! grep -qxF 'common.in/*' "$PROJECT_ROOT/.gitignore"; then
        printf '\ncommon.in/*\n!common.in/.gitkeep\n' >> "$PROJECT_ROOT/.gitignore"
    fi
fi

# Install scripts/rules-import.sh when absent, converting, or upgrading an older importer.
mkdir -p "$PROJECT_ROOT/scripts"
if [ ! -f "$PROJECT_ROOT/scripts/rules-import.sh" ] \
        || [ "$convert" -eq 1 ] \
        || grep -qF 'rules.out' "$PROJECT_ROOT/scripts/rules-import.sh" 2>/dev/null; then
    cp "$RULES_ROOT/tools/rules-import.sh" "$PROJECT_ROOT/scripts/rules-import.sh"
    chmod 755 "$PROJECT_ROOT/scripts/rules-import.sh"
fi

{
    echo '# rules.lock -- generated by 00-project-rules/tools/rules-pin.sh'
    echo '# Do not edit by hand. Imported shared rules unpack into common.in/ (gitignored).'
    echo '# Upgrade or convert through a task that records the change under records/ after review, citing the work commit (common.in/records/README.md).'
    echo "version = $version"
    echo "repository = $repository_slug"
    echo "asset = $NAME_ASSET"
    echo "sha256 = $sha256_bundle"
    echo "manifest_sha256 = $sha256_manifest"
} > "$DIRECTORY_TEMP/rules.lock"
mv "$DIRECTORY_TEMP/rules.lock" "$FILE_LOCK"

RULES_BUNDLE="$FILE_BUNDLE" sh "$PROJECT_ROOT/scripts/rules-import.sh" "$PROJECT_ROOT" --force >/dev/null

echo "rules-pin: pinned v$version in $PROJECT_ROOT ($sha256_bundle)"
echo "rules-pin: next: sh $PROJECT_ROOT/common.in/scripts/rules-check.sh $PROJECT_ROOT"
exit 0
