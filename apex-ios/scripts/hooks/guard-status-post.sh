#!/usr/bin/env bash
# PreToolUse (Bash): a commit status is posted only by the gate.
# The simulator tests' result reaches a pull request as the commit status `mac-gate`, posted by `make gate`
# (scripts/mac-gate.sh), and a merge relies on it (issue 101). The rule is in AGENTS.md: nothing else posts one.
# This hook blocks the plain way to break it: a Bash command whose text names the endpoint,
# repos/<owner>/<repo>/statuses/<sha>, through gh, curl or anything else. Reading stays open: `gh pr checks`, and a
# commit's `statuses` and `status` (repos/<owner>/<repo>/commits/<sha>/statuses), do not match.
# It is a speed bump, not a lock. It sees one command's text, in Claude Code's Bash tool: a path put together from
# variables, a script file that makes the call, and any other tool or agent all get past it. And it blocks harmless
# mentions of the path too (a commit message, a grep): put such text in a file.
set -euo pipefail
command -v jq >/dev/null || { echo "jq missing: brew install jq" >&2; exit 2; }
command="$(jq -r '.tool_input.command // empty')"
# Quotes, backslashes, line breaks and capitals cannot hide the path.
plain="$(tr -d '"'"'"'\\\n' <<<"$command" | tr '[:upper:]' '[:lower:]')"
if [[ "$plain" == *statuses/* ]]; then
	echo "Blocked: a commit status is posted only by the gate (make -C apex-ios gate), never by hand. To read one: gh pr checks, or gh api repos/<owner>/<repo>/commits/<sha>/statuses. To write about the path (a commit message, a comment), put the text in a file: -F, --body-file." >&2
	exit 2
fi
exit 0
