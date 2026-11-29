#!/usr/bin/env bash
# PreToolUse (Bash): a commit status is posted only by the gate.
# The simulator tests' result reaches a pull request as the commit status `mac-gate`, posted by `make gate`
# (scripts/mac-gate.sh), and a merge relies on it (issue 101). So an agent's shell may not post a commit status
# itself: this blocks every Bash command that names the endpoint, repos/<owner>/<repo>/statuses/<sha>, whether
# through gh, curl or anything else. Reading stays open: `gh pr checks`, and a commit's `statuses` and `status`
# (repos/<owner>/<repo>/commits/<sha>/statuses), do not match.
# It reads the command's text. That stops a shortcut; it does not stop a script file written to make the call.
set -euo pipefail
command -v jq >/dev/null || { echo "jq missing: brew install jq" >&2; exit 2; }
command="$(jq -r '.tool_input.command // empty')"
# Quotes, backslashes, line breaks and capitals cannot hide the path.
plain="$(tr -d '"'"'"'\\\n' <<<"$command" | tr '[:upper:]' '[:lower:]')"
if [[ "$plain" == *statuses/* ]]; then
	echo "Blocked: a commit status is posted only by the gate (make -C apex-ios gate), never by hand. To read one: gh pr checks, or gh api repos/<owner>/<repo>/commits/<sha>/statuses." >&2
	exit 2
fi
exit 0
