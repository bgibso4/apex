#!/usr/bin/env bats

# scripts/gate-turn.sh: the gate-turn lock in the main checkout's apex-ios/build/gate-turn/lock, which every make
# target that loads the Mac waits for (Ben, 2026-12-04, issue 302: "If it ends the lock leaks."), as the stop hook
# does (scripts/hooks/tests/hooks.bats). The poll and the staleness are shortened here, as in the hook's tests. Times
# are read in fractions of a second (issue 302, pull request 344). Every `[[ ]]` below ends in `|| false`: on macOS's
# bash 3.2 a failing `[[ ]]` that is not a test's last command does not fail the test.
SCRIPTS="$BATS_TEST_DIRNAME/.."

setup() {
  MAIN="$BATS_TEST_TMPDIR/main"
  mkdir -p "$MAIN/apex-ios"
  git -C "$MAIN" init -q -b main
  git -C "$MAIN" config user.email t@example.com
  git -C "$MAIN" config user.name t
  printf 'x\n' >"$MAIN/apex-ios/x"
  git -C "$MAIN" add -A
  git -C "$MAIN" commit -q -m first
  LOCK="$MAIN/apex-ios/build/gate-turn/lock"
  mkdir -p "$(dirname "$LOCK")"
  cd "$MAIN/apex-ios"
  export APEX_TURN_POLL=0.1 APEX_TURN_CAP=30
  unset APEX_TURN_HELD
}

now() { /usr/bin/perl -MTime::HiRes=time -e 'printf "%.3f\n", time'; }
waited_at_least() { awk -v since="$1" -v now="$(now)" -v want="$2" 'BEGIN { exit !(now - since >= want) }'; }
waited_under() { awk -v since="$1" -v now="$(now)" -v want="$2" 'BEGIN { exit !(now - since < want) }'; }
# Another checkout's turn: its name line, then its path.
others_turn() { printf 'rev1 #320 20:51:00\n/somewhere/else\n' >"$LOCK"; }
# What a make target does: wait for the gate turn, then its work, which leaves a mark.
target() { "$SCRIPTS/gate-turn.sh" wait "build in test" && echo ran >"$BATS_TEST_TMPDIR/ran"; }
ran() { [ -s "$BATS_TEST_TMPDIR/ran" ]; }

@test "no lock, nor its folder (CI, a fresh checkout): the target runs at once, saying nothing" {
  rm -rf "$MAIN/apex-ios/build"
  start=$(now)
  run target
  [ "$status" -eq 0 ]
  ran
  [ -z "$output" ]
  waited_under "$start" 2
}

@test "another checkout's live lock: the target waits, says whose turn and since when, then runs once the lock goes" {
  others_turn
  touch -t "$(date +%Y%m%d)2051.00" "$LOCK"
  export APEX_TURN_CAP=86400 # the lock's time is today's 20:51, which must not read as stale
  # Taken before the removal is set going, so the lock goes at least 2 s from here.
  start=$(now)
  (sleep 2; rm -f "$LOCK") &
  run target
  [ "$status" -eq 0 ]
  ran
  waited_at_least "$start" 2
  [ "$(grep -c 'gate-turn:' <<<"$output")" -eq 1 ] # one line, not one per poll
  [[ "$output" == *"build in test waits for the gate turn of rev1 #320 20:51:00"* ]] || false
  [[ "$output" == *"since 20:51:00"* ]] || false
}

@test "a lock that is never removed: the target runs once it is stale, never skips" {
  export APEX_TURN_CAP=2
  # Taken before the lock is written: it goes stale the cap from its writing, so at least the cap from here.
  start=$(now)
  others_turn
  run target
  [ "$status" -eq 0 ]
  ran
  waited_at_least "$start" 2
  [ -e "$LOCK" ] # a stale lock is ignored, never removed: it is the holder's
}

@test "a stale lock (older than twelve minutes): the target runs at once" {
  others_turn
  touch -t "$(date -v-13M +%Y%m%d%H%M.%S)" "$LOCK"
  export APEX_TURN_CAP=720
  start=$(now)
  run target
  [ "$status" -eq 0 ]
  ran
  [ -z "$output" ]
  waited_under "$start" 2
}

@test "my own checkout's lock (its second line): the target runs at once" {
  printf 'seg5v #319 21:00:00\n%s\n' "$(cd "$MAIN" && pwd -P)" >"$LOCK"
  start=$(now)
  run target
  [ "$status" -eq 0 ]
  ran
  waited_under "$start" 2
}

@test "a one-line lock (no checkout named) is another's: the target waits" {
  export APEX_TURN_CAP=2
  start=$(now)
  echo "rev1 #320 20:51:00" >"$LOCK"
  run target
  ran
  waited_at_least "$start" 2
}

@test "in a linked worktree the target waits on the main checkout's lock" {
  git -C "$MAIN" worktree add -q "$BATS_TEST_TMPDIR/wt" -b wt
  cd "$BATS_TEST_TMPDIR/wt/apex-ios"
  [ ! -e "$BATS_TEST_TMPDIR/wt/apex-ios/build/gate-turn/lock" ]
  others_turn
  start=$(now)
  (sleep 2; rm -f "$LOCK") &
  run target
  [ "$status" -eq 0 ]
  ran
  waited_at_least "$start" 2
  [[ "$output" == *"rev1 #320"* ]] || false
}

@test "a linked worktree that holds the turn runs at once on the main checkout's lock" {
  git -C "$MAIN" worktree add -q "$BATS_TEST_TMPDIR/wt" -b wt
  cd "$BATS_TEST_TMPDIR/wt/apex-ios"
  printf 'seg5v #319 21:00:00\n%s\n' "$(cd "$BATS_TEST_TMPDIR/wt" && pwd -P)" >"$LOCK"
  start=$(now)
  run target
  [ "$status" -eq 0 ]
  ran
  waited_under "$start" 2
}

# A simulator test run boots through `make boot` while it holds the Mac (scripts/mac-turn.sh marks it): waiting there
# for a gate turn would hold the Mac from the very gate it waits for.
@test "inside the run that holds the Mac the wait goes on at once" {
  others_turn
  start=$(now)
  APEX_TURN_HELD=1 run target
  [ "$status" -eq 0 ]
  ran
  waited_under "$start" 2
}

@test "held answers whether another checkout's live lock stands, and path names the main checkout's lock" {
  run "$SCRIPTS/gate-turn.sh" held
  [ "$status" -eq 1 ]
  others_turn
  run "$SCRIPTS/gate-turn.sh" held
  [ "$status" -eq 0 ]
  run "$SCRIPTS/gate-turn.sh" path
  [ "$output" = "$(cd "$MAIN" && pwd -P)/apex-ios/build/gate-turn/lock" ]
}

@test "outside a git checkout there is no lock to find: the target runs at once" {
  mkdir "$BATS_TEST_TMPDIR/plain"
  cd "$BATS_TEST_TMPDIR/plain"
  run target
  [ "$status" -eq 0 ]
  ran
}

@test "a wrong command is a usage error" {
  run "$SCRIPTS/gate-turn.sh" wait
  [ "$status" -eq 64 ]
  run "$SCRIPTS/gate-turn.sh" skip
  [ "$status" -eq 64 ]
}
