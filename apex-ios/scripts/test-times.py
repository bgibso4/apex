#!/usr/bin/env python3
"""The time report every simulator test run ends with (scripts/sim-tests.sh).

    test-times.py TESTS_JSON SNAPSHOTS_DIR ACTIVITIES [--busy]
    test-times.py --journeys TESTS_JSON

TESTS_JSON is the output of `xcrun xcresulttool get test-results tests --path <bundle> --compact`. SNAPSHOTS_DIR
(SnapshotTests/__Snapshots__) holds the pictures' reference images, one folder for each test class. ACTIVITIES holds
the journeys' activity trees, one `xcrun xcresulttool get test-results activities --path <bundle> --compact
--test-id <id>` document a line; `--journeys` prints the ids to fetch them for, one a line (scripts/sim-tests.sh).

Prints the total test time, how many tests passed, and the five slowest tests with their limits. It exits 1 when no
test ran, when a test did not pass, and when a test took longer than its limit:

    a journey   12 s of steps. A journey is a test in a UI test bundle. Its launches do not count (Ben,
                2026-12-08, issue 302): an XCUITest launch takes 4 to 11 s on this Mac and moves with how busy it is.
                Its wait for the app to go idle is the app's own start (about 2.5 s), which no limit holds, so a
                slower start shows only in the report's launching figure. A launch is an `Open …` (or `Launch …`) activity, a relaunch after a kill
                too. Activities carry a start time only, so each runs until the next one starts, and the last of a
                list until its parent ends; the test's own list ends with the test. A journey with no launch among
                its activities, or none in ACTIVITIES, is judged on its whole time.
    a picture   2 s for each state the test drew. Any other test is a picture test, and one of them draws every
                state of a screen, so the states are counted: the `state.*.png` references in the folder of the
                test's class, and one when there are none. The limit is on the class's average state.

Time is judged on Ben's Mac, where the same test takes the same time from run to run (AGENTS.md, "Keeping it fast").
Changing a limit needs Ben.

--busy says the run went ahead on a busy Mac: it waited for calm up to the cap and did not find it
(scripts/mac-turn.sh). It changes no verdict. When every test passed and the only failures are tests over their
limit, the report's last line says the run may be repeated once (Ben, 2026-11-30): nothing repeats it by itself.
Run with `python3 -I`. Standard library only.
"""

import collections
import json
import pathlib
import sys

SLOWEST_SHOWN = 5
JOURNEY_LIMIT = 12  # seconds of steps, launches not counted
PICTURE_LIMIT = 2  # seconds for each state drawn
REPEAT_ONCE = "BUSY and only over time limits: this run may be repeated once (Ben, 2026-11-30). A repeat is never repeated."

LAUNCH_TITLES = ("Open ", "Launch ")
USAGE = "usage: test-times.py TESTS_JSON SNAPSHOTS_DIR ACTIVITIES [--busy]\n       test-times.py --journeys TESTS_JSON"

Test = collections.namedtuple("Test", "identifier seconds result is_journey")


def tests_under(node, in_ui_bundle=False):
    """Every test case under a node of the result tree, however deep its suites nest."""
    in_ui_bundle = in_ui_bundle or node.get("nodeType") == "UI test bundle"
    if node.get("nodeType") == "Test Case":
        yield Test(node["nodeIdentifier"], node.get("durationInSeconds", 0), node.get("result"), in_ui_bundle)
        return
    for child in node.get("children", []):
        yield from tests_under(child, in_ui_bundle)


def read_tests(path):
    return [test for node in json.loads(path.read_text()).get("testNodes", []) for test in tests_under(node)]


def launching(activities, end):
    """The seconds spent launching among sibling activities, the last of which ends at `end`."""
    seconds = 0
    for activity, following in zip(activities, activities[1:] + [None]):
        until = following["startTime"] if following else end
        if activity.get("title", "").startswith(LAUNCH_TITLES):
            seconds += until - activity["startTime"]
        else:
            seconds += launching(activity.get("childActivities", []), until)
    return seconds


def launches_in(path, tests):
    """Each journey's seconds of launches, by identifier, from the activity documents in a file."""
    seconds_of = {test.identifier: test.seconds for test in tests if test.is_journey}
    launches = collections.Counter()
    for line in path.read_text().splitlines():
        document = json.loads(line) if line.strip() else {}
        identifier = document.get("testIdentifier")
        if identifier not in seconds_of:
            continue
        # One run a test: no retries or iterations are passed. With more, each run's last activity would end at the
        # test's whole time, and the launches be overcounted.
        for run in document.get("testRuns", []):
            activities = run.get("activities", [])
            if activities:
                launches[identifier] += launching(activities, activities[0]["startTime"] + seconds_of[identifier])
    return launches


def judged(test, launches):
    """The seconds held against a test's limit: a journey's without its launches."""
    return max(0, test.seconds - launches[test.identifier]) if test.is_journey else test.seconds


def limit_of(test, snapshots):
    """The most seconds a test may take, and what that is the limit of, for the message."""
    if test.is_journey:
        return JOURNEY_LIMIT, "a journey's steps"
    pictures = max(1, len(list((snapshots / test.identifier.split("/")[0]).glob("state.*.png"))))
    return PICTURE_LIMIT * pictures, "1 picture" if pictures == 1 else f"{pictures} pictures"


def counts(tests, over):
    """How many tests passed, how many ended any other way, and how many are over their limit."""
    by_result = collections.Counter(str(test.result).lower() for test in tests)
    parts = [f"{by_result.pop('passed', 0)} passed"] + [f"{count} {result}" for result, count in sorted(by_result.items())]
    if over:
        parts.append(f"{over} over {'its' if over == 1 else 'their'} limit")
    return ", ".join(parts)


def main(arguments):
    if len(arguments) == 2 and arguments[0] == "--journeys":
        for test in read_tests(pathlib.Path(arguments[1])):
            if test.is_journey:
                print(test.identifier)
        return 0
    if len(arguments) < 3 or arguments[3:] not in ([], ["--busy"]) or "--journeys" in arguments:
        print(USAGE, file=sys.stderr)
        return 64
    results, snapshots, activities = (pathlib.Path(argument) for argument in arguments[:3])
    mac_was_busy = len(arguments) == 4
    tests = read_tests(results)
    if not tests:
        print("error: no test ran, so this run proves nothing")
        return 1

    launches = launches_in(activities, tests)
    limits = {test: limit_of(test, snapshots) for test in tests}
    over = [test for test in tests if judged(test, launches) > limits[test][0]]
    print(f"test time: {sum(test.seconds for test in tests):.1f} s · {counts(tests, len(over))}")
    print("slowest:")
    for test in sorted(tests, key=lambda test: test.seconds, reverse=True)[:SLOWEST_SHOWN]:
        steps = f"{launches[test.identifier]:.1f} s launching · {judged(test, launches):.1f} s of steps, " if test.is_journey else ""
        print(f"{test.seconds:6.1f} s  {test.identifier} ({steps}limit {limits[test][0]:g} s)")

    not_passed = [test for test in tests if test.result != "Passed"]
    for test in not_passed:
        print(f"error: {test.identifier} did not pass ({test.result})")
    for test in over:
        limit, what = limits[test]
        took = f"{test.seconds:.1f} s"
        if test.is_journey:
            took = f"{judged(test, launches):.1f} s of steps ({took} with {launches[test.identifier]:.1f} s launching)"
        print(f"error: {test.identifier} took {took}; {what} may take {limit:g} s")
    if over:
        print('Speed it up or move the behaviour to a Mac test (AGENTS.md, "Keeping it fast"). Changing a limit needs Ben.')
    if mac_was_busy and over and not not_passed:
        print(REPEAT_ONCE)
    return 1 if not_passed or over else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
