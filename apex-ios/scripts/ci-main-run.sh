#!/usr/bin/env bash
# Whether a push to main needs CI's full `checks` run: `ci-main-run.sh <sha>`, run by .github/workflows/ios.yml on
# every push to main. Prints `full=true` or `full=false` for $GITHUB_OUTPUT, and on stderr why.
#
# Ben, 2026-12-02, issue 232 ("Yes", to: may CI skip the run on main after a merge, when the pull request's own run
# already passed? at least until Dec 5): the xcode-27 runner serves one job at a time, and a merge's run on main
# repeats what its pull request's run checked. So no full run for the merge of a pull request whose head's latest
# `checks` run passed. Two things still run in full:
# - anything else pushed to main, and any doubt (GitHub could not be asked);
# - a merge whose pull request saved a package cache of its own. A pull request reads its base branch's caches and
#   saves its own only when none matched (.github/actions/xcode-setup), so main has none for that key, and only
#   main's run can save one every later pull request reads.
set -euo pipefail

sha="$1"
repo="${GITHUB_REPOSITORY:?GITHUB_REPOSITORY is not set}"

full() {
  echo "full run: $1" >&2
  echo "full=true"
  exit 0
}

pull="$(gh api "repos/$repo/commits/$sha/pulls" | jq -r --arg sha "$sha" \
  'map(select(.merged_at != null and .merge_commit_sha == $sha)) | first // empty | "\(.number) \(.head.sha)"')" ||
  full "could not ask GitHub which pull request $sha merges"
[ -n "$pull" ] || full "$sha is not the merge of a pull request"
read -r number head <<<"$pull"

latest="$(gh api "repos/$repo/commits/$head/check-runs?check_name=checks" |
  jq -r '.check_runs | sort_by(.started_at) | last | .conclusion // empty')" ||
  full "could not ask GitHub how pull request #$number's head $head did"
[ "$latest" = success ] || full "pull request #$number's head $head did not pass checks"

caches="$(gh api "repos/$repo/actions/caches?ref=refs/pull/$number/merge" | jq -r '.total_count')" ||
  full "could not ask GitHub for pull request #$number's caches"
[ "$caches" = 0 ] || full "pull request #$number saved its own package cache, so main's run saves one"

echo "no full run: $sha merges pull request #$number, whose head $head passed checks" >&2
echo "full=false"
