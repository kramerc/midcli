#!/usr/bin/env bash
# Run in a clean clone of the packaging fork. Tests override the upstream URL.
set -euo pipefail
upstream_url=${UPSTREAM_URL:-https://github.com/truenas/midcli.git}
if [ -n "$(git status --porcelain)" ]; then
    echo 'Upstream synchronization requires a clean checkout.' >&2
    exit 1
fi
git fetch --no-tags origin refs/heads/master:refs/remotes/origin/master
git merge --ff-only origin/master
fork_head=$(git rev-parse HEAD)
git fetch --no-tags "$upstream_url" refs/heads/master
upstream_head=$(git rev-parse FETCH_HEAD)
changed=false
if ! git merge-base --is-ancestor "$upstream_head" HEAD; then
    # Record upstream ancestry, but keep this fork's workflow definitions.
    if ! git merge --no-ff --no-commit "$upstream_head"; then
        if ! git rev-parse --verify -q MERGE_HEAD >/dev/null; then
            exit 1
        fi
    fi
    while IFS= read -r conflict; do
        case "$conflict" in
            ''|.github/workflows/*) ;;
            *)
                git merge --abort
                echo "Upstream merge conflict in $conflict; remote master was not changed." >&2
                exit 1
                ;;
        esac
    done < <(git diff --name-only --diff-filter=U)
    git restore --source="$fork_head" --staged --worktree -- .github/workflows
    git commit -m "Merge upstream truenas/midcli (${upstream_head:0:12})"
    # A concurrent change to master causes rejection, never a forced update.
    git push origin HEAD:refs/heads/master
    changed=true
fi
sha=$(git rev-parse HEAD)
printf 'changed=%s\nsha=%s\nupstream=%s\n' "$changed" "$sha" "$upstream_head" >> "${GITHUB_OUTPUT:-/dev/null}"
printf 'Upstream: %s; fork: %s; merged: %s\n' "$upstream_head" "$sha" "$changed" | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
