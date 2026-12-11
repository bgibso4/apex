#!/usr/bin/env bats
bats_require_minimum_version 1.5.0
# scripts/testflight/archive.sh: the env it needs, the signing it asks for, the WHOOP key's arrival and both keys
# kept out of sight. Every `[[ ]]` ends in `|| false`: on macOS's bash 3.2 a failing `[[ ]]` that is not a test's
# last command does not fail the test.

APEX_IOS="$BATS_TEST_DIRNAME/../../.."

setup() {
  export TMPDIR="$BATS_TEST_TMPDIR"
  FIX="$BATS_TEST_TMPDIR/apex-ios"
  mkdir -p "$FIX/scripts/testflight" "$FIX/bin"
  cp "$APEX_IOS/scripts/testflight/archive.sh" "$APEX_IOS/scripts/testflight/ExportOptions.plist" \
    "$FIX/scripts/testflight/"
  cd "$FIX"

  # Stub xcodebuild: echoes its arguments (so a key in them would show) and makes the archive's bundles, with the
  # WHOOP key from the file its env names, as the app's build phase does (unless STUB_NO_WHOOP).
  cat >"$FIX/bin/xcodebuild" <<'STUB'
#!/usr/bin/env bash
echo "xcodebuild $*"
args=("$@")
for i in "${!args[@]}"; do
  if [ "${args[$i]}" = -archivePath ] && [ "${args[0]}" = archive ]; then
    app="${args[$((i + 1))]}/Products/Applications/Apex.app"
    mkdir -p "$app/PlugIns/ApexWidgets.appex"
    plist="$app/Info.plist"
    plutil -create xml1 "$plist"
    plutil -insert CFBundleDisplayName -string "APEX Dev" "$plist"
    plutil -insert CFBundleIdentifier -string com.cadre.apex.dev "$plist"
    plutil -insert CFBundleShortVersionString -string 0.1.0 "$plist"
    plutil -insert CFBundleVersion -string "$BUILD_NUMBER" "$plist"
    [ -n "${STUB_NO_WHOOP:-}" ] || plutil -insert WhoopWorkerKey -string "$(cat "$WHOOP_WORKER_KEY_PATH")" "$plist"
  fi
done
exit "${STUB_STATUS:-0}"
STUB
  chmod +x "$FIX/bin/xcodebuild"
  export APEX_XCODEBUILD="$FIX/bin/xcodebuild" APEX_BEAUTIFY=cat
  export DERIVED="$FIX/.build/DerivedData" PROJECT=Apex.xcodeproj XCB_FLAGS="" CONFIG=Debug

  printf -- '-----BEGIN PRIVATE KEY-----\nTHEKEYCONTENTS\n-----END PRIVATE KEY-----\n' >"$BATS_TEST_TMPDIR/AuthKey.p8"
  printf 'WHOOPSECRET' >"$BATS_TEST_TMPDIR/whoop-key"
  export ASC_KEY_ID=KEYID12345 ASC_ISSUER_ID=issuer-0000 ASC_KEY_PATH="$BATS_TEST_TMPDIR/AuthKey.p8" BUILD_NUMBER=7
  export WHOOP_WORKER_KEY_PATH="$BATS_TEST_TMPDIR/whoop-key"
}

@test "refuses without the keys' env" {
  for name in ASC_KEY_ID WHOOP_WORKER_KEY_PATH CONFIG; do
    run -2 env -u "$name" scripts/testflight/archive.sh
    [[ "$output" == *"not set: $name"* ]] || false
  done
  [ ! -d .build/testflight ]
}

@test "refuses a missing key file, an empty WHOOP key, a build number that isn't a number or another configuration" {
  ASC_KEY_PATH="$BATS_TEST_TMPDIR/nope.p8" run -2 scripts/testflight/archive.sh
  [[ "$output" == *"ASC_KEY_PATH"* ]] || false
  : >"$BATS_TEST_TMPDIR/empty"
  WHOOP_WORKER_KEY_PATH="$BATS_TEST_TMPDIR/empty" run -2 scripts/testflight/archive.sh
  [[ "$output" == *"WHOOP_WORKER_KEY_PATH"* ]] || false
  BUILD_NUMBER=7a run -2 scripts/testflight/archive.sh
  [[ "$output" == *"BUILD_NUMBER"* ]] || false
  CONFIG=Profile run -2 scripts/testflight/archive.sh
  [[ "$output" == *"CONFIG must be Debug"* ]] || false
  [ ! -d .build/testflight ]
}

@test "archives with automatic signing and the key's profiles, then exports and uploads with the key" {
  APEX_BEAUTIFY="sed -n /error/p" run -0 scripts/testflight/archive.sh
  key="-allowProvisioningUpdates -authenticationKeyPath $ASC_KEY_PATH -authenticationKeyID KEYID12345 -authenticationKeyIssuerID issuer-0000"
  archive_call="$(grep '^xcodebuild archive ' .build/testflight/archive.log)"
  [[ "$archive_call" == *"-scheme Apex -configuration Debug "* ]] || false
  [[ "$archive_call" == *"$key CODE_SIGN_STYLE=Automatic CURRENT_PROJECT_VERSION=7 "* ]] || false
  [[ "$archive_call" == *"DEBUG_INFORMATION_FORMAT=dwarf-with-dsym ENABLE_DEBUG_DYLIB=NO"* ]] || false
  [[ "$archive_call" != *"CODE_SIGN_IDENTITY"* ]] || false # automatic signing picks the Apple Development one
  export_call="$(grep '^xcodebuild -exportArchive ' .build/testflight/export.log)"
  [[ "$export_call" == *"-exportOptionsPlist scripts/testflight/ExportOptions.plist $key"* ]] || false
  [ "$output" = "$(printf 'App: APEX Dev (com.cadre.apex.dev)\nVersion: 0.1.0\nBuild: 7\nArchive: %s/.build/testflight/Apex.xcarchive' "$PWD")" ]
}

@test "the real APEX is the Release archive" {
  CONFIG=Release run -0 scripts/testflight/archive.sh
  [[ "$(grep '^xcodebuild archive ' .build/testflight/archive.log)" == *"-configuration Release "* ]] || false
}

@test "stops before the upload when the WHOOP key didn't reach the app" {
  STUB_NO_WHOOP=1 run -1 scripts/testflight/archive.sh
  [[ "$output" == *"no WhoopWorkerKey"* ]] || false
  [ ! -f .build/testflight/export.log ]
}

@test "a failing xcodebuild fails the script and shows the log's end" {
  STUB_STATUS=65 run -1 scripts/testflight/archive.sh
  [[ "$output" == *"archive failed"* ]] || false
  [[ "$output" == *"xcodebuild archive "* ]] || false
}

@test "never prints either key" {
  APEX_BEAUTIFY=cat run -0 scripts/testflight/archive.sh
  [[ "$output" == *"xcodebuild archive "* ]] || false # the stub's echo of its arguments got through
  [[ "$output" != *THEKEYCONTENTS* && "$output" != *"PRIVATE KEY"* && "$output" != *WHOOPSECRET* ]] || false
  ! grep -rq 'THEKEYCONTENTS\|WHOOPSECRET' .build/testflight/*.log
}

@test "the export signs for the team Signing.xcconfig names" {
  team="$(/usr/libexec/PlistBuddy -c 'Print :teamID' "$APEX_IOS/scripts/testflight/ExportOptions.plist")"
  grep -qx "DEVELOPMENT_TEAM = $team" "$APEX_IOS/Signing.xcconfig"
}
