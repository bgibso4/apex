#!/usr/bin/env bash
# Archives APEX or APEX Dev and uploads it to App Store Connect for TestFlight (`make testflight-archive`, the iOS
# TestFlight workflow), after Filing Cabinet's. Reads ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH (the .p8 file),
# BUILD_NUMBER and WHOOP_WORKER_KEY_PATH (a file holding the WHOOP Worker key), and CONFIG (Debug is APEX Dev, Release
# is APEX: Signing.xcconfig), PROJECT, DERIVED and XCB_FLAGS (the Makefile passes them).
#
# The archive is signed by automatic signing with the one Apple Development certificate kept for CI (Ben, 2026-12-10:
# Filing Cabinet's ad-hoc archive is refused for APEX, whose iCloud entitlement needs a provisioning profile). The
# workflow puts that certificate in a keychain of its own (scripts/testflight/keychain.sh); the key lets Xcode make
# or fetch the development profiles. The export re-signs the app and its extension with the team's cloud-managed
# distribution certificate (the key must be Admin) and uploads. Neither registers an app ID: a new capability or
# extension needs one signing build from the Mac first (`make device`, `make device-release`). The workflow counts
# the development certificates before and after: a run that made one fails.
#
# The WHOOP key goes from its file into the built Info.plist through the app's own build phase
# (scripts/whoop-worker-key.sh), and is checked there without being shown: an upload never ships WHOOP unavailable.
#
# Prints the app, its version, its build and the archive path. xcodebuild's output goes to
# .build/testflight/{archive,export}.log (only its errors are shown), and both keys are passed by path, never read.
# APEX_XCODEBUILD and APEX_BEAUTIFY are seams for the bats tests.
set -euo pipefail
cd "$(dirname "$0")/../.."
root="$PWD"
xcodebuild="${APEX_XCODEBUILD:-xcodebuild}"
beautify="${APEX_BEAUTIFY:-xcbeautify --quieter}"
options="scripts/testflight/ExportOptions.plist"
out="$root/.build/testflight"
archive="$out/Apex.xcarchive"

fail() {
	echo "error: $*" >&2
	exit 2
}

missing=""
for name in ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_PATH BUILD_NUMBER WHOOP_WORKER_KEY_PATH CONFIG; do
	[ -n "${!name:-}" ] || missing="$missing $name"
done
[ -z "$missing" ] || fail "not set:$missing"
[ -f "$ASC_KEY_PATH" ] || fail "ASC_KEY_PATH names no file"
[ -s "$WHOOP_WORKER_KEY_PATH" ] || fail "WHOOP_WORKER_KEY_PATH names no file, or an empty one"
[[ "$BUILD_NUMBER" =~ ^[1-9][0-9]*$ ]] || fail "BUILD_NUMBER must be a positive whole number"
[ "$CONFIG" = Debug ] || [ "$CONFIG" = Release ] || fail "CONFIG must be Debug (APEX Dev) or Release (APEX)"

# Runs xcodebuild with its output in .build/testflight/<step>.log, showing only errors; on failure, the log's end.
run_xcodebuild() {
	local step="$1"
	shift
	local log="$out/$step.log"
	if ! "$xcodebuild" "$@" 2>&1 | tee "$log" | $beautify; then
		echo "error: $step failed. The end of $log:" >&2
		tail -40 "$log" >&2
		exit 1
	fi
}

rm -rf "$out"
mkdir -p "$out"

# The key's three flags, for the archive's profiles and the export's signing.
key_flags=(-allowProvisioningUpdates -authenticationKeyPath "$ASC_KEY_PATH" -authenticationKeyID "$ASC_KEY_ID"
	-authenticationKeyIssuerID "$ASC_ISSUER_ID")

# A Debug archive is APEX Dev as `make device` builds it, but for two settings: symbols in a dSYM, so TestFlight's
# crash reports can be read; and the app in one binary, not Xcode's debug dylib for previews. Its get-task-allow,
# which development signing always gives, goes at the export's distribution signing.
# shellcheck disable=SC2086 # XCB_FLAGS is a list of flags.
run_xcodebuild archive archive ${XCB_FLAGS:-} -project "$PROJECT" \
	-scheme Apex -configuration "$CONFIG" -destination 'generic/platform=iOS' -archivePath "$archive" \
	-derivedDataPath "$DERIVED" "${key_flags[@]}" CODE_SIGN_STYLE=Automatic CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
	DEBUG_INFORMATION_FORMAT=dwarf-with-dsym ENABLE_DEBUG_DYLIB=NO

app="$archive/Products/Applications/Apex.app"
plist="$app/Info.plist"
[ -d "$app" ] || { echo "error: the archive has no Apex.app" >&2; exit 1; }

# The key reached the app; its value is not shown.
[ -n "$(plutil -extract WhoopWorkerKey raw -o - "$plist" 2>/dev/null)" ] ||
	{ echo "error: the archived app has no WhoopWorkerKey: WHOOP would be unavailable" >&2; exit 1; }

run_xcodebuild export -exportArchive -archivePath "$archive" -exportPath "$out/export" -exportOptionsPlist "$options" \
	"${key_flags[@]}"

read_plist() { /usr/libexec/PlistBuddy -c "Print :$1" "$plist"; }
echo "App: $(read_plist CFBundleDisplayName) ($(read_plist CFBundleIdentifier))"
echo "Version: $(read_plist CFBundleShortVersionString)"
echo "Build: $(read_plist CFBundleVersion)"
echo "Archive: $archive"
