#!/usr/bin/env bash
# `make gate`: every simulator test (scripts/sim-tests.sh gate), then the result on GitHub, as a commit status named
# `mac-gate` on HEAD. A pull request shows it beside CI's `checks` and may not merge without it (AGENTS.md, "Merging").
# The simulator tests run on Ben's Mac and nowhere else (issue 101), so this status is the only record that they ran.
#
# A commit status and not a check run: GitHub lets only a GitHub App create a check run, and `gh` here holds a
# person's token.
#
# It takes no arguments and no verdict: it runs the tests itself. It posts success when the run was green, and a
# failure when it was not, with the report's counts and test time as the description. It posts nothing, and says
# why in its last line, when the result would not be about the commit GitHub has:
#   - the working tree has changes, before the run or after it (untracked files count: the build compiles them)
#   - HEAD moved during the run, is not on a branch, or is not the head of the branch on origin (the remote itself
#     is asked, not the local copy of it)
#   - a test seam of sim-tests.sh (an APEX_ variable) is in the environment: those swap its tools for stand-ins
# So a change to this script or to anything it runs is in the pushed commit, where the review sees it.
# Nothing else may post a commit status: scripts/hooks/guard-status-post.sh keeps an agent's shell from it.
#
# Exit status: the run's. 1 when the run was green and GitHub did not take the result, or there was no report.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)/apex-ios" || exit
context="mac-gate"
log=".build/gate.log"

sha="$(git rev-parse HEAD)" || exit
changes="$(git status --porcelain)"
mkdir -p .build
scripts/sim-tests.sh gate 2>&1 | tee "$log"
status="${PIPESTATUS[0]}"
changes+="$(git status --porcelain)"

# Why this run's result is not posted. Prints nothing when it may be.
why_not() {
	local seam branch remote
	seam="$(env | grep -o '^APEX_[A-Za-z_]*' | head -1)"
	if [ -n "$seam" ]; then
		echo "$seam is set, and a run with a stand-in for a tool proves nothing"
	elif [ -n "$changes" ]; then
		echo "the working tree has changes. Commit and push them, then run the gate again"
	elif [ "$(git rev-parse HEAD)" != "$sha" ]; then
		echo "HEAD moved during the run. Run the gate again"
	elif ! branch="$(git symbolic-ref --quiet --short HEAD)"; then
		echo "HEAD is not on a branch"
	elif ! remote="$(git ls-remote origin "refs/heads/$branch" | cut -f1)"; then
		echo "origin could not be asked for the head of $branch"
	elif [ "$remote" != "$sha" ]; then
		echo "${sha:0:7} is not the head of origin/$branch: push, then run the gate again"
	fi
}

# The report's first line, less its label: the test time and the counts. The last one, should the log hold two.
description="$(sed -n 's/^test time: //p' "$log" | tail -1)"
state=success
if [ -z "$description" ]; then
	description="no test ran: the build or the simulator's boot failed"
	[ "$status" -ne 0 ] || status=1 # never green without a report
fi
[ "$status" -eq 0 ] || state=failure

reason="$(why_not)"
if [ -n "$reason" ]; then
	echo "mac-gate: not posted: $reason"
elif gh api --silent -X POST "repos/{owner}/{repo}/statuses/$sha" \
	-f "state=$state" -f "context=$context" -f "description=$description"; then
	echo "mac-gate: posted $state on ${sha:0:7}: $description"
else
	echo "mac-gate: error: GitHub did not take the result, so the pull request does not show it" >&2
	[ "$status" -ne 0 ] || status=1
fi
exit "$status"
