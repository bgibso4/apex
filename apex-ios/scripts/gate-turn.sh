#!/usr/bin/env bash
# The gate turn (docs/areas/keeping-it-fast.md, "Gate turns"): one file in the MAIN checkout,
# apex-ios/build/gate-turn/lock, written by hand by the worker whose gate runs. Its first line says who, the pull
# request and the time; its second, the holder's checkout. A lock older than the cap (12 minutes) is stale.
#   gate-turn.sh wait <who>  waits while another checkout holds a live turn, saying once on stderr whose turn it is
#                            and since when, then returns 0: it never fails and never skips the work after it. Every
#                            make target that loads the Mac calls it first (Ben, 2026-12-04, issue 302: "If it ends
#                            the lock leaks."), through the Makefile's WAIT_TURN and scripts/sim-tests.sh.
#   gate-turn.sh held        exit 0 when another checkout holds a live turn, 1 when not
#   gate-turn.sh path        the lock's path, found from the checkout this runs in
# The stop hook (scripts/hooks/stop-gate.sh) sources this file for the same answers, inside its own deadline.
# No lock, no git, no main checkout (CI, a copy outside git): no turn, so no wait and no error.
# Inside the simulator test run that holds the Mac (scripts/mac-turn.sh marks it with APEX_TURN_HELD) wait returns at
# once: that run boots through `make boot`, and waiting there would hold the Mac from the very gate it waits for.
# APEX_TURN_POLL and APEX_TURN_CAP are shortened by the tests. Like every APEX_ variable, one in the environment stops
# `make gate` posting its result (scripts/mac-gate.sh).

gate_turn_poll="${APEX_TURN_POLL:-5}"
gate_turn_cap="${APEX_TURN_CAP:-720}"

# Both clocks read in fractions of a second: in whole seconds a wait of the cap could end just over one second short
# of it (issue 302; macOS's bash 3.2 has no EPOCHREALTIME, its date no %N, so perl's clock, as stock as bash).
gate_turn_now() { /usr/bin/perl -MTime::HiRes=time -e 'printf "%.3f\n", time'; }
# Whether less than the cap has passed since $1, a time from gate_turn_now or a file's fractional mtime.
gate_turn_under_cap() { awk -v since="$1" -v now="$(gate_turn_now)" -v cap="$gate_turn_cap" 'BEGIN { exit !(now - since < cap) }'; }

# The main checkout's lock, from whichever worktree this runs in; nothing outside git.
gate_turn_lock() {
	local common
	common="$(git rev-parse --git-common-dir 2>/dev/null)" || return 0
	echo "$(cd "$common/.." && pwd -P)/apex-ios/build/gate-turn/lock"
}

# Another checkout's live turn: the lock is there, younger than the cap, and its second line is not this checkout (a
# holder whose turn ended while its own gate ran would otherwise wait on itself).
gate_turn_held() {
	local lock this
	lock="$(gate_turn_lock)"
	[ -n "$lock" ] && [ -f "$lock" ] || return 1
	gate_turn_under_cap "$(stat -f %Fm "$lock" 2>/dev/null || echo 0)" || return 1
	this="$(cd "$(git rev-parse --show-toplevel)" && pwd -P)"
	[ "$(sed -n 2p "$lock" 2>/dev/null)" != "$this" ]
}

gate_turn_wait() {
	local who="$1" lock
	[ -z "${APEX_TURN_HELD:-}" ] || return 0
	gate_turn_held || return 0
	lock="$(gate_turn_lock)"
	echo "gate-turn: $who waits for the gate turn of $(head -n 1 "$lock" 2>/dev/null)," \
		"since $(date -r "$(stat -f %m "$lock" 2>/dev/null || date +%s)" +%H:%M:%S), and starts by itself when its lock" \
		"goes or is $gate_turn_cap s old" >&2
	while gate_turn_held; do sleep "$gate_turn_poll"; done
	return 0
}

# Sourced (the stop hook), it only defines the functions above.
[ "${BASH_SOURCE[0]}" = "$0" ] || return 0

set -uo pipefail
if [ "${1:-}" = wait ] && [ $# -eq 2 ]; then
	gate_turn_wait "$2"
elif [ "${1:-}" = held ] && [ $# -eq 1 ]; then
	gate_turn_held
elif [ "${1:-}" = path ] && [ $# -eq 1 ]; then
	gate_turn_lock
else
	echo "usage: gate-turn.sh wait <who> | gate-turn.sh held | gate-turn.sh path" >&2
	exit 64
fi
