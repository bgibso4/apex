#!/usr/bin/env bash
# The iOS TestFlight workflow's plan (/.github/workflows/ios-testflight.yml), after Filing Cabinet's: prints true
# (upload) or false (skip), with the reason on stderr.
#   plan.sh <event> <sha> <ref>
# workflow_run (the iOS workflow passed on a push to main): APEX Dev. Skips only when nothing but docs and Markdown
#   changed under the iOS paths since the commit of the last APEX Dev upload (the last run of this workflow started
#   by workflow_run whose upload job succeeded; its run-name carries the sha). No earlier upload, or one that can't
#   be found: upload.
# workflow_dispatch: APEX, on Ben's ask. Only main, and only once the iOS workflow has passed on a push for the
#   newest commit on main that touched the iOS paths (exit 2 otherwise): a merge of the React Native side starts no
#   iOS run, so main's head itself may have none.
# Reads GITHUB_REPOSITORY; calls the GitHub API through gh (GH_TOKEN, actions: read). APEX_GH is a seam for the tests.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
gh="${APEX_GH:-gh}"
event="$1" sha="$2" ref="$3"
repo="$GITHUB_REPOSITORY"

# What starts the iOS workflow: its `paths` in /.github/workflows/ios.yml, which plan.bats holds to this list.
ios_paths=(apex-ios .claude/settings.json .github/workflows/ios.yml .github/workflows/ios-testflight.yml
	.github/actions/xcode-setup)

say() { echo "$*" >&2; }

if [ "$event" = workflow_dispatch ]; then
	[ "$ref" = refs/heads/main ] || { say "error: TestFlight uploads only main; this run is on $ref."; exit 2; }
	ios="$(git log -1 --first-parent --format=%H "$sha" -- "${ios_paths[@]}")"
	[ -n "$ios" ] || { say "error: no commit on main touches the iOS app."; exit 2; }
	green="$("$gh" api "repos/$repo/actions/workflows/ios.yml/runs?head_sha=$ios&event=push&status=success&per_page=1" \
		--jq '.total_count')" || green=0
	[ "${green:-0}" -gt 0 ] || { say "error: the iOS workflow hasn't passed for $ios on main; wait for it, then run this again."; exit 2; }
	say "The iOS workflow passed for $ios: upload APEX."
	echo true
	exit 0
fi
[ "$event" = workflow_run ] || { say "error: unexpected event $event"; exit 2; }

# The sha of the last APEX Dev upload, or nothing.
last_upload() {
	local runs id title
	runs="$("$gh" api "repos/$repo/actions/workflows/ios-testflight.yml/runs?branch=main&event=workflow_run&status=success&per_page=50" \
		--jq '.workflow_runs[] | "\(.id) \(.display_title)"')" || { say "warning: couldn't list earlier TestFlight runs."; return 0; }
	while read -r id title; do
		[ -n "$id" ] || continue
		[ "$("$gh" api "repos/$repo/actions/runs/$id/jobs" --jq '.jobs[] | select(.name == "upload") | .conclusion' \
			2>/dev/null)" = success ] || continue
		grep -oE '[0-9a-f]{40}' <<<"$title" | head -1
		return 0
	done <<<"$runs"
}

# Whether every change between $1 and $2 under the iOS paths is docs or Markdown.
docs_only() {
	local file
	while IFS= read -r file; do
		case "$file" in
		apex-ios/docs/* | *.md) ;;
		*) return 1 ;;
		esac
	done < <(git diff --name-only "$1" "$2" -- "${ios_paths[@]}")
}

base="$(last_upload)"
if [ -z "$base" ]; then
	say "No earlier APEX Dev upload found: upload."
	echo true
elif ! git cat-file -e "$base^{commit}" 2>/dev/null; then
	say "The last upload ($base) isn't in this history: upload."
	echo true
elif docs_only "$base" "$sha"; then
	say "Only docs and Markdown changed since the last upload ($base): no upload."
	echo false
else
	say "The app changed since the last upload ($base): upload APEX Dev."
	echo true
fi
