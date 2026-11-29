#!/usr/bin/env bats
bats_require_minimum_version 1.5.0

# scripts/mac-gate.sh: when `make gate` posts its result on GitHub, what it posts, and every reason it posts nothing.
# The repo is a clone of a bare `origin` with one pushed commit on the branch `work`. In it the Makefile has the two
# targets the real one has (`gate` runs the script, `gate-tests` runs the tests with the Makefile's own XCB_FLAGS), and
# scripts/sim-tests.sh is a stand-in, committed like the real one: it prints the flags it was given and STUB_REPORT,
# runs STUB_DURING and exits STUB_STATUS. `gh` is a stand-in on PATH that logs its arguments and exits
# STUB_GH_STATUS, so nothing here reaches GitHub. Every `[[ ]]`
# below ends in `|| false`: on macOS's bash 3.2 a failing `[[ ]]` that is not a test's last command does not fail the
# test.
SCRIPTS="$BATS_TEST_DIRNAME/.."

setup() {
  export TMPDIR="$BATS_TEST_TMPDIR"
  git init -q --bare "$BATS_TEST_TMPDIR/origin.git"
  git clone -q "$BATS_TEST_TMPDIR/origin.git" "$BATS_TEST_TMPDIR/repo" 2>/dev/null
  mkdir -p "$BATS_TEST_TMPDIR/repo/apex-ios/scripts" "$BATS_TEST_TMPDIR/bin"
  cd "$BATS_TEST_TMPDIR/repo/apex-ios"
  git config user.email t@example.com
  git config user.name t
  git checkout -q -b work
  cp "$SCRIPTS/mac-gate.sh" scripts/
  cat >scripts/sim-tests.sh <<'STUB'
#!/usr/bin/env bash
echo "ran: $* with ${FLAGS:-no flags}"
echo "${STUB_REPORT-test time: 28.0 s · 7 passed}"
eval "${STUB_DURING:-}"
exit "${STUB_STATUS:-0}"
STUB
  chmod +x scripts/sim-tests.sh
  printf 'XCB_FLAGS := pinned\nSIM_OS ?= 27.0\ngate:\n\t@scripts/mac-gate.sh\ngate-tests:\n\t@FLAGS="$(XCB_FLAGS) on $(SIM_OS)" scripts/sim-tests.sh gate\n' >Makefile
  printf '.build/\n' >.gitignore
  printf 'let a = 1\n' >A.swift
  git add -A
  git commit -q -m first
  git push -q -u origin work 2>/dev/null
  SHA="$(git rev-parse HEAD)"

  export GH_CALLS="$BATS_TEST_TMPDIR/gh-calls"
  cat >"$BATS_TEST_TMPDIR/bin/gh" <<'STUB'
#!/usr/bin/env bash
echo "$*" >>"$GH_CALLS"
exit "${STUB_GH_STATUS:-0}"
STUB
  chmod +x "$BATS_TEST_TMPDIR/bin/gh"
  PATH="$BATS_TEST_TMPDIR/bin:$PATH"
  for seam in $(env | grep -o '^APEX_[A-Za-z_]*'); do unset "$seam"; done
}

gate() { run scripts/mac-gate.sh; }
posted() { grep -qF -- "$1" "$GH_CALLS"; }
nothing_posted() { [ ! -e "$GH_CALLS" ]; }
last_line() { echo "${lines[${#lines[@]} - 1]}"; }

@test "a pass on a clean, pushed commit posts success on that commit" {
  gate
  [ "$status" -eq 0 ]
  [[ "$output" == *"ran: gate with pinned on 27.0"* ]] || false
  [ "$(wc -l <"$GH_CALLS" | tr -d ' ')" -eq 1 ]
  posted "api --silent -X POST repos/{owner}/{repo}/statuses/$SHA "
  posted "-f state=success"
  posted "-f context=mac-gate"
  posted "-f description=28.0 s · 7 passed"
  [ "$(last_line)" = "mac-gate: posted success on ${SHA:0:7}: 28.0 s · 7 passed" ]
}

@test "a run that is not green posts a failure and exits non-zero" {
  STUB_STATUS=65 STUB_REPORT="test time: 5.0 s · 1 passed, 1 failed" gate
  [ "$status" -ne 0 ]
  posted "-f state=failure"
  posted "-f description=5.0 s · 1 passed, 1 failed"
  run ! posted "state=success"
}

@test "a test over its time limit posts a failure" {
  STUB_STATUS=1 STUB_REPORT="test time: 28.7 s · 3 passed, 3 over their limit" gate
  [ "$status" -ne 0 ]
  posted "-f state=failure"
  posted "-f description=28.7 s · 3 passed, 3 over their limit"
}

@test "a run that stopped before its report posts a failure that says no test ran" {
  STUB_STATUS=65 STUB_REPORT="" gate
  [ "$status" -ne 0 ]
  posted "-f state=failure"
  posted "-f description=no test ran: the build or the simulator's boot failed"
}

@test "a run with no report never posts success, whatever its exit status" {
  STUB_REPORT="" gate
  posted "-f state=failure"
  [ "$status" -eq 1 ]
}

@test "the description is the last report of the run" {
  STUB_REPORT="$(printf 'test time: 1.0 s · 1 passed\ntest time: 2.0 s · 2 passed')" gate
  posted "-f description=2.0 s · 2 passed"
}

@test "the run takes nothing from make's command line, nor from the environment through make -e" {
  run make gate XCB_FLAGS=-skip-testing:ApexUITests
  [ "$status" -eq 0 ]
  [[ "$output" == *"ran: gate with pinned on 27.0"* ]] || false
  XCB_FLAGS=-skip-testing:ApexUITests run make -e gate
  [[ "$output" == *"ran: gate with pinned on 27.0"* ]] || false
  [ "$(grep -c "state=success" "$GH_CALLS")" -eq 2 ]
}

@test "the run is on the pinned simulator, whatever simulator the caller names" {
  run make gate SIM_OS=27.1
  [[ "$output" == *"ran: gate with pinned on 27.0"* ]] || false
  SIM_OS=27.1 gate
  [[ "$output" == *"ran: gate with pinned on 27.0"* ]] || false
}

@test "a makefile named in the environment does not reach the run" {
  printf 'override XCB_FLAGS := -skip-testing:ApexUITests\n' >"$BATS_TEST_TMPDIR/extra.mk"
  MAKEFILES="$BATS_TEST_TMPDIR/extra.mk" gate
  [[ "$output" == *"ran: gate with pinned on 27.0"* ]] || false
}

@test "a changed tracked file posts nothing" {
  printf 'let a = 2\n' >A.swift
  gate
  [ "$status" -eq 0 ]
  nothing_posted
  [[ "$(last_line)" == "mac-gate: not posted: the working tree has changes"* ]] || false
}

@test "an untracked file posts nothing" {
  printf 'let b = 1\n' >B.swift
  gate
  nothing_posted
  [[ "$(last_line)" == "mac-gate: not posted: the working tree has changes"* ]] || false
}

@test "a tree that had changes when the run began posts nothing, though it is clean when the run ends" {
  printf 'let a = 2\n' >A.swift
  STUB_DURING="git checkout -q -- A.swift" gate
  [ -z "$(git status --porcelain)" ]
  nothing_posted
  [[ "$(last_line)" == "mac-gate: not posted: the working tree has changes"* ]] || false
}

@test "an untracked file posts nothing when git is set to leave untracked files out" {
  git config status.showUntrackedFiles no
  printf 'let b = 1\n' >B.swift
  gate
  nothing_posted
  [[ "$(last_line)" == "mac-gate: not posted: the working tree has changes"* ]] || false
}

@test "a tree git cannot read stops the gate before the tests" {
  printf 'not an index\n' >"$(git rev-parse --git-path index)"
  gate
  [ "$status" -ne 0 ]
  [[ "$output" != *"ran: gate"* ]] || false
  nothing_posted
}

@test "a tree git cannot read after the run posts nothing" {
  STUB_DURING="printf 'not an index\n' >\"\$(git rev-parse --git-path index)\"" gate
  nothing_posted
  [[ "$(last_line)" == "mac-gate: not posted: the working tree has changes"* ]] || false
}

@test "a file changed while the tests ran posts nothing" {
  STUB_DURING="printf 'let a = 3\n' >A.swift" gate
  nothing_posted
  [[ "$(last_line)" == "mac-gate: not posted: the working tree has changes"* ]] || false
}

@test "a commit made while the tests ran posts nothing" {
  STUB_DURING="git commit -q --allow-empty -m during" gate
  nothing_posted
  [[ "$(last_line)" == "mac-gate: not posted: HEAD moved during the run"* ]] || false
}

@test "an unpushed commit posts nothing" {
  git commit -q --allow-empty -m second
  gate
  [ "$status" -eq 0 ]
  nothing_posted
  [[ "$(last_line)" == "mac-gate: not posted: $(git rev-parse --short=7 HEAD) is not the head of origin/work: push"* ]] || false
}

@test "a commit the remote branch has moved on from posts nothing" {
  git commit -q --allow-empty -m second
  git push -q origin work 2>/dev/null
  git reset -q --hard "$SHA"
  gate
  nothing_posted
  [[ "$(last_line)" == *"is not the head of origin/work"* ]] || false
}

@test "a branch that was never pushed posts nothing" {
  git checkout -q -b other
  gate
  nothing_posted
  [[ "$(last_line)" == *"is not the head of origin/other"* ]] || false
}

@test "a detached HEAD posts nothing" {
  git checkout -q --detach
  gate
  nothing_posted
  [[ "$(last_line)" == "mac-gate: not posted: HEAD is not on a branch"* ]] || false
}

@test "a remote that cannot be asked posts nothing" {
  git remote set-url origin "$BATS_TEST_TMPDIR/no-such-remote.git"
  gate
  nothing_posted
  [[ "$(last_line)" == "mac-gate: not posted: origin could not be asked"* ]] || false
}

@test "a run with a test seam in the environment posts nothing" {
  APEX_XCODEBUILD=/usr/bin/true gate
  nothing_posted
  [[ "$(last_line)" == "mac-gate: not posted: APEX_XCODEBUILD is set"* ]] || false
}

@test "a failing run on a commit that cannot be posted exits non-zero" {
  printf 'let a = 2\n' >A.swift
  STUB_STATUS=65 gate
  [ "$status" -ne 0 ]
  nothing_posted
}

@test "a pass GitHub does not take exits 1 and says the result was not posted" {
  STUB_GH_STATUS=1 gate
  [ "$status" -eq 1 ]
  [[ "$(last_line)" == "mac-gate: error: GitHub did not take the result"* ]] || false
}

@test "a failing run GitHub does not take exits non-zero" {
  STUB_GH_STATUS=1 STUB_STATUS=65 gate
  [ "$status" -ne 0 ]
}
