#!/usr/bin/env bats
bats_require_minimum_version 1.5.0
# scripts/whoop-worker-key.sh, the app's build phase: the WHOOP Worker key from a file a TestFlight upload names
# (WHOOP_WORKER_KEY_PATH), into the built plist only. The Keychain path is not run here: it would read this Mac's
# real Keychain. Every `[[ ]]` ends in `|| false`: on macOS's bash 3.2 a failing `[[ ]]` that is not a test's last
# command does not fail the test.

SCRIPT="$BATS_TEST_DIRNAME/../whoop-worker-key.sh"

setup() {
  export TARGET_BUILD_DIR="$BATS_TEST_TMPDIR" INFOPLIST_PATH=Info.plist
  plutil -create xml1 "$BATS_TEST_TMPDIR/Info.plist"
  printf 'WHOOPSECRET\n' >"$BATS_TEST_TMPDIR/key"
}

key_in_plist() { plutil -extract WhoopWorkerKey raw -o - "$BATS_TEST_TMPDIR/Info.plist"; }

@test "a named key file puts its key in the built plist, on CI too, and prints nothing of it" {
  CI=true WHOOP_WORKER_KEY_PATH="$BATS_TEST_TMPDIR/key" run -0 "$SCRIPT"
  [[ "$output" != *WHOOPSECRET* ]] || false
  [ "$(key_in_plist)" = WHOOPSECRET ]
}

@test "a named key file that is missing or empty fails the build" {
  WHOOP_WORKER_KEY_PATH="$BATS_TEST_TMPDIR/none" run -1 "$SCRIPT"
  [[ "$output" == *"WHOOP_WORKER_KEY_PATH names no file, or an empty one"* ]] || false
  : >"$BATS_TEST_TMPDIR/empty"
  WHOOP_WORKER_KEY_PATH="$BATS_TEST_TMPDIR/empty" run -1 "$SCRIPT"
  run ! key_in_plist
}

@test "CI with no key file builds without the key" {
  CI=true run -0 env -u WHOOP_WORKER_KEY_PATH "$SCRIPT"
  run ! key_in_plist
}
