#!/usr/bin/env bats

# Tests for the Makefile's recipes, read from a dry run (`make -n`): nothing is built. Every `[[ ]]` below ends in
# `|| false`: on macOS's bash 3.2 a failing `[[ ]]` that is not a test's last command does not fail the test.
APEX_IOS="$BATS_TEST_DIRNAME/../.."

# Issue 104: Periphery's own build folder is shared by every checkout of the project on one Mac.
@test "the unused-code scan builds into this checkout and reads that index alone" {
  checkout="$(cd "$APEX_IOS" && pwd -P)"
  run make -n -C "$APEX_IOS" unused-run
  [ "$status" -eq 0 ]
  [[ "$output" == *" -derivedDataPath $checkout/.build/unused/DerivedData "* ]] || false
  [[ "$output" == *"periphery scan --skip-build --index-store-path $checkout/.build/unused/DerivedData/Index.noindex/DataStore"* ]] || false
}

# Issue 180 (Ben, option 1): every xcodebuild outside a simulator test run waits for the run that holds the Mac
# (scripts/mac-turn.sh wait), before it starts. Run and frames build through `build`.
@test "build, fast, the unused-code scan and device wait for a simulator test run before xcodebuild" {
  checkout="$(basename "$(cd "$APEX_IOS/.." && pwd -P)")"
  for target in build fast unused-run device; do
    DEVICE=phone run make -n -C "$APEX_IOS" "$target"
    [ "$status" -eq 0 ]
    waits="$(grep -n "^scripts/mac-turn.sh wait '$target in $checkout'\$" <<<"$output" | cut -d: -f1)"
    builds="$(grep -n 'xcodebuild ' <<<"$output" | head -1 | cut -d: -f1)"
    [ -n "$waits" ] && [ -n "$builds" ] && [ "$waits" -lt "$builds" ] || { echo "$target: $output"; false; }
  done
}

# Issue 107: the gate's result is posted by the gate alone, so `make gate` must go through the script that posts it,
# and hand it nothing: the script runs `gate-tests` through a make of its own (scripts/tests/mac-gate.bats).
@test "the gate goes through the script that posts its result, and gate-tests is every simulator test" {
  run make -n -C "$APEX_IOS" gate
  [ "$status" -eq 0 ]
  [ "$output" = "scripts/mac-gate.sh" ]
  run make -n -C "$APEX_IOS" gate-tests
  [ "$status" -eq 0 ]
  [[ "$output" == *" SIM_DEST='platform=iOS Simulator,name="*" scripts/sim-tests.sh gate" ]] || false
}

@test "steady hands the test and the number of runs to the test script" {
  run make -n -C "$APEX_IOS" steady ONLY=ApexUITests/AppJourneyTests RUNS=3
  [ "$status" -eq 0 ]
  [[ "$output" == *"ONLY='ApexUITests/AppJourneyTests' "*" RUNS='3' "*" scripts/sim-tests.sh steady"* ]] || false
}

# Issue 107: CI runs no simulator test, so this build is all that shows the app and its simulator tests compile from
# a fresh copy. It is the build the unused-code scan reads.
@test "ci-checks builds the app and its simulator tests for the simulator, unsigned" {
  run make -n -C "$APEX_IOS" ci-checks
  [ "$status" -eq 0 ]
  [[ "$output" == *"xcodebuild "*" build-for-testing "*" -scheme Apex "*"-destination 'platform=iOS Simulator,"*" CODE_SIGNING_ALLOWED=NO "* ]] || false
  [[ "$output" != *"simctl boot"* ]] || false
  [[ "$output" != *"sim-tests.sh"* ]] || false
}

# APEX Dev (2026-12-01): a Debug build has its own bundle id, set in Signing.xcconfig alone. Install and launch read
# it from the app they install, so no recipe names it.
@test "run, device and frames launch the bundle id of the app they install" {
  checkout="$(cd "$APEX_IOS" && pwd -P)"
  ! grep -n 'com\.cadre\.apex' "$APEX_IOS/Makefile"
  run make -n -C "$APEX_IOS" run
  [ "$status" -eq 0 ]
  [[ "$output" == *"simctl launch --terminate-running-process "*" \"\$(plutil -extract CFBundleIdentifier raw '$checkout/.build/DerivedData/Build/Products/Debug-iphonesimulator/Apex.app/Info.plist')\""* ]] || false
  DEVICE=phone run make -n -C "$APEX_IOS" device
  [ "$status" -eq 0 ]
  [[ "$output" == *"process launch --terminate-existing --device \"\$device\" -- \"\$(plutil -extract CFBundleIdentifier raw '$checkout/.build/DerivedData/Build/Products/Debug-iphoneos/Apex.app/Info.plist')\""* ]] || false
  run make -n -C "$APEX_IOS" frames STATE=home.workoutDay
  [ "$status" -eq 0 ]
  [[ "$output" == *"BUNDLE_ID=\"\$(plutil -extract CFBundleIdentifier raw '$checkout/.build/DerivedData/Build/Products/Debug-iphonesimulator/Apex.app/Info.plist')\" scripts/frames.sh"* ]] || false
}
