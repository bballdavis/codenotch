#!/usr/bin/env bash
set -euo pipefail

usage() {
    printf 'Usage: %s check | prepare [worktree-directory]\n' "${0##*/}" >&2
    exit 2
}

mode=${1:-check}
case "$mode" in
    check) [[ $# -le 1 ]] || usage ;;
    prepare) [[ $# -le 2 ]] || usage ;;
    *) usage ;;
esac

cd "$(git rev-parse --show-toplevel)"
# The fork branch upstream merges into. Work lands on dev; main only takes releases.
base=${SYNC_BASE:-dev}
if ! git remote get-url upstream >/dev/null 2>&1; then
    printf 'Add the upstream remote first: git remote add upstream https://github.com/vinzdg/codenotch.git\n' >&2
    exit 1
fi

git fetch --quiet origin refs/heads/$base:refs/remotes/origin/$base
git fetch --quiet upstream refs/heads/main:refs/remotes/upstream/main

fork=$(git rev-parse refs/remotes/origin/$base)
upstream=$(git rev-parse refs/remotes/upstream/main)
if ! git merge-base --is-ancestor "$upstream" "$fork" && [[ $(git rev-parse --is-shallow-repository) == true ]]; then
    git fetch --quiet --unshallow origin refs/heads/$base:refs/remotes/origin/$base
    git fetch --quiet upstream refs/heads/main:refs/remotes/upstream/main
    fork=$(git rev-parse refs/remotes/origin/$base)
    upstream=$(git rev-parse refs/remotes/upstream/main)
fi

if git merge-base --is-ancestor "$upstream" "$fork"; then
    printf 'origin/%s already includes upstream/main (%s).\n' "$base" "$upstream"
    exit 0
fi
if ! git merge-base "$fork" "$upstream" >/dev/null; then
    printf 'No common ancestor found for origin/'"$base"' and upstream/main. Check the remotes.\n' >&2
    exit 1
fi

printf 'Upstream commits to integrate (%s → %s)\n' "${fork:0:10}" "${upstream:0:10}"
git log --oneline "$fork..$upstream"
[[ $mode == prepare ]] || exit 0

branch="upstream/sync/${upstream:0:10}-${fork:0:10}"
worktree=${2:-}
if [[ -z $worktree ]]; then
    worktree=$(mktemp -d "${TMPDIR:-/tmp}/codenotchlive-sync.XXXXXX")
fi

git worktree add -b "$branch" "$worktree" "$fork"
printf 'Candidate branch %s in %s\n' "$branch" "$worktree"
if ! git -C "$worktree" merge --no-ff --no-edit "$upstream"; then
    printf 'Merge needs attention in %s. The current checkout is unchanged.\n' "$worktree" >&2
    git -C "$worktree" status --short >&2
    exit 1
fi
printf 'Review and test the candidate before pushing it to origin.\n'
