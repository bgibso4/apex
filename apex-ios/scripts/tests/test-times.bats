#!/usr/bin/env bats

# scripts/test-times.py: the time report every simulator run ends with, and what makes it fail. The fixtures are
# hand-written in the shape `xcrun xcresulttool get test-results tests --compact` gives, and beside some of them
# <fixture>.activities.json, one `xcrun xcresulttool get test-results activities --compact` document a line for its
# journeys; fixtures/times/snapshots is a references folder in which ScreenPictureTests has three pictures. Every `[[ ]]` below ends in `|| false`: on
# macOS's bash 3.2 a failing `[[ ]]` that is not a test's last command does not fail the test.
SCRIPTS="$BATS_TEST_DIRNAME/.."
TIMES="$SCRIPTS/tests/fixtures/times"

setup() {
  cd "$BATS_TEST_TMPDIR"
}

# report FIXTURE [--busy]: the report for a fixture, with its journeys' activities when it has them (none when not), of
# a run that went ahead on a busy Mac when it says so.
report() {
  local activities="$TIMES/$1.activities.json"
  [ -e "$activities" ] || activities=/dev/null
  run python3 -I "$SCRIPTS/test-times.py" "$TIMES/$1.json" "$TIMES/snapshots" "$activities" ${2:-}
}
REPEAT="BUSY and only over time limits: this run may be repeated once (Ben, 2026-11-30). A repeat is never repeated."

@test "the report gives the total, the count and the slowest five with their limits" {
  report seven
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "test time: 28.0 s · 7 passed" ]
  [ "${lines[1]}" = "slowest:" ]
  [ "${lines[2]}" = "  12.5 s  JourneyTests/testFlow() (4.5 s launching · 8.0 s of steps, limit 12 s)" ]
  [ "${lines[3]}" = "   7.5 s  JourneyTests/testOther() (0.0 s launching · 7.5 s of steps, limit 12 s)" ]
  [ "${lines[4]}" = "   2.0 s  ScreenPictureTests/testStates() (limit 6 s)" ]
  [ "${lines[5]}" = "   1.9 s  MatchTests/test1() (limit 2 s)" ]
  [ "${lines[6]}" = "   1.8 s  MatchTests/test2() (limit 2 s)" ]
  [ "${#lines[@]}" -eq 7 ]
}

@test "a journey's steps just under 12 s and pictures just under 2 s a state pass" {
  report at-limits
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "test time: 27.7 s · 3 passed" ]
  [[ "$output" != *"error:"* ]] || false
}

@test "a journey whose steps take over 12 s fails, and the message gives its launches" {
  report over-limits
  [ "$status" -eq 1 ]
  [[ "$output" == *"error: JourneyTests/testFlow() took 12.1 s of steps (20.5 s with 8.4 s launching); a journey's steps may take 12 s"* ]] || false
}

@test "a journey is judged on its steps: long launches, a relaunch after a kill among them, do not count" {
  report launches
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "test time: 34.0 s · 2 passed" ]
  [ "${lines[2]}" = "  25.0 s  JourneyTests/testRelaunch() (15.0 s launching · 10.0 s of steps, limit 12 s)" ]
}

@test "a launch ends where the next activity starts, the last of a step where the step ends, the last of all at the test's end" {
  report launches
  [ "${lines[3]}" = "   9.0 s  JourneyTests/testLastIsOpen() (8.5 s launching · 0.5 s of steps, limit 12 s)" ]
}

@test "a journey with no launch among its activities, or no activities, is judged on its whole time" {
  report no-launch
  [ "$status" -eq 1 ]
  [[ "$output" == *"error: JourneyTests/testNoLaunch() took 12.5 s of steps (12.5 s with 0.0 s launching); a journey's steps may take 12 s"* ]] || false
  run python3 -I "$SCRIPTS/test-times.py" "$TIMES/no-launch.json" "$TIMES/snapshots" /dev/null
  [ "$status" -eq 1 ]
  [[ "$output" == *"took 12.5 s of steps (12.5 s with 0.0 s launching)"* ]] || false
}

@test "--journeys lists the journeys, one id a line, for their activities to be fetched" {
  run python3 -I "$SCRIPTS/test-times.py" --journeys "$TIMES/seven.json"
  [ "$status" -eq 0 ]
  [ "$output" = "$(printf 'JourneyTests/testFlow()\nJourneyTests/testOther()')" ]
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
  run python3 -I "$SCRIPTS/test-times.py" "$TIMES/at-limits.json" no-such-folder "$TIMES/at-limits.activities.json"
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
  [ "${lines[2]}" = "   3.0 s  InnerTests/testInner() (0.0 s launching · 3.0 s of steps, limit 12 s)" ]
}

@test "a run on a busy Mac whose only failures are tests over their limit may be repeated once, and the report says so" {
  report over-limits --busy
  [ "$status" -eq 1 ]
  [ "${lines[${#lines[@]} - 1]}" = "$REPEAT" ]
  [[ "$output" == *"error: JourneyTests/testFlow() took 12.1 s of steps"* ]] || false
}

@test "the same run on a Mac that was calm may not, and the report says nothing of repeating" {
  report over-limits
  [ "$status" -eq 1 ]
  [[ "$output" != *"repeated"* ]] || false
}

@test "a busy Mac excuses no test that failed: beside one over its limit, alone, or skipped" {
  for fixture in failed-and-over failed skipped empty; do
    report "$fixture" --busy
    [ "$status" -eq 1 ]
    [[ "$output" != *"repeated"* ]] || false
  done
  report failed-and-over --busy
  [[ "$output" == *"error: JourneyTests/testSlow() took 21.0 s of steps (21.0 s with 0.0 s launching); a journey's steps may take 12 s"* ]] || false
  [[ "$output" == *"error: JourneyTests/testBroken() did not pass (Failed)"* ]] || false
}

@test "a green run on a busy Mac is green, and has nothing to repeat" {
  report seven --busy
  [ "$status" -eq 0 ]
  [[ "$output" != *"repeated"* ]] || false
}

@test "anything but three arguments, or a fourth that is not --busy, is a usage error" {
  run python3 -I "$SCRIPTS/test-times.py" "$TIMES/seven.json" "$TIMES/snapshots"
  [ "$status" -eq 64 ]
  [ "${lines[0]}" = "usage: test-times.py TESTS_JSON SNAPSHOTS_DIR ACTIVITIES [--busy]" ]
  [ "${lines[1]}" = "       test-times.py --journeys TESTS_JSON" ]
  report seven --calm
  [ "$status" -eq 64 ]
  run python3 -I "$SCRIPTS/test-times.py" "$TIMES/seven.json" "$TIMES/snapshots" /dev/null --busy more
  [ "$status" -eq 64 ]
  run python3 -I "$SCRIPTS/test-times.py" --journeys
  [ "$status" -eq 64 ]
}
