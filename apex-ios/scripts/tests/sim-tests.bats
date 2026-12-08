#!/usr/bin/env bats
bats_require_minimum_version 1.5.0

# scripts/sim-tests.sh: what each mode runs, build once, the retest check, its turn on the Mac, the run log and the
# time report. xcodebuild, xcresulttool, the affected script, the simulator boot and the Mac's reading are stubs, and
# the lock is a file of the test's own (scripts/tests/mac-turn.bats has the lock and the wait themselves). Every `[[ ]]` below ends in `|| false`: on macOS's bash 3.2 a failing `[[ ]]` that is
# not a test's last command does not fail the test.
SCRIPTS="$BATS_TEST_DIRNAME/.."

setup() {
  export TMPDIR="$BATS_TEST_TMPDIR"
  FIX="$BATS_TEST_TMPDIR/repo/apex-ios"
  mkdir -p "$FIX/scripts" "$FIX/SnapshotTests/__Snapshots__/HomePictureTests" "$FIX/docs" "$FIX/bin"
  cp "$SCRIPTS/sim-tests.sh" "$SCRIPTS/mac-turn.sh" "$SCRIPTS/gate-turn.sh" "$SCRIPTS/build-fingerprint.sh" "$SCRIPTS/test-times.py" "$FIX/scripts/"
  printf 'let a = 1\n' >"$FIX/A.swift"
  printf 'png\n' >"$FIX/SnapshotTests/__Snapshots__/HomePictureTests/home.noProgram.png"
  printf 'notes\n' >"$FIX/docs/notes.md"
  printf '.build/\n' >"$FIX/.gitignore"
  git -C "$FIX/.." init -q -b main
  cd "$FIX"

  # Stub xcodebuild: logs each call. build-for-testing makes the app and exits STUB_BUILD_STATUS;
  # test-without-building makes the result bundle it was told to, logs the record mode it was given and exits
  # STUB_TEST_STATUS, or 65 on its STUB_FAIL_ON_RUN-th call.
  export CALLS="$BATS_TEST_TMPDIR/calls"
  cat >"$FIX/bin/xcodebuild" <<'STUB'
#!/usr/bin/env bash
echo "$*" >>"$CALLS"
case " $* " in
*" build-for-testing "*)
  [ "${STUB_BUILD_STATUS:-0}" -eq 0 ] && mkdir -p "$DERIVED/Build/Products/Debug-iphonesimulator/Apex.app"
  exit "${STUB_BUILD_STATUS:-0}" ;;
*" test-without-building "*)
  mkdir -p "$(sed 's/.* -resultBundlePath \([^ ]*\).*/\1/' <<<"$*")"
  echo "record=${TEST_RUNNER_SNAPSHOT_TESTING_RECORD:-unset}" >>"$CALLS"
  [ "$(grep -c test-without-building "$CALLS")" -ne "${STUB_FAIL_ON_RUN:-0}" ] || exit 65
  exit "${STUB_TEST_STATUS:-0}" ;;
esac
STUB
  cat >"$FIX/bin/affected" <<'STUB'
#!/usr/bin/env bash
printf '%s' "${STUB_AFFECTED:-}"
STUB
  # Stub xcresulttool: prints the test results of STUB_RESULTS, one of the time report's fixtures; from a steady's
  # second run on, those of STUB_LATER_RESULTS when it is set. Asked for a test's activities (its id the last
  # argument), it prints that test's line of the fixture's activities, and nothing when it has none.
  cat >"$FIX/bin/xcresulttool" <<'STUB'
#!/usr/bin/env bash
results="${STUB_RESULTS:-seven}"
[ "$(grep -c test-without-building "$CALLS")" -le 1 ] || results="${STUB_LATER_RESULTS:-$results}"
case " $* " in
*" activities "*) grep -F "\"testIdentifier\":\"${@: -1}\"" "$TIMES/$results.activities.json" 2>/dev/null ;;
*) cat "$TIMES/$results.json" ;;
esac
exit 0
STUB
  # Stub boot: logs the call beside xcodebuild's and exits STUB_BOOT_STATUS.
  cat >"$FIX/bin/boot" <<'STUB'
#!/usr/bin/env bash
echo boot >>"$CALLS"
exit "${STUB_BOOT_STATUS:-0}"
STUB
  # Stub shutdown of this checkout's simulator: logs the call and exits STUB_SHUTDOWN_STATUS (one already shut down
  # exits non-zero, as `xcrun simctl shutdown` does).
  cat >"$FIX/bin/shutdown" <<'STUB'
#!/usr/bin/env bash
echo shutdown >>"$CALLS"
echo "simctl: Unable to shutdown device in current state: Shutdown" >&2
exit "${STUB_SHUTDOWN_STATUS:-0}"
STUB
  # Stub reading of the Mac: logs the call, and gives the lines of $READINGS one call after another, its last line
  # for good. "<CPU idle, percent> <load average> <other xcodebuild running>"; a calm Mac unless a test says otherwise.
  export READINGS="$BATS_TEST_TMPDIR/readings"
  cat >"$FIX/bin/reading" <<'STUB'
#!/usr/bin/env bash
echo reading >>"$CALLS"
sed -n 1p "$READINGS"
[ "$(wc -l <"$READINGS")" -le 1 ] || sed -i '' 1d "$READINGS"
STUB
  readings "85 2.10 0"
  chmod +x "$FIX/bin/xcodebuild" "$FIX/bin/affected" "$FIX/bin/xcresulttool" "$FIX/bin/boot" "$FIX/bin/reading" "$FIX/bin/shutdown"
  export TIMES="$SCRIPTS/tests/fixtures/times"
  export APEX_XCODEBUILD="$FIX/bin/xcodebuild" APEX_AFFECTED_CMD="$FIX/bin/affected" APEX_BEAUTIFY=cat
  export APEX_XCRESULTTOOL="$FIX/bin/xcresulttool" APEX_BOOT_CMD="$FIX/bin/boot" APEX_SHUTDOWN_CMD="$FIX/bin/shutdown"
  export APEX_MAC_READING="$FIX/bin/reading" APEX_TURN_LOCK="$BATS_TEST_TMPDIR/locks/sim-tests.lock" APEX_TURN_EVERY=1
  unset APEX_TURN_SINCE APEX_CALM_CAP APEX_TURN_HELD
  export APEX_TURN_POLL=0.1
  export DERIVED="$FIX/.build/DerivedData" PROJECT=P.xcodeproj SIM_DEST="platform=iOS Simulator,name=X"
  unset ONLY BASE RUNS
}

sim() { run --separate-stderr scripts/sim-tests.sh "$@"; }
called() { grep -q -- "$1" "$CALLS" 2>/dev/null; }
readings() { printf '%s\n' "$@" >"$READINGS"; }
# Another checkout's run takes the Mac's lock and keeps it until the test makes the file $RELEASE; it logs its end
# beside the calls. Returns once it has the lock: nothing here waits a fixed time for another process. It is given
# none of bats's own files (3 is the one bats waits on), or the test file would not end before it does.
# $RELEASE, and what a test's own background run prints ($OUT, $WAITING), are outside the checkout: a new file in it
# is a change to the sources, and retest would refuse for that.
another_run() {
  RELEASE="$BATS_TEST_TMPDIR/release" OUT="$BATS_TEST_TMPDIR/out" WAITING="$BATS_TEST_TMPDIR/waiting"
  scripts/mac-turn.sh hold "gate in another" sh -c \
    "n=0; until [ -e '$RELEASE' ] || [ \$n -ge 200 ]; do n=\$((n + 1)); sleep 0.1; done; echo 'the other run ended' >>'$CALLS'" \
    >/dev/null 2>&1 3>&- &
  until_in "^gate in another, pid " "$APEX_TURN_LOCK"
}
# Waits until a file holds a text, for 20 s at most: a broken lock fails a test, it does not hang it.
until_in() {
  local tries=0
  until grep -q "$1" "$2" 2>/dev/null; do
    tries=$((tries + 1))
    [ "$tries" -lt 200 ] || return 1
    sleep 0.1
  done
}

@test "gate builds once, boots the simulator, then tests without building, everything" {
  sim gate
  [ "$status" -eq 0 ]
  [ "$(grep -c build-for-testing "$CALLS")" -eq 1 ]
  sed -n 1p "$CALLS" | grep -q build-for-testing
  [ "$(sed -n 2p "$CALLS")" = boot ]
  [ "$(sed -n 3p "$CALLS")" = reading ]
  sed -n 4p "$CALLS" | grep -q test-without-building
  sed -n 4p "$CALLS" | grep -q -- "-resultBundlePath .build/results/gate.xcresult"
  [ "$(sed -n 6p "$CALLS")" = shutdown ]
  [ "$(wc -l <"$CALLS" | tr -d " ")" -eq 6 ] # the record mode the tests were given, and the shutdown
  [[ "$output" == *"test-runs: gate · everything · turn "*" s · build "*" s · boot "*" s · calm "*" s · tests "*" s · exit 0" ]] || false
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
  [ "$(sed -n 2p "$CALLS")" = reading ]
  sed -n 3p "$CALLS" | grep -q test-without-building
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
  [ "$(awk -F'\t' '{ print NF }' .build/test-runs.log | sort -u)" = 9 ]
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
  [[ "$output" == *"error: JourneyTests/testFlow() took 12.1 s of steps (20.5 s with 8.4 s launching); a journey's steps may take 12 s"* ]] || false
  [ "$(cut -f6 .build/test-runs.log)" = 1 ]
}

@test "the report judges each journey on its steps, from its activities in the result bundle, kept beside it" {
  STUB_RESULTS=launches sim gate
  [ "$status" -eq 0 ]
  [[ "$output" == *"  25.0 s  JourneyTests/testRelaunch() (15.0 s launching · 10.0 s of steps, limit 12 s)"* ]] || false
  [ "$(wc -l <.build/results/gate.xcresult.activities.json)" -ge 2 ]
  grep -q '"testIdentifier":"JourneyTests/testLastIsOpen()"' .build/results/gate.xcresult.activities.json
}

@test "a journey with no launch among its activities is judged on its whole time" {
  STUB_RESULTS=no-launch sim gate
  [ "$status" -eq 1 ]
  [[ "$output" == *"took 12.5 s of steps (12.5 s with 0.0 s launching)"* ]] || false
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
  [ "$(grep -c reading "$CALLS")" -eq 10 ] # the Mac is read before every run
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

@test "steady keeps every run's result bundle, and the next steady clears them" {
  ONLY="ApexUITests/A" RUNS=3 sim steady
  [ "$status" -eq 0 ]
  for run in 1 2 3; do
    [ -d ".build/results/steady-$run.xcresult" ]
    called "-resultBundlePath .build/results/steady-$run.xcresult"
  done
  sim gate # any other run leaves them
  [ -d .build/results/steady-3.xcresult ]
  ONLY="ApexUITests/A" RUNS=1 sim steady
  [ "$(echo .build/results/steady-*.xcresult)" = ".build/results/steady-1.xcresult" ]
  [ "$(echo .build/results/steady-*.json)" = ".build/results/steady-1.xcresult.activities.json .build/results/steady-1.xcresult.json" ]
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

@test "a run waits for another checkout's run to end before it builds, and says whom it waits for" {
  another_run
  scripts/sim-tests.sh gate >"$OUT" 2>"$WAITING" 3>&- &
  until_in "waiting" "$WAITING"
  [ ! -e "$CALLS" ] # nothing is built while it waits
  : >"$RELEASE"
  wait
  [ "$(sed -n 1p "$CALLS")" = "the other run ended" ]
  sed -n 2p "$CALLS" | grep -q build-for-testing
  [[ "$(sed -n 1p "$WAITING")" == "mac-turn: waiting for another simulator test run to end (gate in another, pid "*") · "* ]] || false
  # the first waiting line comes a second after the wait began, so the turn took one at least
  [[ "$(tail -1 "$OUT")" == "test-runs: gate · everything · turn "[1-9]*" s · build "*" · exit 0" ]] || false
  [ "$(cut -f7 .build/test-runs.log)" -ge 1 ]
}

# The gate turn (Ben, 2026-12-04, issue 302): the lock in the main checkout, here the fixture's own repo.
gate_turn_of() {
  mkdir -p "$FIX/build/gate-turn"
  printf 'rev1 #320 20:51:00\n%s\n' "$1" >"$FIX/build/gate-turn/lock"
}

@test "while another checkout holds the gate turn a run waits, before the Mac's lock and the build, then runs" {
  OUT="$BATS_TEST_TMPDIR/out" WAITING="$BATS_TEST_TMPDIR/waiting"
  for mode in gate affected; do
    rm -f "$CALLS" "$APEX_TURN_LOCK"
    gate_turn_of /somewhere/else
    STUB_AFFECTED="ApexUITests/A" scripts/sim-tests.sh "$mode" >"$OUT" 2>"$WAITING" 3>&- &
    until_in "gate-turn: $mode in repo waits for the gate turn of rev1 #320" "$WAITING"
    [ ! -e "$CALLS" ]                                   # nothing built while it waits
    [ ! -s "$APEX_TURN_LOCK" ]                          # nor the Mac taken
    rm "$FIX/build/gate-turn/lock"
    wait
    called test-without-building
    [[ "$(tail -1 "$OUT")" == "test-runs: $mode · "*" · exit 0" ]] || false
  done
}

@test "the holder's own gate runs at once on its lock" {
  gate_turn_of "$(cd "$FIX/.." && pwd -P)"
  sim gate
  [ "$status" -eq 0 ]
  [[ "$stderr" != *"gate-turn:"* ]] || false
  called test-without-building
}

@test "a run started from another folder still takes its turn and runs" {
  cd ..
  run --separate-stderr apex-ios/scripts/sim-tests.sh gate
  [ "$status" -eq 0 ]
  called test-without-building
}

@test "the lock names the run that holds it: what it runs and the checkout" {
  ONLY="ApexUITests/A" RUNS=1 sim steady
  [[ "$(cat "$APEX_TURN_LOCK")" == "steady in repo, pid "*" since "* ]] || false
}

@test "a run with nothing to do, or that is refused, does not wait for its turn" {
  another_run
  STUB_AFFECTED="" sim affected
  [ "$status" -eq 0 ]
  [[ "$output" == *"nothing to run"* ]] || false
  ONLY="ApexUITests/A" sim retest
  [ "$status" -eq 2 ]
  sim steady
  [ "$status" -eq 64 ]
  [ ! -e "$CALLS" ] # nothing was built, and the other run has not ended
  : >"$RELEASE"
}

@test "retest refuses when the sources change while it waits for its turn" {
  sim gate
  rm "$CALLS"
  another_run
  ONLY="ApexUITests/A" scripts/sim-tests.sh retest >"$OUT" 2>"$WAITING" 3>&- &
  retest=$!
  until_in "waiting" "$WAITING" # it passed the check before its turn
  printf 'let a = 2\n' >A.swift
  : >"$RELEASE"
  refused=0
  wait "$retest" || refused=$?
  [ "$refused" -eq 2 ]
  grep -q "changed since the last build" "$WAITING"
  run ! called test-without-building
}

@test "the Mac's reading before the run is in the report and in the run log" {
  sim gate
  [ "$status" -eq 0 ]
  [[ "$output" == *"test time: 28.0 s · 7 passed"*"mac before the run: CPU 85% idle, load 2.10 · calm"*"test-runs: gate"* ]] || false
  [ "$(cut -f9 .build/test-runs.log)" = "CPU 85% idle, load 2.10 · calm" ]
  [[ "$(cut -f7,8 .build/test-runs.log)" =~ ^[0-9]+$'\t'[0-9]+$ ]] || false
}

@test "a busy Mac is waited for after the build and the boot, each check saying what for, then the tests run" {
  readings "5 40.00 0" "30 38.00 1" "85 30.00 0"
  sim gate
  [ "$status" -eq 0 ]
  [ "$(sed -n '2,5p' "$CALLS" | tr '\n' ' ')" = "boot reading reading reading " ]
  sed -n 6p "$CALLS" | grep -q test-without-building
  [ "$(grep -c "mac-turn: waiting for a calm Mac" <<<"$stderr")" -eq 2 ]
  [[ "$output" == *"mac before the run: CPU 85% idle, load 30.00 · calm after a wait of "* ]] || false
}

@test "past the cap the run goes ahead, and its report and the run log say the Mac was busy" {
  readings "5 40.00 1"
  APEX_CALM_CAP=0 sim gate
  [ "$status" -eq 0 ]
  called test-without-building
  [[ "$output" == *"mac before the run: CPU 5% idle, load 40.00, 1 other xcodebuild running · BUSY: not calm after a wait of "[01]" s"* ]] || false
  [[ "$(cut -f9 .build/test-runs.log)" == "CPU 5% idle, load 40.00, 1 other xcodebuild running · BUSY: "* ]] || false
  [[ "$output" != *"repeated"* ]] || false # green: nothing to repeat
}

@test "a busy Mac makes no test over its limit green, and the report says the run may be repeated once" {
  readings "5 40.00 0"
  APEX_CALM_CAP=0 STUB_RESULTS=over-limits sim gate
  [ "$status" -eq 1 ]
  [[ "$output" == *"a journey's steps may take 12 s"* ]] || false
  [[ "$output" == *"BUSY and only over time limits: this run may be repeated once (Ben, 2026-11-30)."*"· BUSY: not calm"* ]] || false
  [ "$(cut -f6 .build/test-runs.log)" = 1 ]
}

@test "a test over its limit on a calm Mac, or after a wait that found calm, may not be repeated" {
  STUB_RESULTS=over-limits sim gate
  [ "$status" -eq 1 ]
  [[ "$output" != *"repeated"* ]] || false
  readings "5 40.00 0" "85 2.00 0"
  STUB_RESULTS=over-limits sim gate
  [ "$status" -eq 1 ]
  [[ "$output" == *"· calm after a wait of "* ]] || false
  [[ "$output" != *"repeated"* ]] || false
}

@test "a run on a busy Mac that xcodebuild itself failed may not be repeated, whatever the times" {
  readings "5 40.00 0"
  APEX_CALM_CAP=0 STUB_TEST_STATUS=65 STUB_RESULTS=over-limits sim gate
  [ "$status" -eq 65 ]
  [[ "$output" == *"· BUSY: not calm"* ]] || false
  [[ "$output" != *"repeated"* ]] || false
}

@test "in a steady each run goes by its own reading: a calm run over its limit after a busy green one may not be repeated" {
  readings "5 40.00 0" "85 2.00 0"
  ONLY="ApexUITests/A" RUNS=2 APEX_CALM_CAP=0 STUB_LATER_RESULTS=over-limits sim steady
  [ "$status" -eq 1 ]
  [[ "$output" == *"· BUSY: not calm"*"steady: run 1 of 2 · 28.0 s · passed"*"· calm"*"steady: run 2 of 2 · 28.7 s · failed"* ]] || false
  [[ "$output" != *"repeated"* ]] || false
}

@test "a run that never reached its tests logs that the Mac was not read" {
  STUB_BUILD_STATUS=65 sim gate
  run ! called reading
  [ "$(cut -f8,9 .build/test-runs.log)" = "$(printf '0\t-')" ] # no wait for calm, no reading
}

# Ben, 2026-12-03: a booted simulator holds 9 to 10 GB, so every run shuts this checkout's simulator down as it ends,
# pass or fail, once, and changes neither its exit status nor its last line.
shutdowns() { if [ -f "$CALLS" ]; then grep -c '^shutdown$' "$CALLS"; else echo 0; fi; }

@test "a passing run shuts the checkout's simulator down once, after the tests, its last line unchanged" {
  sim gate
  [ "$status" -eq 0 ]
  [ "$(shutdowns)" -eq 1 ]
  [ "$(tail -1 "$CALLS")" = shutdown ]
  [[ "${lines[${#lines[@]}-1]}" == "test-runs: gate · everything"* ]] || false
}

@test "a failing run shuts the simulator down too and keeps its exit status" {
  export STUB_TEST_STATUS=65
  sim gate
  [ "$status" -eq 65 ]
  [ "$(shutdowns)" -eq 1 ]
  [[ "${lines[${#lines[@]}-1]}" == *"exit 65" ]] || false
}

@test "a failed build or boot still shuts the simulator down" {
  export STUB_BUILD_STATUS=65
  sim gate
  [ "$status" -eq 65 ]
  [ "$(shutdowns)" -eq 1 ]
  rm -f "$CALLS"
  export STUB_BUILD_STATUS=0 STUB_BOOT_STATUS=1
  sim gate
  [ "$status" -ne 0 ]
  [ "$(shutdowns)" -eq 1 ]
}

@test "a shutdown that fails (already shut down) is no error and prints nothing" {
  export STUB_SHUTDOWN_STATUS=149
  sim gate
  [ "$status" -eq 0 ]
  [ "$(shutdowns)" -eq 1 ]
  [[ "$stderr" != *"Unable to shutdown"* ]] || false
}

@test "steady shuts down once at its end, not after each run" {
  export ONLY=ApexUITests/HomeJourneyTests RUNS=3
  sim steady
  [ "$status" -eq 0 ]
  [ "$(grep -c test-without-building "$CALLS")" -eq 3 ]
  [ "$(shutdowns)" -eq 1 ]
}

@test "affected and retest shut down too; a run with nothing to do or refused touches no simulator" {
  export STUB_AFFECTED="ApexUITests/HomeJourneyTests"
  sim affected
  [ "$(shutdowns)" -eq 1 ]
  sim retest
  [ "$(shutdowns)" -eq 2 ]
  rm -f "$CALLS"
  export STUB_AFFECTED=""
  sim affected
  [ "$status" -eq 0 ]
  [ "$(shutdowns)" -eq 0 ]
}
