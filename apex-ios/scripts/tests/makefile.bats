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
