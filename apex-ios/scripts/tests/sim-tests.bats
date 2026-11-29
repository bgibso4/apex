#!/usr/bin/env bats
bats_require_minimum_version 1.5.0

# scripts/sim-tests.sh: what each mode runs, build once, the retest check, the run log and the time report.
# xcodebuild, xcresulttool, the affected script and the simulator boot are stubs. Every `[[ ]]` below ends in `|| false`: on macOS's bash 3.2 a failing `[[ ]]` that is
# not a test's last command does not fail the test.
SCRIPTS="$BATS_TEST_DIRNAME/.."

setup() {
  export TMPDIR="$BATS_TEST_TMPDIR"
  FIX="$BATS_TEST_TMPDIR/repo/apex-ios"
  mkdir -p "$FIX/scripts" "$FIX/SnapshotTests/__Snapshots__/HomePictureTests" "$FIX/docs" "$FIX/bin"
  cp "$SCRIPTS/sim-tests.sh" "$SCRIPTS/build-fingerprint.sh" "$SCRIPTS/test-times.py" "$FIX/scripts/"
  printf 'let a = 1\n' >"$FIX/A.swift"
  printf 'png\n' >"$FIX/SnapshotTests/__Snapshots__/HomePictureTests/home.noProgram.png"
  printf 'notes\n' >"$FIX/docs/notes.md"
  printf '.build/\n' >"$FIX/.gitignore"
  git -C "$FIX/.." init -q -b main
  cd "$FIX"

  # Stub xcodebuild: logs each call. build-for-testing makes the app and exits STUB_BUILD_STATUS;
  # test-without-building logs the record mode it was given and exits STUB_TEST_STATUS, or 65 on its
  # STUB_FAIL_ON_RUN-th call.
  export CALLS="$BATS_TEST_TMPDIR/calls"
  cat >"$FIX/bin/xcodebuild" <<'STUB'
#!/usr/bin/env bash
echo "$*" >>"$CALLS"
case " $* " in
*" build-for-testing "*)
  [ "${STUB_BUILD_STATUS:-0}" -eq 0 ] && mkdir -p "$DERIVED/Build/Products/Debug-iphonesimulator/Apex.app"
  exit "${STUB_BUILD_STATUS:-0}" ;;
*" test-without-building "*)
  echo "record=${TEST_RUNNER_SNAPSHOT_TESTING_RECORD:-unset}" >>"$CALLS"
  [ "$(grep -c test-without-building "$CALLS")" -ne "${STUB_FAIL_ON_RUN:-0}" ] || exit 65
  exit "${STUB_TEST_STATUS:-0}" ;;
esac
STUB
  cat >"$FIX/bin/affected" <<'STUB'
#!/usr/bin/env bash
printf '%s' "${STUB_AFFECTED:-}"
STUB
  # Stub xcresulttool: prints the test results of STUB_RESULTS, one of the time report's fixtures.
  cat >"$FIX/bin/xcresulttool" <<'STUB'
#!/usr/bin/env bash
cat "$TIMES/${STUB_RESULTS:-seven}.json"
STUB
  # Stub boot: logs the call beside xcodebuild's and exits STUB_BOOT_STATUS.
  cat >"$FIX/bin/boot" <<'STUB'
#!/usr/bin/env bash
echo boot >>"$CALLS"
exit "${STUB_BOOT_STATUS:-0}"
STUB
  chmod +x "$FIX/bin/xcodebuild" "$FIX/bin/affected" "$FIX/bin/xcresulttool" "$FIX/bin/boot"
  export TIMES="$SCRIPTS/tests/fixtures/times"
  export APEX_XCODEBUILD="$FIX/bin/xcodebuild" APEX_AFFECTED_CMD="$FIX/bin/affected" APEX_BEAUTIFY=cat
  export APEX_XCRESULTTOOL="$FIX/bin/xcresulttool" APEX_BOOT_CMD="$FIX/bin/boot"
  export DERIVED="$FIX/.build/DerivedData" PROJECT=P.xcodeproj SIM_DEST="platform=iOS Simulator,name=X"
  unset ONLY BASE RUNS
}

sim() { run --separate-stderr scripts/sim-tests.sh "$@"; }
called() { grep -q -- "$1" "$CALLS" 2>/dev/null; }

@test "gate builds once, boots the simulator, then tests without building, everything" {
  sim gate
  [ "$status" -eq 0 ]
  [ "$(grep -c build-for-testing "$CALLS")" -eq 1 ]
  sed -n 1p "$CALLS" | grep -q build-for-testing
  [ "$(sed -n 2p "$CALLS")" = boot ]
  sed -n 3p "$CALLS" | grep -q test-without-building
  sed -n 3p "$CALLS" | grep -q -- "-resultBundlePath .build/results/gate.xcresult"
  [ "$(wc -l <"$CALLS" | tr -d " ")" -eq 4 ] # and the record mode the tests were given
  [[ "$output" == *"test-runs: gate · everything · build "*" s · boot "*" s · tests "*" s · exit 0" ]] || false
  called "record=unset"
  run ! called -only-testing
}

@test "affected runs only the classes the map gives" {
  STUB_AFFECTED="$(printf 'ApexUITests/A\nApexSnapshotTests/B')" sim affected
  [ "$status" -eq 0 ]
  called "-only-testing:ApexUITests/A"
  called "-only-testing:ApexSnapshotTests/B"
}

@test "ALL among the classes still runs everything" {
  STUB_AFFECTED="$(printf 'ApexUITests/A\nALL')" sim affected
  [ "$status" -eq 0 ]
  called test-without-building
  run ! called -only-testing
  [ "$(cut -f3 .build/test-runs.log)" = ALL ]
}

@test "affected with nothing to run says so and builds nothing" {
  STUB_AFFECTED="" sim affected
  [ "$status" -eq 0 ]
  [[ "$output" == *"nothing to run"* ]] || false
  [ ! -e "$CALLS" ]
}

@test "retest runs without building" {
  sim gate
  rm "$CALLS"
  ONLY="ApexUITests/A/testB" sim retest
  [ "$status" -eq 0 ]
  run ! called build-for-testing
  called test-without-building
  called "-only-testing:ApexUITests/A/testB"
}

@test "retest boots the simulator before the tests" {
  sim gate
  rm "$CALLS"
  ONLY="ApexUITests/A" sim retest
  [ "$status" -eq 0 ]
  [ "$(sed -n 1p "$CALLS")" = boot ]
  sed -n 2p "$CALLS" | grep -q test-without-building
}

@test "a simulator that does not boot fails the run and runs no test" {
  STUB_BOOT_STATUS=3 sim gate
  [ "$status" -eq 3 ]
  run ! called test-without-building
  [[ "$output" != *"test time:"* ]] || false
  [ "$(cut -f6 .build/test-runs.log)" = 3 ]
  scripts/build-fingerprint.sh current # the build stays good for retest
}

@test "a failed build boots nothing" {
  STUB_BUILD_STATUS=65 sim gate
  [ "$status" -eq 65 ]
  run ! called boot
}

@test "retest with no ONLY runs the affected classes" {
  sim gate
  rm "$CALLS"
  STUB_AFFECTED="ApexUITests/C" sim retest
  [ "$status" -eq 0 ]
  called "-only-testing:ApexUITests/C"
}

@test "retest refuses when the sources changed since the last build" {
  sim gate
  rm "$CALLS"
  printf 'let a = 2\n' >A.swift
  ONLY="ApexUITests/A" sim retest
  [ "$status" -eq 2 ]
  [[ "$stderr" == *"changed since the last build"* ]] || false
  [[ "$stderr" == *"make affected"* ]] || false
  [ ! -e "$CALLS" ]
}

@test "retest refuses when there is no build" {
  ONLY="ApexUITests/A" sim retest
  [ "$status" -eq 2 ]
  [[ "$stderr" == *"make affected"* ]] || false
  [ ! -e "$CALLS" ]
}

@test "a changed reference image or doc does not make the build stale" {
  sim gate
  rm "$CALLS"
  printf 'new png\n' >SnapshotTests/__Snapshots__/HomePictureTests/home.noProgram.png
  printf 'more notes\n' >>docs/notes.md
  ONLY="ApexSnapshotTests/HomePictureTests" sim retest
  [ "$status" -eq 0 ]
  run ! called build-for-testing
}

@test "record builds, then rewrites only the pictures that fail or are missing" {
  sim record
  [ "$status" -eq 0 ]
  sed -n 1p "$CALLS" | grep -q build-for-testing
  called "-only-testing:ApexSnapshotTests"
  called "record=failed"
  scripts/build-fingerprint.sh current
}

@test "record takes ONLY to narrow it" {
  ONLY="ApexSnapshotTests/HomePictureTests" sim record
  called "-only-testing:ApexSnapshotTests/HomePictureTests"
  run ! called "-only-testing:ApexSnapshotTests "
}

@test "a failed build records no fingerprint and runs no test" {
  sim gate
  STUB_BUILD_STATUS=65 sim gate
  [ "$status" -eq 65 ]
  run scripts/build-fingerprint.sh current
  [ "$status" -ne 0 ]
  [ "$(grep -c test-without-building "$CALLS")" -eq 1 ]
}

@test "a failed test fails the run, and the build stays good for retest" {
  STUB_TEST_STATUS=65 sim gate
  [ "$status" -eq 65 ]
  scripts/build-fingerprint.sh current
}

@test "every run appends one line to the run log" {
  sim gate
  ONLY="ApexUITests/A" sim retest
  [ "$(wc -l <.build/test-runs.log | tr -d ' ')" -eq 2 ]
  [ "$(awk -F'\t' '{ print NF }' .build/test-runs.log | sort -u)" = 6 ]
  [ "$(sed -n 1p .build/test-runs.log | cut -f2,3)" = "$(printf 'gate\tALL')" ]
  [ "$(sed -n 2p .build/test-runs.log | cut -f2,3,4,6)" = "$(printf 'retest\tApexUITests/A\t0\t0')" ]
  [[ "$output" == *"test-runs: retest"* ]] || false
}

@test "a run that ran tests ends with the time report" {
  sim gate
  [ "$status" -eq 0 ]
  [[ "$output" == *"test time: 28.0 s · 7 passed"* ]] || false
  ONLY="ApexUITests/A" sim retest
  [[ "$output" == *"test time: 28.0 s"* ]] || false
}

@test "a run whose report fails is not green, though xcodebuild passed" {
  STUB_RESULTS=empty sim gate
  [ "$status" -eq 1 ]
  [[ "$output" == *"error: no test ran"* ]] || false
  [ "$(cut -f6 .build/test-runs.log)" = 1 ]
}

@test "a failed run keeps xcodebuild's status and still prints the report" {
  STUB_TEST_STATUS=65 STUB_RESULTS=failed sim gate
  [ "$status" -eq 65 ]
  [[ "$output" == *"did not pass (Failed)"* ]] || false
}

@test "a test over its time limit fails the run, though xcodebuild passed" {
  STUB_RESULTS=over-limits sim gate
  [ "$status" -eq 1 ]
  [[ "$output" == *"error: JourneyTests/testFlow() took 20.5 s; a journey may take 20 s"* ]] || false
  [ "$(cut -f6 .build/test-runs.log)" = 1 ]
}

@test "the report counts a picture test's states from the references folder" {
  mkdir -p SnapshotTests/__Snapshots__/ScreenPictureTests
  touch SnapshotTests/__Snapshots__/ScreenPictureTests/state.{a,b,c}.png
  STUB_RESULTS=at-limits sim gate
  [ "$status" -eq 0 ]
  [[ "$output" == *"ScreenPictureTests/testStates() (limit 6 s)"* ]] || false
}

@test "steady builds once, then runs the named test ten times in a row" {
  ONLY="ApexUITests/A" sim steady
  [ "$status" -eq 0 ]
  [ "$(grep -c build-for-testing "$CALLS")" -eq 1 ]
  [ "$(grep -c boot "$CALLS")" -eq 1 ]
  [ "$(grep -c -- "test-without-building.*-only-testing:ApexUITests/A" "$CALLS")" -eq 10 ]
  [[ "$output" == *"steady: run 1 of 10 · 28.0 s · passed"* ]] || false
  [[ "$output" == *"steady: run 10 of 10 · 28.0 s · passed"* ]] || false
  [ "$(wc -l <.build/test-runs.log | tr -d ' ')" -eq 1 ]
  [ "$(cut -f2,3,6 .build/test-runs.log)" = "$(printf 'steady\tApexUITests/A\t0')" ]
}

@test "steady takes RUNS" {
  ONLY="ApexUITests/A" RUNS=3 sim steady
  [ "$status" -eq 0 ]
  [ "$(grep -c test-without-building "$CALLS")" -eq 3 ]
  [[ "$output" == *"steady: run 3 of 3 · 28.0 s · passed"* ]] || false
}

@test "steady stops at the first run that fails, with that run's exit status" {
  ONLY="ApexUITests/A" RUNS=5 STUB_FAIL_ON_RUN=2 sim steady
  [ "$status" -eq 65 ]
  [ "$(grep -c test-without-building "$CALLS")" -eq 2 ]
  [[ "$output" == *"steady: run 1 of 5 · 28.0 s · passed"* ]] || false
  [[ "$output" == *"steady: run 2 of 5 · 28.0 s · failed"* ]] || false
  [[ "$output" != *"run 3 of 5"* ]] || false
}

@test "steady stops at a run whose report fails: a test over its time limit" {
  ONLY="ApexUITests/A" RUNS=5 STUB_RESULTS=over-limits sim steady
  [ "$status" -eq 1 ]
  [ "$(grep -c test-without-building "$CALLS")" -eq 1 ]
  [[ "$output" == *"steady: run 1 of 5 · 28.7 s · failed"* ]] || false
}

@test "steady with no ONLY, or a RUNS that is not a whole number above zero, is a usage error" {
  sim steady
  [ "$status" -eq 64 ]
  [[ "$stderr" == "usage: make steady ONLY="* ]] || false
  for runs in 0 -1 two 1.5; do
    ONLY="ApexUITests/A" RUNS="$runs" sim steady
    [ "$status" -eq 64 ]
  done
  [ ! -e "$CALLS" ]
}

@test "an unknown mode is a usage error" {
  sim full
  [ "$status" -eq 64 ]
  [[ "$stderr" == *"usage"* ]] || false
  [ ! -e "$CALLS" ]
}
