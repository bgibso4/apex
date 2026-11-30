#!/usr/bin/env bash
# A simulator test run waits its turn on this Mac. scripts/sim-tests.sh calls both halves.
#   mac-turn.sh hold <who> <command…>  runs the command as the Mac's one simulator test run, and gives back its
#                                      exit status. While another run holds the lock it waits, saying on stderr
#                                      whom it waits for every 15 s. It never gives up: the lock is held only by
#                                      a run that is alive, and the line names its pid.
#   mac-turn.sh calm                   waits until the Mac is calm, saying on stderr what it read at each check,
#                                      and prints the last reading: "CPU 85% idle, load 2.10 · calm". After
#                                      CALM_CAP seconds it stops waiting and the reading says BUSY. Always exit 0:
#                                      the run goes ahead either way, and its report carries the reading.
# Why: test times are judged on this Mac with limits (scripts/test-times.py), and another checkout building or
# testing at the same moment makes the same test take longer through no fault of the code (Ben, 2026-11-30).
#
# The lock is one file for the whole Mac, outside every checkout, so worktrees share it. /usr/bin/lockf holds it for
# the life of the command and no longer: a run that is killed leaves the file and no lock, and a process the command
# leaves behind does not inherit it. The file holds who has it, for the next in line to say.
#
# Calm is two things read together, both of which answer within seconds of a run ending:
#   - the share of CPU that sat idle over the reading is CALM_IDLE or more, and
#   - no xcodebuild is running. Ours are over by then (the build is done, the tests not started), so any is another
#     checkout's. The CPU alone misses it about half the time: a build is quiet between its loud parts, and a warm
#     test run leaves the CPU as idle as a quiet Mac does.
# The load average is in the reading because earlier notes quote it, and is not judged: a test run pushes it past
# 100 and it takes minutes to fall, so a second gate would wait on the first one's echo.
# The numbers below were chosen from measurements on Ben's Mac on 2026-11-30 (AGENTS.md, "Keeping it fast", has
# them) and are his to change.
# APEX_TURN_LOCK, APEX_TURN_EVERY, APEX_MAC_READING and APEX_CALM_CAP are seams for the bats tests. Like every APEX_
# variable, one in the environment stops `make gate` posting its result (scripts/mac-gate.sh).
set -uo pipefail

CALM_IDLE=60   # percent of CPU idle, or more
CALM_SAMPLE=2  # seconds the first reading measures over: what a run on a calm Mac pays
CALM_RECHECK=5 # seconds each later reading measures over, so a wait says one line every 5 s
CALM_CAP=120   # seconds to wait for calm before going ahead on a busy Mac

lock="${APEX_TURN_LOCK:-$HOME/Library/Caches/apex-ios/sim-tests.lock}"
every="${APEX_TURN_EVERY:-15}"
cap="${APEX_CALM_CAP:-$CALM_CAP}"

# The Mac over the next so many seconds: "<CPU idle, percent> <1 min load average> <xcodebuild processes running>".
reading() {
	set -- $(iostat -n 0 -w "$1" -c 2 | tail -1) # us sy id 1m 5m 15m; the second line is the sample
	echo "${3:-} ${4:-} $(pgrep -x xcodebuild | wc -l | tr -d ' ')"
}

hold() {
	local who="$1, pid $$" start=$SECONDS status holder
	shift
	mkdir -p "$(dirname "$lock")" || return
	while :; do
		# The shell under the lock writes who holds it, then becomes the command.
		lockf -k -s -t "$every" "$lock" /bin/sh -c 'echo "$1 since $(date +%H:%M:%S)" >"$0" && shift && exec "$@"' \
			"$lock" "$who" "$@"
		status=$?
		holder="$(cat "$lock" 2>/dev/null)"
		# Our own name in the file means the command ran, whatever it exited with. Anything but lockf's "not got"
		# (75) is lockf failing.
		case "$holder" in "$who since "*) return "$status" ;; esac
		[ "$status" -eq 75 ] || return "$status"
		echo "mac-turn: waiting for ${holder:-another run} to finish its simulator tests · $((SECONDS - start)) s so far" >&2
	done
}

calm() {
	local start=$SECONDS sample=$CALM_SAMPLE line idle load builds now waited verdict
	while :; do
		line="$(${APEX_MAC_READING:-reading} "$sample")"
		read -r idle load builds <<<"$line"
		if ! [[ "$idle $builds" =~ ^[0-9]+\ [0-9]+$ ]]; then
			echo "not read: the measuring command gave '$line'"
			return
		fi
		now="CPU $idle% idle, load $load"
		[ "$builds" -eq 0 ] || now+=", $builds other xcodebuild running"
		waited=$((SECONDS - start))
		if [ "$idle" -ge "$CALM_IDLE" ] && [ "$builds" -eq 0 ]; then
			[ "$sample" = "$CALM_SAMPLE" ] && verdict=calm || verdict="calm after a wait of $waited s"
			break
		elif [ "$waited" -ge "$cap" ]; then
			verdict="BUSY: not calm after a wait of $waited s"
			break
		fi
		sample=$CALM_RECHECK
		echo "mac-turn: waiting for a calm Mac: $now · $waited s of $cap (calm is $CALM_IDLE% idle or more and no other xcodebuild)" >&2
	done
	echo "$now · $verdict"
}

case "${1:-} $#" in
"hold "[3-9]* | "hold "[1-9][0-9]*)
	shift
	hold "$@"
	;;
"calm 1") calm ;;
*)
	echo "usage: mac-turn.sh hold <who> <command…> | mac-turn.sh calm" >&2
	exit 64
	;;
esac
