#!/usr/bin/env bash
set -euo pipefail

version_pattern='^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$'
if [[ "$GITHUB_REF_TYPE" != tag || ! "$GITHUB_REF_NAME" =~ $version_pattern ]]; then
    echo "Select a stable release tag in vX.Y.Z format." >&2
    exit 1
fi

git fetch --prune origin refs/heads/main:refs/remotes/origin/main 'refs/tags/*:refs/tags/*'
commit=$(git rev-parse HEAD)
if ! tag_commit=$(git rev-parse --verify "refs/tags/$GITHUB_REF_NAME^{commit}") ||
    [[ "$tag_commit" != "$commit" ]]; then
    echo "The release tag was removed or moved after this run was queued." >&2
    exit 1
fi

# The promoted revision must be on main itself, including its release merges.
main_history=$(git rev-list --first-parent refs/remotes/origin/main)
if ! grep -Fxq "$commit" <<< "$main_history"; then
    echo "The release tag must point to a commit on main's first-parent history." >&2
    exit 1
fi

stable_tags=$(git tag --list 'v*' --sort=-version:refname)
newest=''
while IFS= read -r candidate; do
    if [[ "$candidate" =~ $version_pattern ]] &&
        candidate_commit=$(git rev-parse --verify "refs/tags/$candidate^{commit}") &&
        grep -Fxq "$candidate_commit" <<< "$main_history"; then
        newest=$candidate
        break
    fi
done <<< "$stable_tags"
if [[ -z "$newest" ]]; then
    echo "No stable release tag found on main." >&2
    exit 1
fi

publish_latest=false
if [[ "$newest" == "$GITHUB_REF_NAME" ]]; then
    publish_latest=true
fi
{
    echo "latest=$publish_latest"
    echo "commit=$commit"
    echo "sha_tag=sha-${commit:0:7}"
} >> "$GITHUB_OUTPUT"
