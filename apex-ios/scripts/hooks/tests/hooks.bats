#!/usr/bin/env bats

# Every `[[ ]]` below ends in `|| false`: on macOS's bash 3.2 a failing `[[ ]]` that is not a test's last command
# does not fail the test.
HOOKS="$BATS_TEST_DIRNAME/.."
SCRIPTS="$BATS_TEST_DIRNAME/../.."
REPO="$BATS_TEST_DIRNAME/../../../.."

# A repo with one commit on main, holding apex-ios/A.swift and apex-ios/.gitignore.
make_repo() {
  mkdir -p "$1/apex-ios"
  git -C "$1" init -q -b main
  git -C "$1" config user.email t@example.com
  git -C "$1" config user.name t
  printf '.build/\n' >"$1/apex-ios/.gitignore"
  printf 'let a = 1\n' >"$1/apex-ios/A.swift"
  git -C "$1" add -A
  git -C "$1" commit -q -m first
}

setup() {
  export TMPDIR="$BATS_TEST_TMPDIR"
  export CLAUDE_PROJECT_DIR="$BATS_TEST_TMPDIR/repo"
  export APEX_FAST_CMD="true"
  # The Mac's simulator-run lock is a file of the test's own: a real gate on this Mac must not hold these tests up.
  export APEX_TURN_LOCK="$BATS_TEST_TMPDIR/mac-turn.lock"
  make_repo "$CLAUDE_PROJECT_DIR"
  cd "$CLAUDE_PROJECT_DIR"
  # Stubs append to this file whenever Fast runs.
  export RAN="$BATS_TEST_TMPDIR/ran"
}

fast_ran() { [ -s "$RAN" ]; }
fast_did_not_run() { [ ! -s "$RAN" ]; }
set_swift() { printf '%s\n' "$1" >"$CLAUDE_PROJECT_DIR/apex-ios/A.swift"; }

edit_json() { printf '{"session_id":"s1","tool_name":"Edit","tool_input":{"file_path":"%s"}}' "$1"; }
bash_json() { jq -n --arg c "$1" '{session_id:"s1",tool_name:"Bash",tool_input:{command:$c}}'; }
stop_json() { echo '{"session_id":"s1","hook_event_name":"Stop"}'; }

# Puts a stand-in for a tool on PATH that records its arguments in $BATS_TEST_TMPDIR/<tool>-calls.
stub() {
  mkdir -p "$BATS_TEST_TMPDIR/bin"
  printf '#!/bin/sh\necho "$@" >>"%s"\n' "$BATS_TEST_TMPDIR/$1-calls" >"$BATS_TEST_TMPDIR/bin/$1"
  chmod +x "$BATS_TEST_TMPDIR/bin/$1"
  PATH="$BATS_TEST_TMPDIR/bin:$PATH"
}

@test "guard blocks edits inside the xcodeproj" {
  run bash -c "'$HOOKS/guard-generated.sh' <<<'$(edit_json /r/apex-ios/Apex.xcodeproj/project.pbxproj)'"
  [ "$status" -eq 2 ]
  [[ "$output" == *"make -C apex-ios generate"* ]] || false
}

@test "guard blocks edits under Generated" {
  run bash -c "'$HOOKS/guard-generated.sh' <<<'$(edit_json /r/apex-ios/Packages/ApexKit/Sources/Screens/Generated/Tokens.swift)'"
  [ "$status" -eq 2 ]
}

@test "guard allows edits elsewhere" {
  run bash -c "'$HOOKS/guard-generated.sh' <<<'$(edit_json /r/apex-ios/App/Home.swift)'"
  [ "$status" -eq 0 ]
}

@test "guard allows a Generated folder outside apex-ios" {
  run bash -c "'$HOOKS/guard-generated.sh' <<<'$(edit_json /r/apex-rn/src/Generated/x.ts)'"
  [ "$status" -eq 0 ]
}

@test "guard blocks --no-verify" {
  run bash -c "'$HOOKS/guard-hook-bypass.sh' <<<'$(bash_json 'git commit --no-verify -m x')'"
  [ "$status" -eq 2 ]
}

@test "guard blocks git -c core.hooksPath" {
  run bash -c "'$HOOKS/guard-hook-bypass.sh' <<<'$(bash_json 'git -c core.hooksPath=/dev/null commit -m x')'"
  [ "$status" -eq 2 ]
}

@test "guard allows a normal commit" {
  run bash -c "'$HOOKS/guard-hook-bypass.sh' <<<'$(bash_json 'git commit -m x')'"
  [ "$status" -eq 0 ]
}

@test "stop gate passes without running Fast when no Swift changed since green" {
  set_swift 'let a = 2'
  "$HOOKS/swift-fingerprint.sh" record "$("$HOOKS/swift-fingerprint.sh")"
  export APEX_FAST_CMD="echo ran >>'$RAN'; exit 1"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  fast_did_not_run
}

@test "stop gate runs Fast after a Swift change made by any means and blocks on failure" {
  "$HOOKS/swift-fingerprint.sh" record "$("$HOOKS/swift-fingerprint.sh")"
  set_swift 'let a = 2'
  export APEX_FAST_CMD="echo ran >>'$RAN'; echo 'Test testFoo failed'; exit 1"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$(jq -r .decision <<<"$output")" = "block" ]
  [[ "$(jq -r .reason <<<"$output")" == *"make -C apex-ios fast failed"* ]] || false
  fast_ran
}

@test "after a pass a second stop is a no-op" {
  set_swift 'let a = 2'
  export APEX_FAST_CMD="echo ran >>'$RAN'"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  [ "$(wc -l <"$RAN")" -eq 1 ]
}

@test "a committed change that was never verified still runs Fast" {
  "$HOOKS/swift-fingerprint.sh" record "$("$HOOKS/swift-fingerprint.sh")"
  git -C "$CLAUDE_PROJECT_DIR" checkout -q -b work
  set_swift 'let a = 3'
  git -C "$CLAUDE_PROJECT_DIR" add -A
  git -C "$CLAUDE_PROJECT_DIR" commit -q -m change
  export APEX_FAST_CMD="echo ran >>'$RAN'"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  fast_ran
}

@test "a branch with no change under apex-ios never runs Fast, with no green record" {
  git -C "$CLAUDE_PROJECT_DIR" checkout -q -b rn-work
  mkdir -p "$CLAUDE_PROJECT_DIR/apex-rn"
  printf 'export const a = 1\n' >"$CLAUDE_PROJECT_DIR/apex-rn/app.ts"
  git -C "$CLAUDE_PROJECT_DIR" add -A
  git -C "$CLAUDE_PROJECT_DIR" commit -q -m rn
  printf 'export const a = 2\n' >"$CLAUDE_PROJECT_DIR/apex-rn/app.ts"
  export APEX_FAST_CMD="echo ran >>'$RAN'; exit 1"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  fast_did_not_run
}

@test "a branch behind main is compared with where it left main, not with main's tip" {
  git -C "$CLAUDE_PROJECT_DIR" checkout -q -b rn-work
  mkdir -p "$CLAUDE_PROJECT_DIR/apex-rn"
  printf 'export const a = 1\n' >"$CLAUDE_PROJECT_DIR/apex-rn/app.ts"
  git -C "$CLAUDE_PROJECT_DIR" add -A
  git -C "$CLAUDE_PROJECT_DIR" commit -q -m rn
  # main moves on with a Swift change this branch never saw.
  git -C "$CLAUDE_PROJECT_DIR" checkout -q main
  set_swift 'let a = 2'
  git -C "$CLAUDE_PROJECT_DIR" commit -q -am swift
  git -C "$CLAUDE_PROJECT_DIR" checkout -q rn-work
  export APEX_FAST_CMD="echo ran >>'$RAN'; exit 1"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  fast_did_not_run
}

@test "origin/main is the base when it exists, even if the local main is stale" {
  # origin/main gains a Swift commit; the local main never hears of it; the branch starts from origin/main.
  local origin="$BATS_TEST_TMPDIR/origin.git"
  git clone -q --bare "$CLAUDE_PROJECT_DIR" "$origin"
  git -C "$CLAUDE_PROJECT_DIR" remote add origin "$origin"
  set_swift 'let a = 2'
  git -C "$CLAUDE_PROJECT_DIR" commit -q -am swift
  git -C "$CLAUDE_PROJECT_DIR" push -q origin main
  git -C "$CLAUDE_PROJECT_DIR" checkout -q -b rn-work
  git -C "$CLAUDE_PROJECT_DIR" branch -f main HEAD~1
  mkdir -p "$CLAUDE_PROJECT_DIR/apex-rn"
  printf 'export const a = 1\n' >"$CLAUDE_PROJECT_DIR/apex-rn/app.ts"
  git -C "$CLAUDE_PROJECT_DIR" add -A
  git -C "$CLAUDE_PROJECT_DIR" commit -q -m rn
  export APEX_FAST_CMD="echo ran >>'$RAN'; exit 1"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  fast_did_not_run
}

@test "an uncommitted Swift change under apex-ios runs Fast with no green record" {
  # A new, untracked file: the working tree counts, not only what is committed.
  printf 'let b = 1\n' >"$CLAUDE_PROJECT_DIR/apex-ios/B.swift"
  export APEX_FAST_CMD="echo ran >>'$RAN'"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  fast_ran
}

@test "on a repo with no main and no origin/main the gate treats Swift as changed" {
  git -C "$CLAUDE_PROJECT_DIR" branch -m main trunk
  export APEX_FAST_CMD="echo ran >>'$RAN'"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  fast_ran
}

@test "a subagent stop with an already-green fingerprint passes" {
  set_swift 'let a = 2'
  "$HOOKS/swift-fingerprint.sh" record "$("$HOOKS/swift-fingerprint.sh")"
  export APEX_FAST_CMD="echo ran >>'$RAN'; exit 1"
  run "$HOOKS/stop-gate.sh" <<<'{"session_id":"s1","agent_id":"a1","hook_event_name":"SubagentStop"}'
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  fast_did_not_run
}

@test "a deleted tracked Swift file that sorts last still runs Fast and blocks on failure" {
  printf 'let z = 1\n' >"$CLAUDE_PROJECT_DIR/apex-ios/Z.swift"
  git -C "$CLAUDE_PROJECT_DIR" add -A
  git -C "$CLAUDE_PROJECT_DIR" commit -q -m files
  "$HOOKS/swift-fingerprint.sh" record "$("$HOOKS/swift-fingerprint.sh")"
  rm "$CLAUDE_PROJECT_DIR/apex-ios/Z.swift"
  export APEX_FAST_CMD="echo ran >>'$RAN'; echo 'error: broken'; exit 1"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  [ "$(jq -r .decision <<<"$output")" = "block" ]
  fast_ran
}

@test "an unexpected internal error blocks with a stop gate error" {
  printf '#!/bin/sh\nexit 1\n' >"$BATS_TEST_TMPDIR/broken.sh"
  chmod +x "$BATS_TEST_TMPDIR/broken.sh"
  export APEX_FINGERPRINT_CMD="$BATS_TEST_TMPDIR/broken.sh"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  [ "$(jq -r .decision <<<"$output")" = "block" ]
  [[ "$(jq -r .reason <<<"$output")" == *"stop gate error"* ]] || false
  [ -z "$(find "$TMPDIR" -maxdepth 1 -name 'apex-fast.lock.*')" ]
}

@test "a subagent keeps its own attempt counter" {
  set_swift 'let a = 4'
  export APEX_FAST_CMD="exit 1"
  run "$HOOKS/stop-gate.sh" <<<'{"session_id":"s1","agent_id":"a1","hook_event_name":"SubagentStop"}'
  [ "$(jq -r .decision <<<"$output")" = "block" ]
  [ -e "$TMPDIR/apex-stop-a1" ]
  [ ! -e "$TMPDIR/apex-stop-s1" ]
}

@test "block reason leads with the failing test, ANSI stripped" {
  set_swift 'let a = 5'
  export APEX_FAST_CMD="printf 'noise\n\033[31mFailing tests:\033[0m\n    HomeTests.testGreeting\n\nmore noise\n'; exit 1"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$(jq -r .reason <<<"$output" | head -n1)" = "    HomeTests.testGreeting" ]
  [[ "$(jq -r .reason <<<"$output")" != *$'\033'* ]] || false
}

@test "guard blocks a short flag after a backslash line continuation" {
  run "$HOOKS/guard-hook-bypass.sh" <<<"$(bash_json $'git commit -m x \\\n  -n')"
  [ "$status" -eq 2 ]
}

@test "guard ignores flags in other commands of the same line" {
  run "$HOOKS/guard-hook-bypass.sh" <<<"$(bash_json 'git commit -m x; head -n1 file')"
  [ "$status" -eq 0 ]
}

@test "stop gate blocks when tests fail and includes the output" {
  set_swift 'let a = 6'
  export APEX_FAST_CMD="echo 'Test testFoo failed'; exit 1"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  [ "$(jq -r .decision <<<"$output")" = "block" ]
  [[ "$(jq -r .reason <<<"$output")" == *"Test testFoo failed"* ]] || false
}

@test "stop gate blocks when make fast exits non-zero with no test output" {
  set_swift 'let a = 7'
  export APEX_FAST_CMD="exit 65"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  [ "$(jq -r .decision <<<"$output")" = "block" ]
}

@test "stop gate hands back after 3 failures" {
  set_swift 'let a = 8'
  export APEX_FAST_CMD="echo boom; exit 1"
  for _ in 1 2; do
    run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
    [ "$(jq -r .decision <<<"$output")" = "block" ]
  done
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  [[ "$(jq -r .systemMessage <<<"$output")" == *"still failing after 3 attempts"* ]] || false
  [[ "$(jq -r .systemMessage <<<"$output")" == *"make -C apex-ios fast"* ]] || false
  [ ! -e "$TMPDIR/apex-stop-s1" ]
}

nojq_path() {
  local bin="$BATS_TEST_TMPDIR/nojq"
  mkdir -p "$bin"
  for tool in bash cat tr mktemp dirname; do ln -sf "$(command -v $tool)" "$bin/$tool"; done
  echo "$bin"
}

@test "stop gate fails open with a message when jq is missing" {
  local bin
  bin="$(nojq_path)"
  run env PATH="$bin" "$bin/bash" "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  [[ "$output" == *"jq missing: Fast gate skipped. Install it: brew install jq"* ]] || false
}

@test "guards still fail closed with a message when jq is missing" {
  local bin
  bin="$(nojq_path)"
  for script in format-on-edit guard-generated guard-hook-bypass guard-status-post; do
    run env PATH="$bin" "$bin/bash" "$HOOKS/$script.sh" <<<"$(stop_json)"
    [ "$status" -eq 2 ]
    [[ "$output" == *"jq missing: brew install jq"* ]] || false
  done
}

@test "every hook passes when the checkout has no apex-ios folder" {
  export CLAUDE_PROJECT_DIR="$BATS_TEST_TMPDIR/old-branch"
  mkdir -p "$CLAUDE_PROJECT_DIR"
  git -C "$CLAUDE_PROJECT_DIR" init -q -b main
  cd "$CLAUDE_PROJECT_DIR"
  export APEX_FAST_CMD="echo ran >>'$RAN'; exit 1"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  fast_did_not_run
  # Even for a generated-looking path, and even without jq: nothing in such a checkout is these hooks' business.
  local bin
  bin="$(nojq_path)"
  for script in stop-gate format-on-edit guard-generated; do
    run env PATH="$bin" "$bin/bash" "$HOOKS/$script.sh" <<<"$(edit_json /r/apex-ios/Apex.xcodeproj/project.pbxproj)"
    [ "$status" -eq 0 ]
    [ -z "$output" ]
  done
}

@test "guard blocks commit -n, short-flag clusters and case variants" {
  for c in 'git commit -n -m x' 'git commit -anm x' 'git commit -nm "msg"' 'git -c core.hookspath=/dev/null commit' 'git commit --NO-VERIFY'; do
    run "$HOOKS/guard-hook-bypass.sh" <<<"$(bash_json "$c")"
    [ "$status" -eq 2 ]
  done
}

@test "guard allows commit -m and git log -n" {
  for c in 'git commit -m "fix"' 'git log -n 3' 'git commit --amend -m x' 'git commit -am "fix"'; do
    run "$HOOKS/guard-hook-bypass.sh" <<<"$(bash_json "$c")"
    [ "$status" -eq 0 ]
  done
}

@test "guard ignores flags mentioned inside a commit message" {
  for c in 'git commit -m "mention --no-verify here"' 'git commit -m "catch commit -n"' "git commit -m 'core.hookspath -n'" 'git commit -am "git commit -n"'; do
    run "$HOOKS/guard-hook-bypass.sh" <<<"$(bash_json "$c")"
    [ "$status" -eq 0 ]
  done
}

@test "guard still blocks a bypass flag alongside a commit message" {
  for c in 'git commit -m "msg" --no-verify' 'git commit -nm "msg"' 'git commit -m "x" -n'; do
    run "$HOOKS/guard-hook-bypass.sh" <<<"$(bash_json "$c")"
    [ "$status" -eq 2 ]
  done
}

@test "concurrent stop gates serialize on the lock" {
  set_swift 'let b = 2'
  export APEX_FAST_CMD="echo start >>'$TMPDIR/log'; sleep 1; echo end >>'$TMPDIR/log'; exit 1"
  "$HOOKS/stop-gate.sh" <<<'{"session_id":"s1"}' &
  "$HOOKS/stop-gate.sh" <<<'{"session_id":"s2"}' &
  wait
  [ "$(wc -l <"$TMPDIR/log")" -eq 4 ]
  # Serialized means the log reads start, end, start, end.
  [ "$(paste -sd' ' "$TMPDIR/log")" = "start end start end" ]
}

@test "gates in two checkouts do not share a lock" {
  local other="$BATS_TEST_TMPDIR/other" first
  make_repo "$other"
  set_swift 'let a = 9'
  printf 'let a = 9\n' >"$other/apex-ios/A.swift"
  APEX_FAST_CMD="sleep 2" "$HOOKS/stop-gate.sh" <<<'{"session_id":"s1"}' &
  first=$!
  sleep 0.3
  run env CLAUDE_PROJECT_DIR="$other" APEX_FAST_CMD="echo ran >>'$RAN'" "$HOOKS/stop-gate.sh" <<<'{"session_id":"s2"}'
  # The second checkout's gate ran Fast and finished while the first still held its own lock.
  kill -0 "$first"
  wait "$first"
  [ "$status" -eq 0 ]
  fast_ran
}

@test "format on edit formats a Swift file under apex-ios" {
  stub swift
  run "$HOOKS/format-on-edit.sh" <<<"$(edit_json "$CLAUDE_PROJECT_DIR/apex-ios/A.swift")"
  [ "$status" -eq 0 ]
  grep -qF "apex-ios/A.swift" "$BATS_TEST_TMPDIR/swift-calls"
}

@test "format on edit ignores a Swift file outside apex-ios" {
  stub swift
  mkdir -p "$CLAUDE_PROJECT_DIR/apex-rn"
  printf 'let x = 1\n' >"$CLAUDE_PROJECT_DIR/apex-rn/x.swift"
  run "$HOOKS/format-on-edit.sh" <<<"$(edit_json "$CLAUDE_PROJECT_DIR/apex-rn/x.swift")"
  [ "$status" -eq 0 ]
  [ ! -e "$BATS_TEST_TMPDIR/swift-calls" ]
}

@test "the fingerprint changes when design/tokens.json changes" {
  mkdir -p "$CLAUDE_PROJECT_DIR/apex-ios/design"
  printf '{}\n' >"$CLAUDE_PROJECT_DIR/apex-ios/design/tokens.json"
  before="$("$HOOKS/swift-fingerprint.sh")"
  printf '{"a":1}\n' >"$CLAUDE_PROJECT_DIR/apex-ios/design/tokens.json"
  [ "$before" != "$("$HOOKS/swift-fingerprint.sh")" ]
}

@test "the fingerprint of a fixed set of files, and of one changed, added and removed, is the pinned value" {
  # The values are what the script printed when it started one shasum per file (before issue 98's speed-up). A
  # recorded green fingerprint must still mean green after a change to how it is computed, so these never move.
  cd "$CLAUDE_PROJECT_DIR/apex-ios"
  mkdir -p design Sources/Deep
  printf '{"a": 1}\n' >design/tokens.json
  printf 'let b = 2\n' >"Sources/Deep/B C.swift"
  printf 'let m = 3\n' >"Sources/Demo · M.swift"
  printf 'let d = 4\n' >D.swift
  printf 'not covered\n' >notes.md
  git add -A && git commit -qm fixed
  [ "$("$HOOKS/swift-fingerprint.sh")" = 525f0e40ca8ffcd2d476e27b964fd55d999f96705668919caa3674a005983910 ]
  set_swift 'let a = 2' # changed
  [ "$("$HOOKS/swift-fingerprint.sh")" = d757356fd910d8d2ba92dd3cadb0742fbab5321d7cdfe163779b4ee4493c7e60 ]
  printf 'let e = 5\n' >E.swift # added, untracked
  [ "$("$HOOKS/swift-fingerprint.sh")" = 8a4fcb389030c92857bafb0e531f6893d2d2feb5e2430cb3f837b15ae6998ff2 ]
  rm D.swift # removed, still tracked
  [ "$("$HOOKS/swift-fingerprint.sh")" = c29fe36896af4459a2eb88f46315a68d7e5909b88b1115e24791a1e840c85fc1 ]
  printf 'more\n' >>notes.md # not covered
  [ "$("$HOOKS/swift-fingerprint.sh")" = c29fe36896af4459a2eb88f46315a68d7e5909b88b1115e24791a1e840c85fc1 ]
}

@test "the fingerprint with a file whose name starts with a dash is the pinned value" {
  # shasum would read such a name as its options. Pinned from the one-shasum-a-file script, like the values above.
  cd "$CLAUDE_PROJECT_DIR/apex-ios"
  printf 'let t = 1\n' >./-top.swift
  run "$HOOKS/swift-fingerprint.sh"
  [ "$status" -eq 0 ]
  [ "$output" = 895a84262bb1fe964713289fb8b445b156ad152bf01cf60f438704b5f5c12e6c ]
}

@test "the fingerprint of no files at all is the pinned value" {
  cd "$CLAUDE_PROJECT_DIR/apex-ios"
  git rm -q A.swift && git commit -qm none
  [ "$("$HOOKS/swift-fingerprint.sh")" = e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855 ]
}

@test "the fingerprint ignores Swift outside apex-ios" {
  before="$("$HOOKS/swift-fingerprint.sh")"
  mkdir -p "$CLAUDE_PROJECT_DIR/apex-rn"
  printf 'let x = 1\n' >"$CLAUDE_PROJECT_DIR/apex-rn/x.swift"
  [ "$before" = "$("$HOOKS/swift-fingerprint.sh")" ]
}

@test "pre-commit runs lint when a file under apex-ios is staged" {
  stub make
  set_swift 'let a = 2'
  git -C "$CLAUDE_PROJECT_DIR" add apex-ios/A.swift
  run "$SCRIPTS/pre-commit"
  [ "$status" -eq 0 ]
  grep -q -- '-C apex-ios lint' "$BATS_TEST_TMPDIR/make-calls"
}

@test "pre-commit does nothing when only other files are staged" {
  stub make
  mkdir -p "$CLAUDE_PROJECT_DIR/apex-rn"
  printf 'export const a = 1\n' >"$CLAUDE_PROJECT_DIR/apex-rn/x.ts"
  git -C "$CLAUDE_PROJECT_DIR" add apex-rn/x.ts
  run "$SCRIPTS/pre-commit"
  [ "$status" -eq 0 ]
  [ ! -e "$BATS_TEST_TMPDIR/make-calls" ]
}

# The wrapper is the file `make setup` copies into the shared git hooks folder, so this is its exact text.
@test "the wrapper passes when the script is missing" {
  run "$SCRIPTS/pre-commit-wrapper"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "the wrapper runs the script when it exists" {
  mkdir -p "$CLAUDE_PROJECT_DIR/apex-ios/scripts"
  printf '#!/bin/sh\nexit 7\n' >"$CLAUDE_PROJECT_DIR/apex-ios/scripts/pre-commit"
  chmod +x "$CLAUDE_PROJECT_DIR/apex-ios/scripts/pre-commit"
  run "$SCRIPTS/pre-commit-wrapper"
  [ "$status" -eq 7 ]
}

@test "settings.json wires every hook script and each one exists" {
  local commands command script
  commands="$(jq -r '.hooks[][].hooks[].command' "$REPO/.claude/settings.json")"
  [ "$(wc -l <<<"$commands")" -eq 6 ]
  while read -r command; do
    [[ "$command" == '"$CLAUDE_PROJECT_DIR"/apex-ios/scripts/hooks/'*.sh ]] || false
    script="$REPO/${command#\"\$CLAUDE_PROJECT_DIR\"/}"
    [ -f "$script" ]
    [ -x "$script" ]
  done <<<"$commands"
  for script in stop-gate format-on-edit guard-generated guard-hook-bypass guard-status-post; do
    grep -qF "/$script.sh" <<<"$commands"
  done
  # The two Bash guards are where they act: before a Bash command runs.
  for script in guard-hook-bypass guard-status-post; do
    jq -e --arg script "/$script.sh" \
      '[.hooks.PreToolUse[] | select(.matcher == "Bash") | .hooks[].command] | any(endswith($script))' \
      "$REPO/.claude/settings.json"
  done
}

# --- guard-status-post: the gate's result reaches GitHub through `make gate` alone (issue 107) ---

@test "guard blocks posting a commit status, through gh or curl" {
  for c in \
    'gh api repos/o/r/statuses/abc123 -f state=success -f context=mac-gate' \
    'gh api -X POST "repos/{owner}/{repo}/statuses/$(git rev-parse HEAD)" -f state=success' \
    'curl -H "Authorization: Bearer $(gh auth token)" -d @s.json https://api.github.com/repos/o/r/statuses/abc123' \
    'cd apex-ios && gh api repos/o/r/statuses/abc123 -f state=success'; do
    run "$HOOKS/guard-status-post.sh" <<<"$(bash_json "$c")"
    [ "$status" -eq 2 ]
    [[ "$output" == "Blocked: a commit status is posted only by the gate (make -C apex-ios gate)"* ]] || false
  done
}

@test "guard blocks the status path written with quotes, capitals or a line continuation" {
  for c in \
    'gh api repos/o/r/"statuses"/abc123 -f state=success' \
    "gh api repos/o/r/'statuses'/abc123 -f state=success" \
    'gh api repos/o/r/STATUSES/abc123 -f state=success' \
    'gh api repos/o/r/sta\tuses/abc123 -f state=success' \
    $'gh api repos/o/r/\\\nstatuses/abc123 -f state=success'; do
    run "$HOOKS/guard-status-post.sh" <<<"$(bash_json "$c")"
    [ "$status" -eq 2 ]
  done
}

@test "guard allows the gate, and reading a commit's statuses and checks" {
  for c in \
    'make -C apex-ios gate' \
    'gh pr checks 107' \
    'gh api repos/o/r/commits/abc123/statuses' \
    'gh api repos/o/r/commits/abc123/status --jq .state' \
    'git status --short' \
    'gh run list --workflow ios.yml'; do
    run "$HOOKS/guard-status-post.sh" <<<"$(bash_json "$c")"
    [ "$status" -eq 0 ]
    [ -z "$output" ]
  done
}

# The gate turn (Ben, 2026-12-03): the stop hook's build waits while another checkout's gate holds the lock in the
# main checkout's apex-ios/build/gate-turn/lock, at most the cap, then builds as always. Poll and cap are shortened.
turn_lock() { echo "$CLAUDE_PROJECT_DIR/apex-ios/build/gate-turn/lock"; }
# The wall clock in fractions of a second, and whether at least $2 seconds have passed since $1: a wait measured in
# whole seconds can read a second off either way (issue 302).
now() { /usr/bin/perl -MTime::HiRes=time -e 'printf "%.3f\n", time'; }
waited_at_least() { awk -v since="$1" -v now="$(now)" -v want="$2" 'BEGIN { exit !(now - since >= want) }'; }
# Whether the stop hook went straight to its build: its wait loop says why it waits before its first sleep, so no
# "waiting for" line means no wait at all, whatever the runner's clock did (issue 404).
never_waited() { [[ "$output" != *"stop gate: waiting for"* ]] || false; }
take_turn() {
  mkdir -p "$(dirname "$(turn_lock)")"
  echo "rev1 #320 20:51:00" >"$(turn_lock)"
}

@test "no gate-turn lock: the stop hook builds at once" {
  set_swift 'let a = 2'
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_TURN_CAP=30
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  fast_ran
  never_waited
}

@test "a fresh gate-turn lock: the stop hook waits, says whose turn, and builds once it is gone" {
  set_swift 'let a = 2'
  take_turn
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_TURN_CAP=30
  # Taken before the lock's removal is set going, so the lock goes at least 2 s from here.
  start=$(now)
  (sleep 2; rm -f "$(turn_lock)") &
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  fast_ran
  waited_at_least "$start" 2
  [[ "$output" == *"stop gate: waiting for"* ]] || false
  [[ "$output" == *"rev1 #320 20:51:00"* ]] || false
}

@test "a gate-turn lock older than twelve minutes is stale: the stop hook builds at once" {
  set_swift 'let a = 2'
  take_turn
  touch -t "$(date -v-13M +%Y%m%d%H%M.%S)" "$(turn_lock)"
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_TURN_CAP=30
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  fast_ran
  never_waited
}

@test "a gate-turn lock that never goes: the stop hook builds after the cap, never skips" {
  set_swift 'let a = 2'
  # Taken before the lock is written: the hook waits until the lock is the cap old, so at least the cap from here.
  start=$(now)
  take_turn
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_TURN_CAP=2
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  fast_ran
  waited_at_least "$start" 2
  [ -e "$(turn_lock)" ]
}

@test "nothing to build: the stop hook never waits for a gate turn" {
  "$HOOKS/swift-fingerprint.sh" record "$("$HOOKS/swift-fingerprint.sh")"
  take_turn
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_TURN_CAP=30
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  fast_did_not_run
  never_waited
}

@test "in a linked worktree the stop hook waits on the main checkout's lock" {
  take_turn
  lock="$(turn_lock)"
  git -C "$CLAUDE_PROJECT_DIR" worktree add -q "$BATS_TEST_TMPDIR/wt" -b wt
  export CLAUDE_PROJECT_DIR="$BATS_TEST_TMPDIR/wt"
  cd "$CLAUDE_PROJECT_DIR"
  set_swift 'let a = 3'
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_TURN_CAP=2
  # The lock is written again after start, as in the test above: worktree add, before it, can take most of the cap.
  start=$(now)
  touch "$lock"
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  fast_ran
  waited_at_least "$start" 2
  [[ "$output" == *"rev1 #320"* ]] || false
}

@test "the checkout that holds the gate turn never waits on its own lock" {
  set_swift 'let a = 2'
  mkdir -p "$(dirname "$(turn_lock)")"
  printf 'seg5v #319 21:00:00\n%s\n' "$(cd "$CLAUDE_PROJECT_DIR" && pwd -P)" >"$(turn_lock)"
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_TURN_CAP=30
  start=$SECONDS
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  fast_ran
  [ $((SECONDS - start)) -lt 3 ]
}

@test "another checkout's lock with its path still makes the stop hook wait" {
  set_swift 'let a = 2'
  mkdir -p "$(dirname "$(turn_lock)")"
  # Taken before the lock is written, as in "a gate-turn lock that never goes".
  start=$(now)
  printf 'rev1 #320 21:00:00\n/somewhere/else\n' >"$(turn_lock)"
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_TURN_CAP=2
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  fast_ran
  waited_at_least "$start" 2
}

# The hook's JSON answer, after what it said on stderr while it waited (bats' run keeps both in $output).
hook_json() { sed -n '/^{/,$p' <<<"$output"; }

# The hook's own deadline (the lead's option b, 2026-12-03): Claude Code kills a hook at 1200 s and counts it as no
# block, so a wait plus a build that cannot fit ends in a block that says so, never in a kill. Shortened here.
@test "a gate turn that outlasts the hook's deadline blocks before any build, naming whose turn and the lock's age" {
  set_swift 'let a = 2'
  take_turn
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_TURN_CAP=30 APEX_STOP_BUDGET=3 APEX_FAST_RESERVE=1
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  fast_did_not_run
  [ "$(hook_json | jq -r .decision)" = block ]
  reason="$(hook_json | jq -r .reason)"
  [[ "$reason" == *"rev1 #320 20:51:00"* ]] || false
  [[ "$reason" == *"s old"* ]] || false
  [[ "$reason" == *"stop again in a few minutes"* ]] || false
}

@test "a gate-turn block is not a failed attempt: it never hands back and leaves the counter alone" {
  set_swift 'let a = 2'
  take_turn
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_TURN_CAP=30 APEX_STOP_BUDGET=1 APEX_FAST_RESERVE=1
  for _ in 1 2 3 4; do
    run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
    [ "$(hook_json | jq -r .decision)" = block ]
    [[ "$(hook_json | jq -r .reason)" == *"gate turn"* ]] || false
  done
  [ ! -e "$TMPDIR/apex-stop-s1" ]
  fast_did_not_run
}

@test "a simulator test run holding the Mac is waited for inside the deadline, then the hook builds" {
  set_swift 'let a = 2'
  mkdir -p "$(dirname "$APEX_TURN_LOCK")"
  /usr/bin/lockf -k "$APEX_TURN_LOCK" sleep 3 &
  sleep 0.3
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_TURN_CAP=30
  start=$SECONDS
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  [ "$status" -eq 0 ]
  fast_ran
  [ $((SECONDS - start)) -ge 2 ]
}

@test "a simulator test run that outlasts the deadline blocks before the build instead of being killed mid-wait" {
  set_swift 'let a = 2'
  mkdir -p "$(dirname "$APEX_TURN_LOCK")"
  /usr/bin/lockf -k "$APEX_TURN_LOCK" sleep 6 &
  sleep 0.3
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_TURN_CAP=30 APEX_STOP_BUDGET=2 APEX_FAST_RESERVE=1
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  fast_did_not_run
  [ "$(hook_json | jq -r .decision)" = block ]
  [[ "$(hook_json | jq -r .reason)" == *"simulator test run"* ]] || false
  [ ! -e "$TMPDIR/apex-stop-s1" ]
}

@test "with too little of the deadline left for a build the hook blocks before starting one" {
  set_swift 'let a = 2'
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_STOP_BUDGET=2 APEX_FAST_RESERVE=5
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  fast_did_not_run
  [ "$(hook_json | jq -r .decision)" = block ]
  [ ! -e "$TMPDIR/apex-stop-s1" ]
}

@test "this checkout's other stop gate holding its lock past the deadline: a block, not a kill" {
  set_swift 'let a = 2'
  other="$TMPDIR/apex-fast.lock.$(cd "$CLAUDE_PROJECT_DIR/apex-ios" && pwd -P | cksum | cut -d' ' -f1).d"
  mkdir -p "$other"
  echo $$ >"$other/pid" # alive: the test's own shell
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_STOP_BUDGET=3 APEX_FAST_RESERVE=1
  start=$SECONDS
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  fast_did_not_run
  [ $((SECONDS - start)) -lt 6 ]
  [ "$(hook_json | jq -r .decision)" = block ]
  [[ "$(hook_json | jq -r .reason)" == *"other stop gate"* ]] || false
  [ -d "$other" ] # the other gate's lock is left as it was
  [ ! -e "$TMPDIR/apex-stop-s1" ]
}

# Issue 302: `make fast` itself now waits for a gate turn (scripts/gate-turn.sh) with no limit, so a turn its holder
# keeps fresh past the hook's own cap ends in a block, never in a `make fast` that Claude Code would stop mid-wait.
@test "a gate turn kept fresh past the hook's own cap: a block naming whose turn, no build" {
  set_swift 'let a = 2'
  take_turn
  (while [ -e "$(turn_lock)" ]; do touch -c "$(turn_lock)"; sleep 0.2; done) &
  refresher=$!
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_TURN_CAP=2
  start=$(now)
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  rm -f "$(turn_lock)"
  wait "$refresher" || true
  fast_did_not_run
  waited_at_least "$start" 2
  [ "$(hook_json | jq -r .decision)" = block ]
  [[ "$(hook_json | jq -r .reason)" == *"rev1 #320 20:51:00"* ]] || false
  [ ! -e "$TMPDIR/apex-stop-s1" ]
}

# The review of #349: a turn written while the hook waits for the Mac (or for this checkout's other stop gate) would
# leave `make fast` waiting for it past the deadline. The last look at the gate turn comes right before the build.
@test "a gate turn written while the hook waits for the Mac: a block before the build, never a make fast that waits" {
  set_swift 'let a = 2'
  mkdir -p "$(dirname "$APEX_TURN_LOCK")" "$(dirname "$(turn_lock)")"
  /usr/bin/lockf -k "$APEX_TURN_LOCK" sleep 3 &
  sleep 0.3
  # The turn is taken a second into the hook's wait for the Mac, and kept fresh by its holder.
  (sleep 1; echo "rev1 #320 20:51:00" >"$(turn_lock)"
    while [ -e "$(turn_lock)" ]; do touch -c "$(turn_lock)"; sleep 0.2; done) &
  refresher=$!
  export APEX_FAST_CMD="echo ran >>'$RAN'" APEX_TURN_POLL=0.1 APEX_TURN_CAP=2
  run "$HOOKS/stop-gate.sh" <<<"$(stop_json)"
  rm -f "$(turn_lock)"
  wait "$refresher" || true
  fast_did_not_run
  [ "$(hook_json | jq -r .decision)" = block ]
  [[ "$(hook_json | jq -r .reason)" == *"rev1 #320 20:51:00"* ]] || false
  [ ! -e "$TMPDIR/apex-stop-s1" ]
}
