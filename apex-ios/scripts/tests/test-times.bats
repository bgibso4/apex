#!/usr/bin/env bats

# scripts/test-times.py: the time report every simulator run ends with, and what makes it fail. The fixtures are
# hand-written in the shape `xcrun xcresulttool get test-results tests --compact` gives; fixtures/times/snapshots is
# a references folder in which ScreenPictureTests has three pictures. Every `[[ ]]` below ends in `|| false`: on
# macOS's bash 3.2 a failing `[[ ]]` that is not a test's last command does not fail the test.
SCRIPTS="$BATS_TEST_DIRNAME/.."
TIMES="$SCRIPTS/tests/fixtures/times"

setup() {
  cd "$BATS_TEST_TMPDIR"
}

# report FIXTURE: the report for a fixture.
report() { run python3 -I "$SCRIPTS/test-times.py" "$TIMES/$1.json" "$TIMES/snapshots"; }

@test "the report gives the total, the count and the slowest five with their limits" {
  report seven
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "test time: 28.0 s · 7 passed" ]
  [ "${lines[1]}" = "slowest:" ]
  [ "${lines[2]}" = "  12.5 s  JourneyTests/testFlow() (limit 20 s)" ]
  [ "${lines[3]}" = "   7.5 s  JourneyTests/testOther() (limit 20 s)" ]
  [ "${lines[4]}" = "   2.0 s  ScreenPictureTests/testStates() (limit 6 s)" ]
  [ "${lines[5]}" = "   1.9 s  MatchTests/test1() (limit 2 s)" ]
  [ "${lines[6]}" = "   1.8 s  MatchTests/test2() (limit 2 s)" ]
  [ "${#lines[@]}" -eq 7 ]
}

@test "a journey just under 20 s and pictures just under 2 s a state pass" {
  report at-limits
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "test time: 27.7 s · 3 passed" ]
  [[ "$output" != *"error:"* ]] || false
}

@test "a journey over 20 s fails" {
  report over-limits
  [ "$status" -eq 1 ]
  [[ "$output" == *"error: JourneyTests/testFlow() took 20.5 s; a journey may take 20 s"* ]] || false
}

@test "a picture test over 2 s for each state it drew fails" {
  report over-limits
  [ "$status" -eq 1 ]
  [[ "$output" == *"error: ScreenPictureTests/testStates() took 6.1 s; 3 pictures may take 6 s"* ]] || false
}

@test "a picture class with no references counts as one picture" {
  report over-limits
  [[ "$output" == *"error: MatchTests/testA() took 2.1 s; 1 picture may take 2 s"* ]] || false
}

@test "the first line counts the tests over their limit, and the report says what to do" {
  report over-limits
  [ "${lines[0]}" = "test time: 28.7 s · 3 passed, 3 over their limit" ]
  [[ "${lines[${#lines[@]} - 1]}" == "Speed it up or move the behaviour to a Mac test"*"needs Ben"* ]] || false
}

@test "a missing references folder counts every picture test as one picture" {
  run python3 -I "$SCRIPTS/test-times.py" "$TIMES/at-limits.json" no-such-folder
  [ "$status" -eq 1 ]
  [[ "$output" == *"error: ScreenPictureTests/testStates() took 5.9 s; 1 picture may take 2 s"* ]] || false
}

@test "a failed test fails the report" {
  report failed
  [ "$status" -eq 1 ]
  [ "${lines[0]}" = "test time: 5.0 s · 1 passed, 1 failed" ]
  [[ "$output" == *"error: JourneyTests/testBroken() did not pass (Failed)"* ]] || false
}

@test "a skipped test fails the report" {
  report skipped
  [ "$status" -eq 1 ]
  [ "${lines[0]}" = "test time: 2.0 s · 1 passed, 1 skipped" ]
  [[ "$output" == *"error: JourneyTests/testLeftOut() did not pass (Skipped)"* ]] || false
}

@test "a result with no tests fails" {
  report empty
  [ "$status" -eq 1 ]
  [[ "$output" == *"error: no test ran"* ]] || false
}

@test "nested suites are walked" {
  report nested
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "test time: 6.0 s · 3 passed" ]
  [ "${lines[2]}" = "   3.0 s  InnerTests/testInner() (limit 20 s)" ]
}

@test "anything but two arguments is a usage error" {
  run python3 -I "$SCRIPTS/test-times.py" "$TIMES/seven.json"
  [ "$status" -eq 64 ]
  [[ "$output" == "usage: test-times.py TESTS_JSON SNAPSHOTS_DIR" ]] || false
}
