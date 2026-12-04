#!/usr/bin/env bash
# Stop / SubagentStop: `make fast` must have passed on the current Swift sources before anyone finishes.
# Decided by content fingerprint (swift-fingerprint.sh), not by which tool edited what. A branch that changed
# nothing the fingerprint covers never runs anything, so work outside apex-ios/ is never held up.
# APEX_FAST_CMD overrides the command (tests). Serialized across sessions with a portable mkdir lock,
# because macOS has no flock.
set -euo pipefail
# A checkout without apex-ios/ (an older branch) is none of this hook's business.
[ -d "${CLAUDE_PROJECT_DIR:-$PWD}/apex-ios" ] || exit 0
# Fail open: a missing jq must not trap every session behind an unfinishable gate.
command -v jq >/dev/null || {
	printf '{"systemMessage":"jq missing: Fast gate skipped. Install it: brew install jq"}\n'
	exit 0
}

tmp="${TMPDIR:-/tmp}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fingerprint="${APEX_FINGERPRINT_CMD:-$here/swift-fingerprint.sh}"
# Counter is keyed by agent_id when present (SubagentStop), else session_id.
session="$(jq -r '.agent_id // .session_id // empty' | tr -c 'A-Za-z0-9_-\n' '_')"
counter="$tmp/apex-stop-$session"
max_attempts=3

output=""
lock=""
holding_lock=0
failed_command=""
# Fail loud: any unexpected internal error blocks with its cause. A bare exit 1 is a non-blocking
# error to Claude Code, which would let the session finish unverified.
on_error() { failed_command="$BASH_COMMAND"; }
on_exit() {
	local status=$?
	[ -z "$output" ] || rm -f "$output"
	[ "$holding_lock" -eq 0 ] || rm -rf "$lock"
	if [ "$status" -ne 0 ]; then
		jq -n --arg cmd "$failed_command" --arg status "$status" \
			'{decision: "block", reason: ("stop gate error: `" + $cmd + "` exited " + $status + ". Run `make -C apex-ios fast` and check apex-ios/scripts/hooks/stop-gate.sh.")}'
		exit 0
	fi
}
trap on_error ERR
trap on_exit EXIT

cd "${CLAUDE_PROJECT_DIR:-$PWD}/apex-ios"
[ -n "$session" ] || exit 0
"$fingerprint" untouched && exit 0
"$fingerprint" current && exit 0

# The gate turn (docs/areas/keeping-it-fast.md, "Gate turns"; Ben, 2026-12-03): while another checkout's gate holds
# the lock in the main checkout's apex-ios/build/gate-turn/lock, wait for it to end, at most the cap in all, then
# build as always: never skipped. A lock older than the cap is stale and waits for nothing. APEX_TURN_POLL and
# APEX_TURN_CAP are shortened by the tests.
turn_poll="${APEX_TURN_POLL:-5}"
turn_cap="${APEX_TURN_CAP:-720}"
# Both clocks of the wait (the lock's age, and how long this hook has waited) read in fractions of a second: in whole
# seconds a wait of the cap could end just over one second short of it (issue 302; macOS's bash 3.2 has no
# EPOCHREALTIME, its date no %N, so perl's clock, as stock as bash).
now() { /usr/bin/perl -MTime::HiRes=time -e 'printf "%.3f\n", time'; }
under_cap() { awk -v since="$1" -v now="$(now)" -v cap="$turn_cap" 'BEGIN { exit !(now - since < cap) }'; }
waiting_since="$(now)"
main_checkout="$(cd "$(git rev-parse --git-common-dir)/.." && pwd -P)"
turn_lock="$main_checkout/apex-ios/build/gate-turn/lock"
this_checkout="$(cd "$(git rev-parse --show-toplevel)" && pwd -P)"
# A lock's second line, when written, is the holder's checkout: its own session never waits on it, or a holder whose
# turn ended while its gate ran would wait on itself.
turn_is_fresh() {
	[ -f "$turn_lock" ] && under_cap "$(stat -f %Fm "$turn_lock" 2>/dev/null || echo 0)" &&
		[ "$(sed -n 2p "$turn_lock" 2>/dev/null)" != "$this_checkout" ]
}
# The hook's own deadline (the lead's option b, 2026-12-03): Claude Code stops a hook at its 1200 s timeout
# (.claude/settings.json) and counts that as no block, so the session would finish unverified. Every wait here comes
# out of APEX_STOP_BUDGET, keeping APEX_FAST_RESERVE for the build. `make fast` itself waits for a simulator test run
# that holds the Mac (scripts/mac-turn.sh wait, with no limit), so that wait happens here first, inside the deadline,
# and make fast's own then finds no one. When what is left cannot fit a build, the hook blocks before starting one,
# saying whose turn it is. That block is not a failed build: it never counts as one of the three attempts.
budget="${APEX_STOP_BUDGET:-1100}"
reserve="${APEX_FAST_RESERVE:-360}"
# scripts/mac-turn.sh's lock, at its own default; APEX_TURN_LOCK is its seam, and this hook's tests use it too.
mac_lock="${APEX_TURN_LOCK:-$HOME/Library/Caches/apex-ios/sim-tests.lock}"
mac_is_held() {
	[ -e "$mac_lock" ] && ! /usr/bin/lockf -k -s -t 0 "$mac_lock" true 2>/dev/null
}
lock_age() { echo $(($(date +%s) - $(stat -f %m "$1" 2>/dev/null || date +%s))); }
# Blocks, saying what holds things up, and leaves the attempt counter alone.
too_late() {
	local held
	case "$1" in
	gate) held="A gate turn is still running: $(head -n 1 "$turn_lock" 2>/dev/null || true), its lock $(lock_age "$turn_lock") s old." ;;
	mac) held="A simulator test run still holds the Mac: $(head -n 1 "$mac_lock" 2>/dev/null || true)." ;;
	*) held="Waiting for this checkout's other stop gate used up this hook's time." ;;
	esac
	jq -n --arg held "$held" --arg budget "$budget" \
		'{decision: "block", reason: ($held + " What is left of this hook'"'"'s " + $budget + " s would not fit make fast, so it ran nothing and skipped nothing: stop again in a few minutes. This is not one of the three attempts.")}'
	exit 0
}
fits_a_build() { [ $((SECONDS + reserve)) -lt "$budget" ]; }
# Waits while `$2…` holds (gate: a gate turn; mac: a simulator test run holding the Mac), saying once why, and
# blocks as soon as what is left could not fit a build.
wait_while() {
	local kind="$1"
	shift
	local said=""
	while "$@"; do
		fits_a_build || too_late "$kind"
		if [ -z "$said" ]; then
			case "$kind" in
			gate) printf 'stop gate: waiting for the gate turn of %s (at most %s s), then make fast\n' \
				"$(head -n 1 "$turn_lock" 2>/dev/null || true)" "$turn_cap" >&2 ;;
			mac) printf 'stop gate: waiting for the simulator test run holding the Mac (%s), then make fast\n' \
				"$(head -n 1 "$mac_lock" 2>/dev/null || true)" >&2 ;;
			esac
			said=yes
		fi
		sleep "$turn_poll"
	done
}
gate_turn_waits() { turn_is_fresh && under_cap "$waiting_since"; }
wait_while gate gate_turn_waits

# One lock per checkout, named by a checksum of its path: two worktrees never wait on each other.
lock="$tmp/apex-fast.lock.$(pwd -P | cksum | cut -d' ' -f1).d"
acquire_lock() {
	until mkdir "$lock" 2>/dev/null; do
		# This checkout's other stop gate is building: wait for it inside the deadline, never past it.
		fits_a_build || too_late deadline
		# Reclaim a lock whose owner died.
		owner="$(cat "$lock/pid" 2>/dev/null || true)"
		if [ -n "$owner" ] && ! kill -0 "$owner" 2>/dev/null; then
			rm -rf "$lock"
		fi
		sleep 0.1
	done
	echo $$ >"$lock/pid"
	holding_lock=1
}
acquire_lock
output="$(mktemp "$tmp/apex-fast-out.XXXXXX")"

# Another gate may have verified these exact sources while we waited for the lock.
"$fingerprint" current && exit 0

# The Mac is waited for here, right before the build, so `make fast`'s own wait (scripts/mac-turn.sh wait, with no
# limit) finds no one: a run that takes the Mac in the moments between is the one gap left.
wait_while mac mac_is_held

# The build starts only when it fits in what is left of the hook's time.
fits_a_build || too_late deadline

# Record the pre-run value: content edited during the run is never marked green.
before="$("$fingerprint")"
if bash -c "${APEX_FAST_CMD:-make fast}" >"$output" 2>&1; then
	"$fingerprint" record "$before"
	rm -f "$counter"
	exit 0
fi

attempts=$(($(cat "$counter" 2>/dev/null || echo 0) + 1))
if [ "$attempts" -ge "$max_attempts" ]; then
	rm -f "$counter"
	jq -n '{systemMessage: "Fast tests are still failing after 3 attempts: handing back. Run `make -C apex-ios fast` to see the failures."}'
	exit 0
fi
echo "$attempts" >"$counter"

# Lead with what failed (ANSI stripped): the Failing tests block, ✖ lines and compiler errors; then a short tail.
clean="$(perl -pe 's/\e\[[0-9;]*[A-Za-z]//g' "$output")"
failures="$(awk '
	/Failing tests:/ { block = 1; next }
	block && /^[[:space:]]*$/ { block = 0 }
	block || /✖/ || /error:/ { print }
' <<<"$clean" | head -n 30)"
{
	[ -z "$failures" ] || printf '%s\n\n' "$failures"
	printf 'make -C apex-ios fast failed (attempt %s of 3). Fix it before finishing. Last 20 lines:\n' "$attempts"
	tail -n 20 <<<"$clean"
} | jq -Rs '{decision: "block", reason: .}'
