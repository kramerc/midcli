#!/usr/bin/env bash
set -euo pipefail
script=$(realpath "$(dirname "$0")/../sync-upstream.sh")
test_root=$(mktemp -d)
trap 'rm -rf "$test_root"' EXIT
cd "$test_root"
git init -q --bare --initial-branch=master upstream.git
git init -q --bare --initial-branch=master origin.git
git init -q --initial-branch=master author
cd author
git config user.name 'Sync test'
git config user.email test@example.invalid
mkdir -p .github/workflows
echo base > source.txt
echo upstream-v1 > .github/workflows/build.yml
git add .
git -c commit.gpgsign=false commit -qm base
git remote add upstream "$test_root/upstream.git"
git remote add origin "$test_root/origin.git"
git push -q upstream master
git push -q origin master
git clone -q "$test_root/origin.git" "$test_root/fork"
cd "$test_root/fork"
git config user.name 'Sync test'
git config user.email test@example.invalid
git config commit.gpgsign false
echo fork-publisher > .github/workflows/build.yml
git add .
git commit -qm 'Fork publishing workflow'
git push -q origin master

cd "$test_root/author"
echo updated > source.txt
echo upstream-v2 > .github/workflows/build.yml
echo new-upstream-workflow > .github/workflows/new.yml
git add .
git -c commit.gpgsign=false commit -qm 'Upstream source and workflow update'
git push -q upstream master
upstream_head=$(git rev-parse HEAD)
cd "$test_root/fork"
export UPSTREAM_URL="$test_root/upstream.git"
export GITHUB_OUTPUT="$test_root/output"
export GITHUB_STEP_SUMMARY="$test_root/summary"
bash "$script"
test "$(cat source.txt)" = updated
test "$(cat .github/workflows/build.yml)" = fork-publisher
test ! -e .github/workflows/new.yml
git merge-base --is-ancestor "$upstream_head" HEAD
grep -qx changed=true "$GITHUB_OUTPUT"
merged_head=$(git rev-parse HEAD)
test "$(git --git-dir="$test_root/origin.git" rev-parse master)" = "$merged_head"

# An unchanged upstream must not create another commit or push.
: > "$GITHUB_OUTPUT"
bash "$script"
grep -qx changed=false "$GITHUB_OUTPUT"
test "$(git rev-parse HEAD)" = "$merged_head"

# Source conflicts must abort and leave the remote and working tree untouched.
echo fork-change > source.txt
git add source.txt
git commit -qm 'Local source change'
git push -q origin master
before_conflict=$(git rev-parse HEAD)
cd "$test_root/author"
echo incompatible-upstream-change > source.txt
git add source.txt
git -c commit.gpgsign=false commit -qm 'Conflicting upstream change'
git push -q upstream master
cd "$test_root/fork"
if bash "$script"; then
    echo 'Expected source conflict to stop synchronization' >&2
    exit 1
fi
test "$(git rev-parse HEAD)" = "$before_conflict"
test "$(git --git-dir="$test_root/origin.git" rev-parse master)" = "$before_conflict"
test -z "$(git status --porcelain)"
echo 'PASS: upstream merge, workflow preservation, no-op and conflict protection'
