#!/usr/bin/env bash
# Every simulator test run goes through here (`make affected`, `make retest`, `make gate`, `make steady`,
# `make snapshots-record`).
#   sim-tests.sh affected  the classes the branch's changes touch (scripts/affected-tests.sh, BASE=origin/main)
#   sim-tests.sh retest    ONLY, or the affected classes, without building; refuses when the sources changed since
#                          the last good build
#   sim-tests.sh gate      every simulator test (`make gate-tests`): what scripts/mac-gate.sh runs before a merge
#   sim-tests.sh record    the pictures (ONLY narrows them), rewriting each reference that fails or is missing. The
#                          library reports a rewritten reference as a failure: run retest to confirm green
#   sim-tests.sh steady    ONLY, RUNS times in a row (default 10), stopping at the first run that is not green, with
#                          a line for each run: its test time, and passed or failed. What a new journey must pass
#                          before it merges (AGENTS.md, "Where tests go")
# affected, gate, record and steady build once (build-for-testing), record the build fingerprint (even when tests then fail, so
# retest works next), then run test-without-building. The run's result bundle is .build/results/<mode>.xcresult.
# A run that ran tests ends with the time report (scripts/test-times.py), and is not green when the report is not:
# no test ran, a test did not pass, or a test took longer than its limit (a picture 2 s a state, a journey 20 s).
# Every run appends a line to .build/test-runs.log: time, mode, scope, build seconds, test seconds, exit status.
# Reads ONLY BASE RUNS SIM_DEST XCB_FLAGS PROJECT DERIVED from the environment (the Makefile exports them).
# The simulator boots after the build, not before it (`make boot`). When these tests still ran in CI, everything on
# a runner was slow for minutes after a simulator's first boot: in run 46052910220, which booted first, the token
# generator took 212 s where it takes 8 s and the build about 8 min. A new checkout's first run on the Mac boots a
# simulator that has never run, so the order stays.
# APEX_XCODEBUILD, APEX_XCRESULTTOOL, APEX_AFFECTED_CMD, APEX_BEAUTIFY and APEX_BOOT_CMD are seams for the bats tests.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)/apex-ios" || exit
mode="${1:-}"
xcodebuild="${APEX_XCODEBUILD:-xcodebuild}"
affected="${APEX_AFFECTED_CMD:-scripts/affected-tests.sh}"
beautify="${APEX_BEAUTIFY:-xcbeautify}"
xcresulttool="${APEX_XCRESULTTOOL:-xcrun xcresulttool}"
boot="${APEX_BOOT_CMD:-make --no-print-directory boot}"
fingerprint="scripts/build-fingerprint.sh"
app="$DERIVED/Build/Products/Debug-iphonesimulator/Apex.app"
results=".build/results/$mode.xcresult"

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

build_seconds=0
status=0
if [ "$mode" = retest ]; then
	if [ ! -d "$app" ] || ! "$fingerprint" current; then
		echo "error: the sources changed since the last build (or there is none), so retest would run stale code." >&2
		echo "Rebuild with make affected." >&2
		exit 2
	fi
else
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
run=0
while [ "$status" -eq 0 ] && [ "$run" -lt "$runs" ]; do
	run=$((run + 1))
	start=$SECONDS
	rm -rf "$results" # xcodebuild refuses a result bundle path that exists
	"$xcodebuild" test-without-building "${common[@]}" -resultBundlePath "$results" ${args[@]+"${args[@]}"} | "$beautify"
	status=$?
	test_seconds=$((test_seconds + SECONDS - start))
	mkdir -p .build/results
	report="$($xcresulttool get test-results tests --path "$results" --compact >"$results.json" &&
		python3 -I scripts/test-times.py "$results.json" SnapshotTests/__Snapshots__)"
	report_status=$?
	[ -z "$report" ] || echo "$report"
	[ "$status" -ne 0 ] || status=$report_status
	if [ "$mode" = steady ]; then
		time="$(sed -n '1s/^test time: \([0-9.]* s\).*/\1/p' <<<"$report")"
		[ "$status" -eq 0 ] && verdict=passed || verdict=failed
		echo "steady: run $run of $runs · ${time:-no test time} · $verdict"
	fi
done

mkdir -p .build
printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$mode" "$scope" "$build_seconds" "$test_seconds" \
	"$status" >>.build/test-runs.log
count="$(echo "$scope" | wc -w | tr -d ' ')"
[ "$scope" = ALL ] && what="everything" || what="$count test ids"
echo "test-runs: $mode · $what · build ${build_seconds} s · boot ${boot_seconds} s · tests ${test_seconds} s · exit $status"
exit "$status"
