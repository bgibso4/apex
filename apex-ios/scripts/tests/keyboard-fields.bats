#!/usr/bin/env bats

# Every keyboard has the shared bar's Done and keeps its field clear of it (APEX README, "Forms and editing" ›
# Keyboard). On Ben's phone, 2026-12-03, Log a run drew a bar of its own, outside its sheet's navigation container,
# and showed no Done, and SwiftUI's keyboard toolbar drew floating glass capsules ("weird bubbles"): so a field is
# marked for the shared keyboard (`keyboardClearField`, inside a `keyboardForm`), whose bar is our own
# (DesignSystem/KeyboardBar.swift), and nothing uses SwiftUI's keyboard toolbar.
SCREENS="$BATS_TEST_DIRNAME/../../Packages/ApexKit/Sources/Screens"

@test "every file that makes a text field marks it for the shared keyboard" {
  missing=$(grep -rlE '\b(TextField|TextEditor|SecureField)\(' "$SCREENS" | xargs grep -L 'keyboardClearField' || true)
  echo "a field not marked keyboardClearField: $missing"
  [ -z "$missing" ]
}

@test "nothing uses SwiftUI's keyboard toolbar" {
  own=$(grep -rlE 'placement: *\.keyboard' "$SCREENS" || true)
  echo "SwiftUI's keyboard toolbar: $own"
  [ -z "$own" ]
}
