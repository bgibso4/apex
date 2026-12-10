#!/bin/bash
# Puts the Worker's key into the BUILT app's Info.plist (WhoopWorkerKey), read from this Mac's login Keychain at
# build time (Ben, 2026-12-08). The key is never in the repo, never printed and never logged: it goes from the
# Keychain to the built plist and nowhere else. Run by the Apex target's "WHOOP Worker key" build phase
# (project.yml); Xcode signs the app after it.
#
# Add the key once on this Mac (it asks for the value):
#   security add-generic-password -s apex-health-worker-key -a apex -w
#
# A TestFlight upload (scripts/testflight/archive.sh) names a file holding the key instead, in WHOOP_WORKER_KEY_PATH:
# CI has no Keychain of Ben's. A named file that is missing or empty fails the build.
#
# Without either, or on CI, the app builds and runs with WHOOP shown as unavailable in Settings.
set -euo pipefail

plist="${TARGET_BUILD_DIR}/${INFOPLIST_PATH}"

if [[ -n "${WHOOP_WORKER_KEY_PATH:-}" ]]; then
  # 2>/dev/null: a missing file is said below, without the shell's own words.
  key="$(cat "$WHOOP_WORKER_KEY_PATH" 2>/dev/null)" || key=""
  if [[ -z "$key" ]]; then
    echo "error: WHOOP_WORKER_KEY_PATH names no file, or an empty one" >&2
    exit 1
  fi
elif [[ "${CI:-}" == "true" ]]; then
  exit 0
# 2>/dev/null: the "could not be found" message says nothing more than the line below.
elif ! key="$(security find-generic-password -s apex-health-worker-key -a apex -w 2>/dev/null)" || [[ -z "$key" ]]; then
  # A key removed since the last build leaves none behind in a plist an incremental build did not remake.
  plutil -remove WhoopWorkerKey "$plist" >/dev/null 2>&1 || true
  echo "warning: no WHOOP Worker key in this Mac's Keychain, so WHOOP shows as unavailable. Add it once with: security add-generic-password -s apex-health-worker-key -a apex -w"
  exit 0
fi

# The value is on plutil's command line for an instant (visible to this user's `ps`), and printed nowhere.
plutil -replace WhoopWorkerKey -string "$key" "$plist"
