#!/usr/bin/env python3
"""The time report every simulator test run ends with (scripts/sim-tests.sh).

    test-times.py TESTS_JSON SNAPSHOTS_DIR [--busy]

TESTS_JSON is the output of `xcrun xcresulttool get test-results tests --path <bundle> --compact`. SNAPSHOTS_DIR
(SnapshotTests/__Snapshots__) holds the pictures' reference images, one folder for each test class.

Prints the total test time, how many tests passed, and the five slowest tests with their limits. It exits 1 when no
test ran, when a test did not pass, and when a test took longer than its limit:

    a journey   20 s. A journey is a test in a UI test bundle.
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
JOURNEY_LIMIT = 20  # seconds
PICTURE_LIMIT = 2  # seconds for each state drawn
REPEAT_ONCE = "BUSY and only over time limits: this run may be repeated once (Ben, 2026-11-30). A repeat is never repeated."

Test = collections.namedtuple("Test", "identifier seconds result is_journey")


def tests_under(node, in_ui_bundle=False):
    """Every test case under a node of the result tree, however deep its suites nest."""
    in_ui_bundle = in_ui_bundle or node.get("nodeType") == "UI test bundle"
    if node.get("nodeType") == "Test Case":
        yield Test(node["nodeIdentifier"], node.get("durationInSeconds", 0), node.get("result"), in_ui_bundle)
        return
    for child in node.get("children", []):
        yield from tests_under(child, in_ui_bundle)


def limit_of(test, snapshots):
    """The most seconds a test may take, and what that is the limit of, for the message."""
    if test.is_journey:
        return JOURNEY_LIMIT, "a journey"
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
    if len(arguments) not in (2, 3) or arguments[2:] not in ([], ["--busy"]):
        print("usage: test-times.py TESTS_JSON SNAPSHOTS_DIR [--busy]", file=sys.stderr)
        return 64
    results, snapshots = (pathlib.Path(argument) for argument in arguments[:2])
    mac_was_busy = len(arguments) == 3
    tests = [test for node in json.loads(results.read_text()).get("testNodes", []) for test in tests_under(node)]
    if not tests:
        print("error: no test ran, so this run proves nothing")
        return 1

    limits = {test: limit_of(test, snapshots) for test in tests}
    over = [test for test in tests if test.seconds > limits[test][0]]
    print(f"test time: {sum(test.seconds for test in tests):.1f} s · {counts(tests, len(over))}")
    print("slowest:")
    for test in sorted(tests, key=lambda test: test.seconds, reverse=True)[:SLOWEST_SHOWN]:
        print(f"{test.seconds:6.1f} s  {test.identifier} (limit {limits[test][0]:g} s)")

    not_passed = [test for test in tests if test.result != "Passed"]
    for test in not_passed:
        print(f"error: {test.identifier} did not pass ({test.result})")
    for test in over:
        limit, what = limits[test]
        print(f"error: {test.identifier} took {test.seconds:.1f} s; {what} may take {limit:g} s")
    if over:
        print('Speed it up or move the behaviour to a Mac test (AGENTS.md, "Keeping it fast"). Changing a limit needs Ben.')
    if mac_was_busy and over and not not_passed:
        print(REPEAT_ONCE)
    return 1 if not_passed or over else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
