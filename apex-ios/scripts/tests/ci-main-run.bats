#!/usr/bin/env bats
bats_require_minimum_version 1.5.0

# scripts/ci-main-run.sh: whether a push to main needs CI's full `checks` run (Ben, 2026-12-02, issue 232). It prints
# `full=false` only for the merge of a pull request whose head passed `checks` and that left main's package cache
# usable; anything else, and any doubt, prints `full=true`. `gh` is a stand-in on PATH that answers each of the three
# API calls, matched on its exact path, with STUB_PULLS, STUB_RUNS and STUB_CACHES, fails on any other path, and fails
# every call when STUB_GH_STATUS is set or the one call whose path contains STUB_GH_FAIL_ON, so nothing here reaches
# GitHub. Every `[[ ]]` below ends in `|| false`: on macOS's bash 3.2 a failing `[[ ]]` that is not a test's last
# command does not fail the test.
SCRIPTS="$BATS_TEST_DIRNAME/.."
SHA=m3rge
HEAD=h3ad

setup() {
  mkdir -p "$BATS_TEST_TMPDIR/bin"
  cat >"$BATS_TEST_TMPDIR/bin/gh" <<'STUB'
#!/usr/bin/env bash
[ -z "${STUB_GH_STATUS:-}" ] || exit "$STUB_GH_STATUS"
[ -z "${STUB_GH_FAIL_ON:-}" ] || [[ "$2" != *"$STUB_GH_FAIL_ON"* ]] || exit 1
case "$1 $2" in
  "api repos/o/r/commits/$SHA/pulls") echo "$STUB_PULLS" ;;
  "api repos/o/r/commits/$HEAD/check-runs?check_name=checks") echo "$STUB_RUNS" ;;
  "api repos/o/r/actions/caches?ref=refs/pull/7/merge") echo "$STUB_CACHES" ;;
  *) echo "unexpected gh call: $*" >&2; exit 9 ;;
esac
STUB
  chmod +x "$BATS_TEST_TMPDIR/bin/gh"
  PATH="$BATS_TEST_TMPDIR/bin:$PATH"
  export GITHUB_REPOSITORY=o/r STUB_GH_STATUS= STUB_GH_FAIL_ON= SHA HEAD
  export STUB_PULLS="[{\"number\": 7, \"merged_at\": \"2026-12-02T17:00:00Z\", \"merge_commit_sha\": \"$SHA\", \"head\": {\"sha\": \"$HEAD\"}}]"
  export STUB_RUNS='{"check_runs": [{"conclusion": "success", "started_at": "2026-12-02T16:00:00Z"}]}'
  export STUB_CACHES='{"total_count": 0}'
}

ask() { run --separate-stderr "$SCRIPTS/ci-main-run.sh" "$SHA"; }

full() {
  [ "$status" -eq 0 ]
  [ "$output" = "full=true" ]
  [[ "$stderr" == "full run: $1"* ]] || false
}

@test "the merge of a pull request whose head passed checks skips the full run" {
  ask
  [ "$status" -eq 0 ]
  [ "$output" = "full=false" ]
  [ "$stderr" = "no full run: $SHA merges pull request #7, whose head $HEAD passed checks" ]
}

@test "a push that is no pull request's merge runs in full" {
  STUB_PULLS='[]' ask
  full "$SHA is not the merge of a pull request"
}

@test "a commit a pull request only contains, not its merge, runs in full" {
  STUB_PULLS="[{\"number\": 7, \"merged_at\": \"2026-12-02T17:00:00Z\", \"merge_commit_sha\": \"other\", \"head\": {\"sha\": \"$HEAD\"}}]" ask
  full "$SHA is not the merge of a pull request"
}

@test "a pull request that is open, not merged, runs in full" {
  STUB_PULLS="[{\"number\": 7, \"merged_at\": null, \"merge_commit_sha\": \"$SHA\", \"head\": {\"sha\": \"$HEAD\"}}]" ask
  full "$SHA is not the merge of a pull request"
}

@test "a head with no checks run runs in full" {
  STUB_RUNS='{"check_runs": []}' ask
  full "pull request #7's head $HEAD did not pass checks"
}

@test "a head whose latest checks run failed runs in full, though an earlier one passed" {
  STUB_RUNS='{"check_runs": [{"conclusion": "failure", "started_at": "2026-12-02T16:30:00Z"}, {"conclusion": "success", "started_at": "2026-12-02T16:00:00Z"}]}' ask
  full "pull request #7's head $HEAD did not pass checks"
}

@test "a head whose latest checks run is still going runs in full" {
  STUB_RUNS='{"check_runs": [{"conclusion": null, "started_at": "2026-12-02T16:30:00Z"}, {"conclusion": "success", "started_at": "2026-12-02T16:00:00Z"}]}' ask
  full "pull request #7's head $HEAD did not pass checks"
}

@test "a pull request that saved its own package cache runs in full, so main saves one for the next pull requests" {
  STUB_CACHES='{"total_count": 1}' ask
  full "pull request #7 saved its own package cache"
}

@test "when GitHub cannot be asked, it runs in full" {
  STUB_GH_STATUS=1 ask
  full "could not ask GitHub"
}

@test "when GitHub cannot be asked about the head's checks alone, it runs in full" {
  STUB_GH_FAIL_ON=check-runs ask
  full "could not ask GitHub how pull request #7's head $HEAD did"
}

@test "when GitHub cannot be asked for the pull request's caches alone, it runs in full" {
  STUB_GH_FAIL_ON=actions/caches ask
  full "could not ask GitHub for pull request #7's caches"
}
