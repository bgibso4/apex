#!/usr/bin/env bash
# Every simulator test run goes through here (`make affected`, `make retest`, `make gate`, `make steady`,
# `make snapshots-record`), waits for another checkout's gate turn (scripts/gate-turn.sh), and ends with this checkout's simulator shut down (`make shutdown`).
#   sim-tests.sh affected  the classes the branch's changes touch (scripts/affected-tests.sh, BASE=origin/main)
#   sim-tests.sh retest    ONLY, or the affected classes, without building; refuses when the sources changed since
#                          the last good build
#   sim-tests.sh gate      every simulator test (`make gate-tests`): what scripts/mac-gate.sh runs before a merge
#   sim-tests.sh record    the pictures (ONLY narrows them), rewriting each reference that fails or is missing. The
#                          library reports a rewritten reference as a failure: run retest to confirm green
#   sim-tests.sh steady    ONLY, RUNS times in a row (default 10), stopping at the first run that is not green, with
#                          a line for each run: its test time, and passed or failed. What a new journey must pass
#                          before it merges (docs/areas/journeys.md)
# affected, gate, record and steady build once (build-for-testing), record the build fingerprint (even when tests then fail, so
# retest works next), then run test-without-building. The run's result bundle is .build/results/<mode>.xcresult;
# steady keeps one for each of its runs, steady-1.xcresult to steady-<RUNS>.xcresult, until the next steady starts,
# so the one slow run in ten can still be read.
# A run waits its turn (scripts/mac-turn.sh). One run at a time on this Mac, whatever the checkout: once it knows it
# has something to run, the script starts again as the holder of the Mac's lock, and builds, boots and tests there.
# Then, before each timed run, it waits for a calm Mac, up to a cap; past the cap it goes ahead and says the Mac was
# busy. A busy Mac changes no verdict: the limits are Ben's. The time report is told, and says when such a run
# may be repeated once (scripts/test-times.py). Nothing here repeats a run.
# A run that ran tests ends with the time report (scripts/test-times.py) and the Mac's reading from just before it,
# and is not green when the report is not: no test ran, a test did not pass, or a test took longer than its limit
# (a picture 2 s a state, a journey 12 s of steps, its launches not counted).
# Every run appends a line to .build/test-runs.log: time, mode, scope, build seconds, test seconds, exit status,
# seconds waited for its turn, seconds waited for a calm Mac, and the Mac's reading before the (last) run.
# Reads ONLY BASE RUNS SIM_DEST XCB_FLAGS PROJECT DERIVED from the environment (the Makefile exports them).
# The simulator boots after the build, not before it (`make boot`). When these tests still ran in CI, everything on
# a runner was slow for minutes after a simulator's first boot: in run 46052910220, which booted first, the token
# generator took 212 s where it takes 8 s and the build about 8 min. A new checkout's first run on the Mac boots a
# simulator that has never run, so the order stays.
# APEX_XCODEBUILD, APEX_XCRESULTTOOL, APEX_AFFECTED_CMD, APEX_BEAUTIFY and APEX_BOOT_CMD are seams for the bats tests,
# as are mac-turn.sh's own. APEX_TURN_SINCE is this script's note to itself that it holds the lock, and since when.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)/apex-ios" || exit
mode="${1:-}"
xcodebuild="${APEX_XCODEBUILD:-xcodebuild}"
affected="${APEX_AFFECTED_CMD:-scripts/affected-tests.sh}"
beautify="${APEX_BEAUTIFY:-xcbeautify}"
xcresulttool="${APEX_XCRESULTTOOL:-xcrun xcresulttool}"
boot="${APEX_BOOT_CMD:-make --no-print-directory boot}"
shutdown="${APEX_SHUTDOWN_CMD:-make --no-print-directory shutdown}"
fingerprint="scripts/build-fingerprint.sh"
turn="scripts/mac-turn.sh"
app="$DERIVED/Build/Products/Debug-iphonesimulator/Apex.app"

# The test identifiers to run, one per line, or ALL, or nothing. And how many times in a row.
runs=1
case "$mode" in
steady)
	scope="${ONLY:-}"
	runs="${RUNS:-10}"
	if [ -z "$scope" ] || ! [[ "$runs" =~ ^[1-9][0-9]*$ ]]; then
		echo 'usage: make steady ONLY="<Target/Class[/test]> …" [RUNS=<how many times in a row, default 10>]' >&2
		exit 64
	fi
	;;
gate) scope=ALL ;;
record)
	scope="${ONLY:-ApexSnapshotTests}"
	export TEST_RUNNER_SNAPSHOT_TESTING_RECORD=failed # reaches the tests as SNAPSHOT_TESTING_RECORD
	;;
affected | retest)
	scope="${ONLY:-}"
	if [ -z "$scope" ] || [ "$mode" = affected ]; then
		scope="$("$affected" "${BASE:-origin/main}")" || exit
	fi
	;;
*)
	echo "usage: sim-tests.sh affected|retest|gate|record|steady" >&2
	exit 64
	;;
esac
scope="$(echo $scope)" # one line, space-separated
case " $scope " in *" ALL "*) scope=ALL ;; esac # everything, whatever else is named
if [ -z "$scope" ]; then
	echo "nothing to run: the changes touch no app code or tests."
	exit 0
fi

args=()
if [ "$scope" != ALL ]; then
	for id in $scope; do args+=("-only-testing:$id"); done
fi
common=(${XCB_FLAGS:-} -project "$PROJECT" -scheme Apex -derivedDataPath "$DERIVED" -destination "$SIM_DEST")

if [ "$mode" = retest ] && { [ ! -d "$app" ] || ! "$fingerprint" current; }; then
	echo "error: the sources changed since the last build (or there is none), so retest would run stale code." >&2
	echo "Rebuild with make affected." >&2
	exit 2
fi

# From here the run needs the Mac to itself. Everything above is worked out again under the lock, beside the build it
# belongs to: the wait for a turn can be minutes, and the sources may change in them.
# First, while another checkout holds the gate turn, the run waits for it (scripts/gate-turn.sh; Ben, 2026-12-04,
# issue 302): every mode, the gate's too, whose holder passes on its own lock. Not under the Mac's lock: the gate it
# waits for would then wait for it.
if [ -z "${APEX_TURN_SINCE:-}" ]; then
	who="$mode in $(basename "$(dirname "$PWD")")"
	scripts/gate-turn.sh wait "$who"
	APEX_TURN_SINCE="$(date +%s)" exec "$turn" hold "$who" scripts/sim-tests.sh "$@"
fi
turn_seconds=$(($(date +%s) - APEX_TURN_SINCE))
# Whatever happens from here, the run shuts this checkout's simulator down as it ends, once, pass or fail (Ben,
# 2026-12-03: a booted simulator holds 9 to 10 GB; build/perf1/mac-memory.md). Silent, and its own failure (one
# already shut down) is none: the run's exit status and last line stay its own.
trap '$shutdown >/dev/null 2>&1 || true' EXIT

build_seconds=0
status=0
if [ "$mode" != retest ]; then
	start=$SECONDS
	before="$("$fingerprint")"
	"$fingerprint" forget # products change from here on; only a good build records again
	"$xcodebuild" build-for-testing "${common[@]}" | "$beautify"
	status=$?
	build_seconds=$((SECONDS - start))
	[ "$status" -eq 0 ] && "$fingerprint" record "$before"
fi

boot_seconds=0
if [ "$status" -eq 0 ]; then
	start=$SECONDS
	$boot
	status=$?
	boot_seconds=$((SECONDS - start))
fi

test_seconds=0
calm_seconds=0
mac="-"
run=0
[ "$mode" != steady ] || rm -rf .build/results/steady-*.xcresult* # the last steady's, kept until now
while [ "$status" -eq 0 ] && [ "$run" -lt "$runs" ]; do
	run=$((run + 1))
	[ "$mode" = steady ] && results=".build/results/steady-$run.xcresult" || results=".build/results/$mode.xcresult"
	start=$SECONDS
	mac="$("$turn" calm)"
	calm_seconds=$((calm_seconds + SECONDS - start))
	start=$SECONDS
	rm -rf "$results" # xcodebuild refuses a result bundle path that exists
	"$xcodebuild" test-without-building "${common[@]}" -resultBundlePath "$results" ${args[@]+"${args[@]}"} | "$beautify"
	status=$?
	test_seconds=$((test_seconds + SECONDS - start))
	mkdir -p .build/results
	# The report is told the run went ahead marked BUSY, by the reading's own word, so the two cannot disagree. Not
	# when xcodebuild itself failed: that run has more wrong with it than its times.
	busy=""
	case "$status $mac" in "0 "*" · BUSY: "*) busy=--busy ;; esac
	# Each journey's activities too, one document a line beside the results: the report takes its launches out of its
	# time (scripts/test-times.py). One that cannot be had is left out, and that journey judged on its whole time.
	report="$($xcresulttool get test-results tests --path "$results" --compact >"$results.json" &&
		python3 -I scripts/test-times.py --journeys "$results.json" | while read -r id; do
			$xcresulttool get test-results activities --path "$results" --compact --test-id "$id"
			echo
		done >"$results.activities.json" &&
		python3 -I scripts/test-times.py "$results.json" SnapshotTests/__Snapshots__ "$results.activities.json" $busy)"
	report_status=$?
	[ -z "$report" ] || echo "$report"
	echo "mac before the run: $mac"
	[ "$status" -ne 0 ] || status=$report_status
	if [ "$mode" = steady ]; then
		time="$(sed -n '1s/^test time: \([0-9.]* s\).*/\1/p' <<<"$report")"
		[ "$status" -eq 0 ] && verdict=passed || verdict=failed
		echo "steady: run $run of $runs · ${time:-no test time} · $verdict"
	fi
done

mkdir -p .build
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$mode" "$scope" "$build_seconds" \
	"$test_seconds" "$status" "$turn_seconds" "$calm_seconds" "$mac" >>.build/test-runs.log
count="$(echo "$scope" | wc -w | tr -d ' ')"
[ "$scope" = ALL ] && what="everything" || what="$count test ids"
echo "test-runs: $mode · $what · turn ${turn_seconds} s · build ${build_seconds} s · boot ${boot_seconds} s ·" \
	"calm ${calm_seconds} s · tests ${test_seconds} s · exit $status"
exit "$status"
