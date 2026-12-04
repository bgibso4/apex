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
main_checkout="$(cd "$(git rev-parse --git-common-dir)/.." && pwd -P)"
turn_lock="$main_checkout/apex-ios/build/gate-turn/lock"
this_checkout="$(cd "$(git rev-parse --show-toplevel)" && pwd -P)"
# A lock's second line, when written, is the holder's checkout: its own session never waits on it, or a holder whose
# turn ended while its gate ran would wait on itself.
turn_is_fresh() {
	[ -f "$turn_lock" ] && [ $(($(date +%s) - $(stat -f %m "$turn_lock" 2>/dev/null || echo 0))) -lt "$turn_cap" ] &&
		[ "$(sed -n 2p "$turn_lock" 2>/dev/null)" != "$this_checkout" ]
}
if turn_is_fresh; then
	printf 'stop gate: waiting for the gate turn of %s (at most %s s), then make fast\n' \
		"$(head -n 1 "$turn_lock" 2>/dev/null || true)" "$turn_cap" >&2
	waited_since=$SECONDS
	while turn_is_fresh && [ $((SECONDS - waited_since)) -lt "$turn_cap" ]; do sleep "$turn_poll"; done
fi

# One lock per checkout, named by a checksum of its path: two worktrees never wait on each other.
lock="$tmp/apex-fast.lock.$(pwd -P | cksum | cut -d' ' -f1).d"
acquire_lock() {
	until mkdir "$lock" 2>/dev/null; do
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
