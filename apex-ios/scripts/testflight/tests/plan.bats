#!/usr/bin/env bats
bats_require_minimum_version 1.5.0
# scripts/testflight/plan.sh: whether the iOS TestFlight workflow uploads (true/false), and when it refuses a
# dispatch. Every `[[ ]]` ends in `|| false`: on macOS's bash 3.2 a failing `[[ ]]` that is not a test's last
# command does not fail the test.

APEX_IOS="$BATS_TEST_DIRNAME/../../.."

setup() {
  export TMPDIR="$BATS_TEST_TMPDIR"
  FIX="$BATS_TEST_TMPDIR/repo"
  mkdir -p "$FIX/apex-ios/scripts/testflight" "$FIX/bin"
  cp "$APEX_IOS/scripts/testflight/plan.sh" "$FIX/apex-ios/scripts/testflight/"
  git -C "$FIX" init -q -b main
  git -C "$FIX" config user.email t@example.com
  git -C "$FIX" config user.name t
  cd "$FIX"
  git add -A && git commit -qm scripts

  # Stub gh: answers from files. runs: "<id> <title>" lines (newest first), and the query it was asked with in
  # runs-query; jobs-<id>: the upload job's conclusion; ios-green-<sha>: how many green iOS push runs the commit has.
  # STUB_GH_FAIL=1 makes every call fail.
  export STUB="$BATS_TEST_TMPDIR/stub"
  mkdir -p "$STUB"
  cat >"$FIX/bin/gh" <<'GH'
#!/usr/bin/env bash
[ -z "${STUB_GH_FAIL:-}" ] || { echo "gh: HTTP 502" >&2; exit 1; }
case "$2" in
*/workflows/ios-testflight.yml/runs*) echo "$2" >"$STUB/runs-query"; cat "$STUB/runs" 2>/dev/null ;;
*/runs/*/jobs) id="${2%/jobs}"; cat "$STUB/jobs-${id##*/}" 2>/dev/null ;;
*/workflows/ios.yml/runs*) sha="${2#*head_sha=}"; cat "$STUB/ios-green-${sha%%&*}" 2>/dev/null || echo 0 ;;
*) echo "unexpected: $*" >&2; exit 1 ;;
esac
GH
  chmod +x "$FIX/bin/gh"
  export APEX_GH="$FIX/bin/gh" GITHUB_REPOSITORY=owner/repo
}

# Commits a change to each path given and prints the new commit's sha.
commit() {
  for path in "$@"; do
    mkdir -p "$(dirname "$path")"
    printf 'changed %s\n' "$RANDOM" >>"$path"
  done
  git add -A && git commit -qm change && git rev-parse HEAD
}

# Records an earlier APEX Dev upload run. Call newest first, as the API lists them.
run_record() { # <id> <sha> <upload job conclusion>
  echo "$1 iOS TestFlight APEX Dev $2" >>"$STUB/runs"
  echo "$3" >"$STUB/jobs-$1"
}

plan() { run -0 --separate-stderr apex-ios/scripts/testflight/plan.sh "$@"; }

@test "skips APEX Dev when only docs and Markdown changed since the last upload" {
  uploaded="$(commit apex-ios/App/A.swift)"
  commit apex-ios/docs/a.html >/dev/null
  head="$(commit apex-ios/README.md apex-rn/src/a.ts)"
  run_record 8 "$uploaded" success
  plan workflow_run "$head" refs/heads/main
  [ "$output" = false ]
}

@test "asks only for the earlier runs a merge started, which are APEX Dev's" {
  head="$(commit apex-ios/App/A.swift)"
  plan workflow_run "$head" refs/heads/main
  [[ "$(cat "$STUB/runs-query")" == *"event=workflow_run"* ]] || false
}

@test "uploads APEX Dev when the app changed anywhere since the last upload, even in an earlier merge" {
  uploaded="$(commit apex-ios/App/A.swift)"
  commit apex-ios/project.yml >/dev/null # merge A: its run was replaced
  head="$(commit apex-ios/docs/a.md)"     # merge B: docs only
  run_record 8 "$uploaded" success
  plan workflow_run "$head" refs/heads/main
  [ "$output" = true ]
}

@test "a run that skipped or failed its upload isn't the last upload" {
  uploaded="$(commit apex-ios/App/A.swift)"
  skipped="$(commit apex-ios/App/A.swift)"
  head="$(commit apex-ios/docs/a.md)"
  run_record 9 "$skipped" skipped
  run_record 8 "$skipped" failure
  run_record 7 "$uploaded" success
  plan workflow_run "$head" refs/heads/main
  [ "$output" = true ]
}

@test "uploads APEX Dev when there is no earlier upload, or it can't be found" {
  head="$(commit apex-ios/docs/a.md)"
  plan workflow_run "$head" refs/heads/main
  [ "$output" = true ]
  run_record 8 0123456789abcdef0123456789abcdef01234567 success # not in this history
  plan workflow_run "$head" refs/heads/main
  [ "$output" = true ]
  STUB_GH_FAIL=1 plan workflow_run "$head" refs/heads/main
  [ "$output" = true ]
  [[ "$stderr" == *"couldn't list"* ]] || false
}

@test "a dispatch uploads APEX only from main, and only once the iOS workflow has passed for it" {
  head="$(commit apex-ios/App/A.swift)"
  run -2 --separate-stderr apex-ios/scripts/testflight/plan.sh workflow_dispatch "$head" refs/heads/feature
  [[ "$stderr" == *"only main"* ]] || false
  run -2 --separate-stderr apex-ios/scripts/testflight/plan.sh workflow_dispatch "$head" refs/heads/main
  [[ "$stderr" == *"hasn't passed"* ]] || false
  echo 1 >"$STUB/ios-green-$head"
  STUB_GH_FAIL=1 run -2 --separate-stderr apex-ios/scripts/testflight/plan.sh workflow_dispatch "$head" refs/heads/main
  [[ "$stderr" == *"hasn't passed"* ]] || false
  plan workflow_dispatch "$head" refs/heads/main
  [ "$output" = true ]
}

# A merge of the React Native side starts no iOS run: main's head then has none, and the iOS merge before it counts.
@test "a dispatch on a head that only changed the React Native app asks about the last iOS merge on main" {
  ios="$(commit apex-ios/App/A.swift)"
  git checkout -q -b rn && commit apex-rn/src/a.ts >/dev/null && git checkout -q main
  git merge -q --no-ff -m "merge rn" rn
  head="$(git rev-parse HEAD)"
  echo 1 >"$STUB/ios-green-$ios"
  plan workflow_dispatch "$head" refs/heads/main
  [ "$output" = true ]
  [[ "$stderr" == *"passed for $ios"* ]] || false
}

@test "a dispatch asks about the merge commit on main, not a commit inside the merged branch" {
  git checkout -q -b feature && inside="$(commit apex-ios/App/A.swift)" && git checkout -q main
  git merge -q --no-ff -m "merge feature" feature
  merge="$(git rev-parse HEAD)"
  echo 1 >"$STUB/ios-green-$inside"
  run -2 --separate-stderr apex-ios/scripts/testflight/plan.sh workflow_dispatch "$merge" refs/heads/main
  echo 1 >"$STUB/ios-green-$merge"
  plan workflow_dispatch "$merge" refs/heads/main
  [ "$output" = true ]
}

# The plan's iOS paths are what starts the iOS workflow: a path added to one and not the other would make the plan
# ask about the wrong commit, or skip a change that runs the iOS checks.
@test "the plan's iOS paths are the iOS workflow's, for its pushes and its pull requests" {
  plan_paths="$(sed -n '/^ios_paths=(/,/)/p' "$APEX_IOS/scripts/testflight/plan.sh" | tr -d '()\t' |
    sed 's/^ios_paths=//' | tr ' ' '\n' | sed '/^$/d' | sort)"
  for trigger in pull_request push; do
    workflow_paths="$(sed -n "/^  $trigger:/,/paths:/p" "$APEX_IOS/../.github/workflows/ios.yml" | grep 'paths:' |
      grep -oE "'[^']+'" | tr -d "'" | sed 's#/\*\*$##' | sort)"
    [ -n "$workflow_paths" ] && [ "$plan_paths" = "$workflow_paths" ] || { echo "$trigger: $workflow_paths / $plan_paths"; false; }
  done
}
