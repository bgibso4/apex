#!/usr/bin/env bash
# A simulator test run waits its turn on this Mac, and other heavy work waits for it. scripts/sim-tests.sh calls
# hold and calm; the Makefile calls wait, and so does Herdr's worktree bootstrap.
#   mac-turn.sh hold <who> <command…>  runs the command as the Mac's one simulator test run, and gives back its
#                                      exit status. While another run holds the lock it waits, saying on stderr
#                                      whom it waits for every 15 s. It never gives up: the lock is held only by
#                                      a run that is alive, and the line names its pid. Killing that pid frees
#                                      the lock.
#   mac-turn.sh wait <who>             waits while a simulator test run holds the Mac, saying on stderr whom it
#                                      waits for every 15 s as hold does, then returns holding nothing. Every
#                                      xcodebuild outside a simulator test run calls it first (`make build`,
#                                      `make fast`, the unused-code scan, `make device`): one started while a run
#                                      timed its tests made them slower, and the wait for calm cannot see a build
#                                      that starts after it (issue 180, Ben's option 1). So does a checkout's
#                                      setup (issue 202, Ben: "Yes, make setup wait"): `make setup`,
#                                      `make generate`, `make boot`, `make mocks`, and the heavy steps of Herdr's
#                                      worktree bootstrap (arsenal, profiles/). It waits through the run's build
#                                      and boot too: short beside its tests, but minutes in a cold checkout.
#                                      Inside the run that holds the Mac (hold marks its command's environment
#                                      with APEX_TURN_HELD) it returns at once: a run boots through `make boot`.
#   mac-turn.sh calm                   waits until the Mac is calm, saying on stderr what it read at each check,
#                                      and prints the last reading: "CPU 85% idle, load 2.10 · calm". After
#                                      CALM_CAP seconds it stops waiting and the reading says BUSY. Always exit 0:
#                                      the run goes ahead either way, and its report carries the reading.
# Why: test times are judged on this Mac with limits (scripts/test-times.py), and another checkout building or
# testing at the same moment makes the same test take longer through no fault of the code (Ben, 2026-11-30).
#
# The lock is one file for the whole Mac, outside every checkout, so worktrees share it. /usr/bin/lockf holds it for
# the life of the command and no longer: a run that is killed leaves the file and no lock, and a process the command
# leaves behind does not inherit it. The file holds who has it, for the next in line to say: the pid in it is the
# command's own, the child of lockf, so the lock goes when that process does.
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
# variable, one in the environment stops `make gate` posting its result (scripts/mac-gate.sh). So does
# APEX_TURN_HELD, which is hold's own: set by hand in a shell, every wait started from it returns at once.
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
	local who="$1" start=$SECONDS status not_yet
	shift
	mkdir -p "$(dirname "$lock")" && not_yet="$(mktemp)" || return
	while :; do
		# The shell under the lock removes our own file, writes who holds the lock, then becomes the command, which
		# is told it runs under the lock (APEX_TURN_HELD): a wait inside it has no one to wait for.
		/usr/bin/lockf -k -s -t "$every" "$lock" /bin/sh -c \
			'rm "$1" && echo "$2, pid $$ since $(date +%H:%M:%S)" >"$0" && shift 2 && export APEX_TURN_HELD=1 && exec "$@"' \
			"$lock" "$not_yet" "$who" "$@"
		status=$?
		# Our file gone means the command ran, and this is its status, 75 included. Still there, 75 is lockf's
		# "not got" and anything else is lockf failing.
		[ -e "$not_yet" ] || return "$status"
		if [ "$status" -ne 75 ]; then
			rm -f "$not_yet"
			return "$status"
		fi
		echo "mac-turn: waiting for another simulator test run to end ($(cat "$lock" 2>/dev/null)) · $((SECONDS - start)) s so far" >&2
	done
}

calm() {
	local start=$SECONDS sample=$CALM_SAMPLE waited_before="" line idle load builds now waited verdict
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
			verdict="calm${waited_before:+ after a wait of $waited s}"
			break
		elif [ "$waited" -ge "$cap" ]; then
			verdict="BUSY: not calm after a wait of $waited s"
			break
		fi
		sample=$CALM_RECHECK
		waited_before=yes
		echo "mac-turn: waiting for a calm Mac: $now · $waited s of $cap (calm is $CALM_IDLE% idle or more and no other xcodebuild)" >&2
	done
	echo "$now · $verdict"
}

if [ "${1:-}" = hold ] && [ $# -ge 3 ]; then
	shift
	hold "$@"
elif [ "${1:-}" = wait ] && [ $# -eq 2 ]; then
	[ -n "${APEX_TURN_HELD:-}" ] || hold "$2" true
elif [ "${1:-}" = calm ] && [ $# -eq 1 ]; then
	calm
else
	echo "usage: mac-turn.sh hold <who> <command…> | mac-turn.sh wait <who> | mac-turn.sh calm" >&2
	exit 64
fi
