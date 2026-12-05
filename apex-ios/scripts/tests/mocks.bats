#!/usr/bin/env bats

# scripts/render-mocks.py: a designed state's demo page to its reference image, through headless Google Chrome.
# These tests run only on a branch that changed the renderer: all but two launch Chrome (the 17 there were on
# 2026-11-30 took about 20 s on Ben's Mac), and nothing else can change what the renderer does. A branch
# that did not touch it skips them, and so does `main`. When the branch's changes cannot be told, they run.
# Every `[[ ]]` below ends in `|| false`: on macOS's bash 3.2 a failing `[[ ]]` that is not a test's last command
# does not fail the test.
SCRIPTS="$BATS_TEST_DIRNAME/.."
# The renderer, its page, its fixtures and these tests, as paths from apex-ios/.
RENDERER='^scripts/(render-mocks\.py|mock-frame\.html|tests/mocks\.bats|tests/fixtures/mock/)'

setup() {
  cd "$BATS_TEST_TMPDIR"
  renderer_changed || skip "this branch did not change the mock renderer"
}

# Whether the branch changed the renderer: a commit since it left origin/main, a change not yet committed, or a new
# file (scripts/affected-tests.sh --changed, asked from inside the checkout: a test's own folder is outside it).
renderer_changed() {
  local changed
  changed="$(cd "$SCRIPTS" && ./affected-tests.sh --changed 2>/dev/null)" || return 0
  grep -qE "$RENDERER" <<<"$changed"
}

# render_mocks NAME…: renders the fixture states named into out/, in the test folder.
render_mocks() { run python3 -I "$SCRIPTS/render-mocks.py" "$SCRIPTS/tests/fixtures/mock/states.json" out "$@"; }

@test "mocks writes a 1170 x 2532 image for a state" {
  render_mocks fixture.grey
  [ "$status" -eq 0 ]
  [ "$output" = "wrote out/fixture.grey.png" ]
  [ "$(sips -g pixelWidth -g pixelHeight out/fixture.grey.png | awk '/pixel/ { print $2 }' | xargs)" = "1170 2532" ]
}

@test "a switch click reaches a different state" {
  render_mocks fixture.grey fixture.blue
  [ "$status" -eq 0 ]
  run cmp -s out/fixture.grey.png out/fixture.blue.png
  [ "$status" -eq 1 ]
}

@test "rendering twice gives the same bytes" {
  render_mocks fixture.grey
  cp out/fixture.grey.png first.png
  render_mocks fixture.grey
  cmp out/fixture.grey.png first.png
}

@test "a state drawn only as the export's picture is kept, not rendered" {
  mkdir out
  printf picture >out/fixture.picture.png
  render_mocks fixture.picture
  [ "$status" -eq 0 ]
  [ "$output" = "kept out/fixture.picture.png: shots/fixture.png, a picture, not rendered" ]
  [ "$(cat out/fixture.picture.png)" = picture ]
}

@test "a picture state with no copy fails and names the picture" {
  render_mocks fixture.picture
  [ "$status" -eq 1 ]
  [ "$output" = "error: fixture.picture: no out/fixture.picture.png: copy shots/fixture.png there" ]
}

@test "a missing switch fails, names the state and keeps the old image" {
  mkdir out
  printf old >out/fixture.broken.png
  render_mocks fixture.broken
  [ "$status" -eq 1 ]
  [[ "$output" == "error: fixture.broken:"*Nope* ]] || false
  [ "$(cat out/fixture.broken.png)" = old ]
}

@test "a tap inside the screen reaches a different state, and the next tap goes on from there" {
  render_mocks fixture.opened fixture.green
  [ "$status" -eq 0 ]
  run cmp -s out/fixture.opened.png out/fixture.green.png
  [ "$status" -eq 1 ]
}

@test "the taps come after the clicks: the last colour set is the tap's" {
  render_mocks fixture.green fixture.blueThenGreen
  [ "$status" -eq 0 ]
  cmp out/fixture.green.png out/fixture.blueThenGreen.png
}

@test "an animation a tap starts is at its end in the picture" {
  render_mocks fixture.green fixture.slow
  [ "$status" -eq 0 ]
  cmp out/fixture.green.png out/fixture.slow.png
}

@test "a tap on a name that only a label has fails, names the state and the name, and keeps the old image" {
  mkdir out
  printf old >out/fixture.label.png
  render_mocks fixture.label
  [ "$status" -eq 1 ]
  [ "$output" = "error: fixture.label: the demo's screen has nothing to tap named Green" ]
  [ "$(cat out/fixture.label.png)" = old ]
}

@test "a tap on a name that two rows have fails and names it" {
  render_mocks fixture.twice
  [ "$status" -eq 1 ]
  [ "$output" = "error: fixture.twice: the demo's screen has more than one thing to tap named Twice" ]
  [ ! -e out/fixture.twice.png ]
}

@test "a tap on a name and a place (\"Twice #2\") lands on that one of them, counted from the top of the screen" {
  render_mocks fixture.grey fixture.maroon fixture.twiceFirst fixture.twiceSecond
  [ "$status" -eq 0 ]
  # The upper of the two turns the screen maroon, as the Maroon row does: #1 is the highest.
  cmp out/fixture.maroon.png out/fixture.twiceFirst.png
  run cmp -s out/fixture.grey.png out/fixture.twiceFirst.png
  [ "$status" -eq 1 ]
  run cmp -s out/fixture.twiceFirst.png out/fixture.twiceSecond.png
  [ "$status" -eq 1 ]
}

@test "a place past the last of that name fails and names it" {
  render_mocks fixture.twiceThird
  [ "$status" -eq 1 ]
  [ "$output" = "error: fixture.twiceThird: the demo's screen has nothing to tap named Twice #3" ]
}

@test "a tap skips a row of that name on a page beside the screen" {
  render_mocks fixture.grey fixture.once
  [ "$status" -eq 0 ]
  run cmp -s out/fixture.grey.png out/fixture.once.png
  [ "$status" -eq 1 ]
}

@test "a tap on a control that shows no text lands on it by what it draws" {
  render_mocks fixture.grey fixture.dots
  [ "$status" -eq 0 ]
  run cmp -s out/fixture.grey.png out/fixture.dots.png
  [ "$status" -eq 1 ]
}

@test "a tap on the filter's sliders lands on them by what they draw" {
  render_mocks fixture.dots fixture.filter
  [ "$status" -eq 0 ]
  run cmp -s out/fixture.dots.png out/fixture.filter.png
  [ "$status" -eq 1 ]
}

@test "a tap lands on a row whose word stands beside its icon, as a menu's row draws it" {
  render_mocks fixture.grey fixture.iconRow
  [ "$status" -eq 0 ]
  run cmp -s out/fixture.grey.png out/fixture.iconRow.png
  [ "$status" -eq 1 ]
}

@test "a tap lands on a row whose word stands beside its count, as All exercises' Archived row draws it" {
  render_mocks fixture.grey fixture.countRow
  [ "$status" -eq 0 ]
  run cmp -s out/fixture.grey.png out/fixture.countRow.png
  [ "$status" -eq 1 ]
}

@test "a drawing that answers no tap, and one that is not the drawing named, are not tapped" {
  mkdir out
  printf old >out/fixture.noDots.png
  render_mocks fixture.noDots
  [ "$status" -eq 1 ]
  [ "$output" = "error: fixture.noDots: the demo's screen has nothing to tap named •••" ]
  [ "$(cat out/fixture.noDots.png)" = old ]
}

@test "a tap on a drawing that two controls have fails and names it" {
  render_mocks fixture.twoDots
  [ "$status" -eq 1 ]
  [ "$output" = "error: fixture.twoDots: the demo's screen has more than one thing to tap named •••" ]
  [ ! -e out/fixture.twoDots.png ]
}

@test "a tap the page hands to the app around it is answered: the state it asks for is sent back" {
  render_mocks fixture.grey fixture.handedOver
  [ "$status" -eq 0 ]
  run cmp -s out/fixture.grey.png out/fixture.handedOver.png
  [ "$status" -eq 1 ]
}

@test "a tap waits for the page to finish loading: what answers it may arrive after the screen is drawn" {
  render_mocks fixture.late fixture.lateHandedOver
  [ "$status" -eq 0 ]
  run cmp -s out/fixture.late.png out/fixture.lateHandedOver.png
  [ "$status" -eq 1 ]
}

@test "a tap handed over that asks for another screen is left unanswered" {
  render_mocks fixture.grey fixture.elsewhere
  [ "$status" -eq 0 ]
  cmp out/fixture.grey.png out/fixture.elsewhere.png
}

@test "text is drawn with the Mac's font smoothing off, as a phone draws it" {
  render_mocks fixture.smoothing
  [ "$status" -eq 0 ]
  [ "$output" = "wrote out/fixture.smoothing.png" ]
}

@test "a page that never renders fails" {
  render_mocks fixture.empty
  [ "$status" -eq 1 ]
  [[ "$output" == "error: fixture.empty:"* ]] || false
  [ ! -e out/fixture.empty.png ]
}

@test "an unknown state name fails" {
  render_mocks fixture.nope
  [ "$status" -eq 1 ]
  [[ "$output" == "error: fixture.nope:"* ]] || false
}

@test "a missing Chrome fails with a message" {
  CHROME=/nonexistent/chrome render_mocks fixture.grey
  [ "$status" -eq 1 ]
  [[ "$output" == "error: Google Chrome not found"* ]] || false
}
