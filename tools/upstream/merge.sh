#!/usr/bin/env bash
# Merge an upstream LibreChat release into the checked-out branch, without
# committing, keeping .github as ours.
#
#   tools/upstream/merge.sh <tag>   (the tag fetched already)
#
# .github belongs to this fork: our CI, the upstream autopilot, the AKS image
# build, our templates. Upstream's workflows publish images, promote branches,
# retarget PRs and so on, and must not run here; its CODEOWNERS names people
# outside BF. So whatever the release changes under .github is dropped: files
# it adds are removed, and every path is reset to ours. Upstream's .github
# changes are therefore never conflicts either.
#
# Leaves the merge in progress. Writes the files still conflicting to
# conflicts.txt (empty when clean) and exits 0 when clean, 1 otherwise.
set -uo pipefail

tag=$1
git merge --no-ff --no-commit "$tag" > merge.log 2>&1
status=$?
if [ $status -ne 0 ] && ! git rev-parse -q --verify MERGE_HEAD > /dev/null; then
  cat merge.log >&2
  exit 2 # not a conflict: the merge did not start
fi

# .github exactly as ours: drop the merged index entries (conflicted ones
# included), restore ours, and delete what upstream added (now untracked).
git rm -r -q --cached --ignore-unmatch -- .github
git checkout HEAD -- .github
git clean -fdq -- .github

git diff --name-only --diff-filter=U > conflicts.txt
[ -s conflicts.txt ] && exit 1
exit 0
