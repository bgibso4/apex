#!/usr/bin/env bash
# Archives APEX or APEX Dev and uploads it to App Store Connect for TestFlight (`make testflight-archive`, the iOS
# TestFlight workflow), after Filing Cabinet's. Reads ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH (the .p8 file),
# BUILD_NUMBER and WHOOP_WORKER_KEY_PATH (a file holding the WHOOP Worker key), and CONFIG (Debug is APEX Dev, Release
# is APEX: Signing.xcconfig), PROJECT, DERIVED and XCB_FLAGS (the Makefile passes them).
#
# The archive is ad-hoc signed and gets no key, so it can't reach Apple and never creates a certificate. The export
# signs the app and its extension with the team's cloud-managed distribution certificate (the key must be Admin) and
# uploads. A new capability or extension needs one automatic-signing build first (`make device`, `make
# device-release`): the export won't register app IDs.
#
# The WHOOP key goes from its file into the built Info.plist through the app's own build phase
# (scripts/whoop-worker-key.sh), and is checked there without being shown: an upload never ships WHOOP unavailable.
#
# Prints the app, its version, its build and the archive path. xcodebuild's output goes to
# .build/testflight/{archive,export}.log (only its errors are shown), and both keys are passed by path, never read.
# APEX_XCODEBUILD, APEX_CODESIGN and APEX_BEAUTIFY are seams for the bats tests.
set -euo pipefail
cd "$(dirname "$0")/../.."
root="$PWD"
xcodebuild="${APEX_XCODEBUILD:-xcodebuild}"
codesign="${APEX_CODESIGN:-codesign}"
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

# A Debug archive is APEX Dev as `make device` builds it, but for three settings: symbols in a dSYM, so TestFlight's
# crash reports can be read; the app in one binary, not Xcode's debug dylib for previews; and no get-task-allow,
# which an upload refuses.
# shellcheck disable=SC2086 # XCB_FLAGS is a list of flags.
run_xcodebuild archive archive ${XCB_FLAGS:-} -project "$PROJECT" \
	-scheme Apex -configuration "$CONFIG" -destination 'generic/platform=iOS' -archivePath "$archive" \
	-derivedDataPath "$DERIVED" CODE_SIGN_IDENTITY=- AD_HOC_CODE_SIGNING_ALLOWED=YES CODE_SIGN_STYLE=Automatic \
	CURRENT_PROJECT_VERSION="$BUILD_NUMBER" DEBUG_INFORMATION_FORMAT=dwarf-with-dsym ENABLE_DEBUG_DYLIB=NO \
	CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO

app="$archive/Products/Applications/Apex.app"
plist="$app/Info.plist"
[ -d "$app" ] || { echo "error: the archive has no Apex.app" >&2; exit 1; }

# Proof the archive used no certificate: every bundle in it is ad-hoc signed. codesign's answer is read whole before
# it is searched: grep leaving at the signature line closed the pipe on codesign's later lines, which killed it.
while IFS= read -r bundle; do
	signature="$("$codesign" -dv "$bundle" 2>&1)" || true
	grep -qx 'Signature=adhoc' <<<"$signature" || {
		echo "error: ${bundle#"$archive/"} is not ad-hoc signed: the archive must not use a certificate" >&2
		echo "$signature" >&2
		exit 1
	}
done < <(find "$app" \( -name '*.app' -o -name '*.appex' \) -type d)

# The key reached the app; its value is not shown.
[ -n "$(plutil -extract WhoopWorkerKey raw -o - "$plist" 2>/dev/null)" ] ||
	{ echo "error: the archived app has no WhoopWorkerKey: WHOOP would be unavailable" >&2; exit 1; }

run_xcodebuild export -exportArchive -archivePath "$archive" -exportPath "$out/export" -exportOptionsPlist "$options" \
	-allowProvisioningUpdates -authenticationKeyPath "$ASC_KEY_PATH" \
	-authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID"

read_plist() { /usr/libexec/PlistBuddy -c "Print :$1" "$plist"; }
echo "App: $(read_plist CFBundleDisplayName) ($(read_plist CFBundleIdentifier))"
echo "Version: $(read_plist CFBundleShortVersionString)"
echo "Build: $(read_plist CFBundleVersion)"
echo "Archive: $archive"
