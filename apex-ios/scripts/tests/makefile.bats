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

# Whether the dry run in $output waits as the target $1, on a line before the first one that holds the text $2: first
# for another checkout's gate turn (scripts/gate-turn.sh wait; Ben, 2026-12-04, issue 302), then for a simulator test
# run that holds the Mac (scripts/mac-turn.sh wait).
waits_before() {
  local checkout waits work
  checkout="$(basename "$(cd "$APEX_IOS/.." && pwd -P)")"
  waits="$(grep -nF "scripts/gate-turn.sh wait '$1 in $checkout' && scripts/mac-turn.sh wait '$1 in $checkout'" <<<"$output" |
    head -1 | cut -d: -f1)"
  work="$(grep -n -- "$2" <<<"$output" | head -1 | cut -d: -f1)"
  [ -n "$waits" ] && [ -n "$work" ] && [ "$waits" -lt "$work" ] || { echo "$1 before $2: $output"; false; }
}

# Issue 180 (Ben, option 1): every xcodebuild outside a simulator test run waits for the run that holds the Mac
# (scripts/mac-turn.sh wait), before it starts. Run and frames build through `build`.
@test "build, fast, the unused-code scan and device wait for a simulator test run before xcodebuild" {
  for target in build fast unused-run device; do
    DEVICE=phone run make -n -C "$APEX_IOS" "$target"
    [ "$status" -eq 0 ]
    waits_before "$target" 'xcodebuild '
  done
}

# Issue 202 (Ben, 2026-12-02: "Yes, make setup wait"): a new checkout set up beside a gate made its tests slower on
# a Mac that read calm. Setup waits as a build does, before its two heavy parts: creating the simulator, and generating.
@test "setup waits for a simulator test run before it creates the simulator and before it generates" {
  run make -n -C "$APEX_IOS" setup
  [ "$status" -eq 0 ]
  waits_before setup 'xcrun simctl create '
  waits_before setup 'swift scripts/generate-tokens.swift'
}

# Issue 202: what else is heavy and ran at once. A cold boot is the heaviest thing a checkout does; the mocks run
# Chrome for every state.
@test "generate, boot and the mock renderer wait for a simulator test run before their work" {
  run make -n -C "$APEX_IOS" generate
  [ "$status" -eq 0 ]
  waits_before generate 'swift scripts/generate-tokens.swift'
  run make -n -C "$APEX_IOS" boot
  [ "$status" -eq 0 ]
  waits_before boot 'simctl bootstatus'
  run make -n -C "$APEX_IOS" mocks
  [ "$status" -eq 0 ]
  waits_before mocks 'scripts/render-mocks.py'
  run make -n -C "$APEX_IOS" design-import ZIP=export.zip
  [ "$status" -eq 0 ]
  waits_before mocks 'scripts/render-mocks.py'
}

# Issue 302 (Ben, 2026-12-04: "If it ends the lock leaks."): every target that builds, tests, renders or drives a
# simulator waits for another checkout's gate turn before its work. Run and frames build and boot through build and
# boot; check-fast-scheme and ci-checks generate first; design-import renders through mocks.
@test "every target that loads the Mac waits for another checkout's gate turn before its work" {
  checkout="$(basename "$(cd "$APEX_IOS/.." && pwd -P)")"
  for target in build fast unused-run unused device run frames check-fast-scheme ci-checks testflight-archive; do
    DEVICE=phone run make -n -C "$APEX_IOS" "$target" STATE=home.workoutDay
    [ "$status" -eq 0 ]
    first_wait="$(grep -n "scripts/gate-turn.sh wait '" <<<"$output" | head -1 | cut -d: -f1)"
    first_work="$(grep -nE 'xcodebuild |swift scripts/generate-tokens.swift' <<<"$output" | head -1 | cut -d: -f1)"
    [ -n "$first_wait" ] && [ "$first_wait" -lt "$first_work" ] || { echo "$target: $output"; false; }
  done
}

# The simulator test runs wait in their script, before they take the Mac (scripts/tests/sim-tests.bats).
@test "the simulator test runs' script waits for another checkout's gate turn" {
  grep -q 'scripts/gate-turn.sh wait ' "$APEX_IOS/scripts/sim-tests.sh"
}

# A run waiting in its `generate` would not be in the queue: when the run before it ended, a build that had waited
# too would start beside it, and its time waited for a turn would read nothing (the review of pull request 229).
@test "a simulator test run's own target waits nowhere before its script, which takes its place in the queue" {
  for target in affected gate-tests steady snapshots-record; do
    run make -n -C "$APEX_IOS" "$target" ONLY=ApexUITests/AppJourneyTests
    [ "$status" -eq 0 ]
    [[ "$output" == *"swift scripts/generate-tokens.swift"*" scripts/sim-tests.sh "* ]] || false
    [[ "$output" != *"mac-turn.sh wait"* ]] || { echo "$target: $output"; false; }
    # Another checkout's gate turn is still waited for before generating (issue 302).
    [[ "$output" == *"scripts/gate-turn.sh wait 'generate in "*"swift scripts/generate-tokens.swift"* ]] || false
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

# The real APEX (segment 17, Ben's install pick A, 2026-12-08): `make device-release` is `make device` built in
# Release, which Signing.xcconfig makes APEX. It installs and launches the Release product, and opens no state: a
# Release build ignores every launch flag.
@test "device-release builds, installs and launches the Release build, in no state" {
  checkout="$(cd "$APEX_IOS" && pwd -P)"
  DEVICE=phone run make -n -C "$APEX_IOS" device-release STATE=home.workoutDay
  [ "$status" -eq 0 ]
  [[ "$output" == *"xcodebuild "*" build -project Apex.xcodeproj -scheme Apex -configuration Release "* ]] || false
  [[ "$output" == *"device install app --device \"\$device\" '$checkout/.build/DerivedData/Build/Products/Release-iphoneos/Apex.app'"* ]] || false
  [[ "$output" == *"-- \"\$(plutil -extract CFBundleIdentifier raw '$checkout/.build/DerivedData/Build/Products/Release-iphoneos/Apex.app/Info.plist')\""* ]] || false
  [[ "$output" != *"-State"* ]] || false
  [[ "$output" != *"Debug-iphoneos"* ]] || false
  waits_before device 'xcodebuild '
}

@test "device still builds APEX Dev, the Debug build" {
  DEVICE=phone run make -n -C "$APEX_IOS" device
  [ "$status" -eq 0 ]
  [[ "$output" == *" -configuration Debug "* ]] || false
  [[ "$output" != *"Release-iphoneos"* ]] || false
}

# The iOS TestFlight workflow archives through this target: the configuration it names (Debug is APEX Dev, Release is
# APEX), into this checkout's build folder, through the script that checks and uploads the archive.
@test "testflight-archive hands the configuration and this checkout's build to the archive script" {
  checkout="$(cd "$APEX_IOS" && pwd -P)"
  run make -n -C "$APEX_IOS" testflight-archive CONFIG=Release
  [ "$status" -eq 0 ]
  [[ "$output" == *"CONFIG='Release' PROJECT='Apex.xcodeproj' DERIVED='$checkout/.build/DerivedData' "*"scripts/testflight/archive.sh"* ]] || false
  waits_before testflight-archive 'scripts/testflight/archive.sh'
}
