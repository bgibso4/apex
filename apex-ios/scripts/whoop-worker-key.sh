#!/bin/bash
# Puts the Worker's key into the BUILT app's Info.plist (WhoopWorkerKey), read from this Mac's login Keychain at
# build time (Ben, 2026-12-08). The key is never in the repo, never printed and never logged: it goes from the
# Keychain to the built plist and nowhere else. Run by the Apex target's "WHOOP Worker key" build phase
# (project.yml); Xcode signs the app after it.
#
# Add the key once on this Mac (it asks for the value):
#   security add-generic-password -s apex-health-worker-key -a apex -w
#
# Without it, or on CI, the app builds and runs with WHOOP shown as unavailable in Settings.
set -euo pipefail

plist="${TARGET_BUILD_DIR}/${INFOPLIST_PATH}"

if [[ "${CI:-}" == "true" ]]; then
  exit 0
fi

# 2>/dev/null: the "could not be found" message says nothing more than the line below.
if ! key="$(security find-generic-password -s apex-health-worker-key -a apex -w 2>/dev/null)" || [[ -z "$key" ]]; then
  # A key removed since the last build leaves none behind in a plist an incremental build did not remake.
  plutil -remove WhoopWorkerKey "$plist" >/dev/null 2>&1 || true
  echo "warning: no WHOOP Worker key in this Mac's Keychain, so WHOOP shows as unavailable. Add it once with: security add-generic-password -s apex-health-worker-key -a apex -w"
  exit 0
fi

# The value is on plutil's command line for an instant (visible to this user's `ps`), and printed nowhere.
plutil -replace WhoopWorkerKey -string "$key" "$plist"
