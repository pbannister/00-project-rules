#!/bin/sh
#
# rules-publish.sh: push the single branch and release tag, build the
# deterministic bundle for v<version>, and publish it to GitHub Releases.
#
# Usage: rules-publish.sh [--version V] [--dry-run]
#
# Environment:
#   PUSH_REMOTE  git remote to push branch and tag to (default: origin)
#   REPOSITORY   GitHub owner/repo (default: derived from PUSH_REMOTE)
#
# Re-runnable and unattended: skips refs already current on the remote, and
# clobbers assets if the GitHub release already exists.
set -eu
LC_ALL=C
export LC_ALL

DIRECTORY_SCRIPT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RULES_ROOT=$(CDPATH= cd -- "$DIRECTORY_SCRIPT/.." && pwd)
PUSH_REMOTE=${PUSH_REMOTE:-origin}

usage() {
    echo 'usage: rules-publish.sh [--version V] [--dry-run]' >&2
    exit 2
}

fail() {
    echo "rules-publish: $1" >&2
    echo 'rules-publish: NOT PUBLISHED' >&2
    exit 1
}

version_arg=''
dry_run=0
while [ $# -gt 0 ]; do
    case "$1" in
        --version)
            [ $# -ge 2 ] || usage
            version_arg=$2
            shift
            ;;
        --dry-run)
            dry_run=1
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

cd "$RULES_ROOT"

command -v git >/dev/null 2>&1 || fail 'git is required'
[ -d .git ] || fail 'not a git repository'

version=${version_arg:-$(tr -d '[:space:]' < "$RULES_ROOT/VERSION")}
[ -n "$version" ] || fail 'VERSION is empty'
TAG="v$version"

git rev-parse -q --verify "refs/tags/$TAG" >/dev/null 2>&1 \
    || fail "tag $TAG does not exist locally; run 'make release' first"

if [ -n "$(git status --porcelain)" ]; then
    fail 'the working tree has uncommitted changes; commit or clean first'
fi

branch=$(git symbolic-ref --short -q HEAD) \
    || fail 'HEAD is detached; publish from the single branch'

repository_slug=${REPOSITORY:-$(git remote get-url "$PUSH_REMOTE" 2>/dev/null \
    | sed -e 's#.*github\.com[:/]##' -e 's#\.git$##' || true)}
[ -n "$repository_slug" ] || fail "could not determine GitHub repository from remote '$PUSH_REMOTE'"

DIRECTORY_BUNDLE="$RULES_ROOT/bundles.out/$TAG"
sh "$RULES_ROOT/tools/rules-bundle.sh" --version "$version" --output-dir "$DIRECTORY_BUNDLE" --from-tag

NAME_ASSET="project-rules-$TAG.tar.gz"
FILE_TARBALL="$DIRECTORY_BUNDLE/$NAME_ASSET"
FILE_SUMS="$DIRECTORY_BUNDLE/SHA256SUMS"
FILE_MANIFEST_SUMS="$DIRECTORY_BUNDLE/MANIFEST.sha256"
FILE_VERSION="$DIRECTORY_BUNDLE/VERSION"
FILE_NOTES="$DIRECTORY_BUNDLE/RELEASE-NOTES.md"

for file_required in "$FILE_TARBALL" "$FILE_SUMS" "$FILE_MANIFEST_SUMS" "$FILE_VERSION" "$FILE_NOTES"; do
    [ -f "$file_required" ] || fail "missing bundle artifact: $file_required"
done

# Populate local user cache when writable so local projects never need a round-trip.
DIRECTORY_CACHE=${RULES_CACHE_DIR:-"${XDG_CACHE_HOME:-$HOME/.cache}/project-rules"}
if mkdir -p "$DIRECTORY_CACHE" 2>/dev/null && [ -w "$DIRECTORY_CACHE" ]; then
    cp "$FILE_TARBALL" "$DIRECTORY_CACHE/$NAME_ASSET.tmp.$$" 2>/dev/null \
        && mv -f "$DIRECTORY_CACHE/$NAME_ASSET.tmp.$$" "$DIRECTORY_CACHE/$NAME_ASSET" 2>/dev/null \
        || rm -f "$DIRECTORY_CACHE/$NAME_ASSET.tmp.$$" 2>/dev/null || true
fi

date_part=${version%.*}
TITLE="$date_part — 00-project-rules ($TAG)"

if [ "$dry_run" -eq 1 ]; then
    echo "rules-publish: dry run: would push $branch and $TAG to $PUSH_REMOTE ($repository_slug)"
    echo "rules-publish: dry run: would publish $NAME_ASSET, SHA256SUMS, MANIFEST.sha256, VERSION to GitHub Release $TAG"
    exit 0
fi

command -v gh >/dev/null 2>&1 || fail 'the GitHub CLI (gh) is required to publish releases'
gh auth status >/dev/null 2>&1 || fail "gh is not authenticated; run 'gh auth login' or set GH_TOKEN"

push_if_needed() {
    ref_local=$(git rev-parse "$1")
    ref_remote=$(git ls-remote --refs "$PUSH_REMOTE" "$1" 2>/dev/null | awk '{print $1}' | head -n 1)
    if [ "$ref_local" = "$ref_remote" ]; then
        echo "rules-publish: $PUSH_REMOTE already has $2"
        return 0
    fi
    git push "$PUSH_REMOTE" "$1" || fail "could not push $2 to $PUSH_REMOTE"
    echo "rules-publish: pushed $2"
}

push_if_needed "refs/heads/$branch" "branch $branch"
push_if_needed "refs/tags/$TAG" "tag $TAG"

if gh release view "$TAG" --repo "$repository_slug" >/dev/null 2>&1; then
    echo "rules-publish: updating existing GitHub Release $TAG on $repository_slug"
    gh release upload "$TAG" --repo "$repository_slug" \
        "$FILE_TARBALL" "$FILE_SUMS" "$FILE_MANIFEST_SUMS" "$FILE_VERSION" --clobber
else
    gh release create "$TAG" --repo "$repository_slug" \
        --title "$TITLE" \
        --notes-file "$FILE_NOTES" \
        "$FILE_TARBALL" "$FILE_SUMS" "$FILE_MANIFEST_SUMS" "$FILE_VERSION"
fi

echo "rules-publish: published $TAG to https://github.com/$repository_slug/releases/tag/$TAG"
exit 0
