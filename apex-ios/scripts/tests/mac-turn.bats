#!/usr/bin/env bats
bats_require_minimum_version 1.5.0

# scripts/mac-turn.sh: one simulator test run at a time on this Mac (`hold`), builds and the Mac tests waiting for it
# (`wait`), and a calm Mac before the timed part (`calm`).
# The lock is a file of the test's own, so nothing here waits for a real run. The Mac is never measured:
# APEX_MAC_READING is a stand-in that gives the lines of $READINGS one call after another, and its last line for good.
# Nothing here waits a fixed time for another process: a holder keeps the lock until the test makes the file
# `release`, and the test goes on when the lock file names the holder, or when a waiter has said it waits.
# A background job is started with `3>&-`: bats waits for whatever still holds its file 3. Every `[[ ]]` below ends in `|| false`: on macOS's bash 3.2 a failing `[[ ]]` that is not a test's last command
# does not fail the test.
TURN="$BATS_TEST_DIRNAME/../mac-turn.sh"

setup() {
  export TMPDIR="$BATS_TEST_TMPDIR"
  cd "$BATS_TEST_TMPDIR"
  export APEX_TURN_LOCK="$BATS_TEST_TMPDIR/locks/sim-tests.lock" APEX_TURN_EVERY=1
  export READINGS="$BATS_TEST_TMPDIR/readings"
  cat >reading <<'STUB'
#!/usr/bin/env bash
sed -n 1p "$READINGS"
[ "$(wc -l <"$READINGS")" -le 1 ] || sed -i '' 1d "$READINGS"
STUB
  chmod +x reading
  export APEX_MAC_READING="$BATS_TEST_TMPDIR/reading"
  unset APEX_CALM_CAP
}

# The Mac's readings, one for each check: "<CPU idle, percent> <load average> <other xcodebuild running>".
readings() { printf '%s\n' "$@" >"$READINGS"; }
turn() { run --separate-stderr "$TURN" "$@"; }
# The share of idle CPU the script calls calm, read from it: the number is Ben's to change.
calm_idle() { sed -n 's/^CALM_IDLE=\([0-9]*\).*/\1/p' "$TURN"; }
calm_cap() { sed -n 's/^CALM_CAP=\([0-9]*\).*/\1/p' "$TURN"; }
lock_is_free() { lockf -k -s -t 0 "$APEX_TURN_LOCK" true; }
# Waits until a file holds a text, for 20 s at most: a broken lock fails a test, it does not hang it.
until_in() {
  local tries=0
  until grep -q "$1" "$2" 2>/dev/null; do
    tries=$((tries + 1))
    [ "$tries" -lt 200 ] || return 1
    sleep 0.1
  done
}
# A run named $1 takes the lock and keeps it until the file `release` exists, or for 20 s. Returns once it has it.
holder() {
  "$TURN" hold "$1" sh -c 'n=0; until [ -e release ] || [ $n -ge 200 ]; do n=$((n + 1)); sleep 0.1; done; echo first >>order' \
    >/dev/null 2>&1 3>&- &
  until_in "^$1, pid " "$APEX_TURN_LOCK"
}
# The pid the lock file names: the one a waiter prints.
named_pid() { sed -n 's/.*, pid \([0-9]*\) since .*/\1/p' "$APEX_TURN_LOCK"; }

@test "hold runs the command and gives back its exit status" {
  turn hold "gate in a" sh -c 'echo ran; exit 3'
  [ "$status" -eq 3 ]
  [ "$output" = ran ]
  [ -z "$stderr" ]
}

@test "a lock already held makes a second run wait, saying whom it waits for, then go" {
  holder "steady in first"
  "$TURN" hold "gate in second" sh -c 'echo second >>order' 2>waiting 3>&- &
  until_in "waiting" waiting
  [ ! -e order ] # the second has not run
  first="$(named_pid)"
  : >release
  wait
  [ "$(tr '\n' ' ' <order)" = "first second " ]
  [[ "$(sed -n 1p waiting)" == "mac-turn: waiting for another simulator test run to end (steady in first, pid $first since "*") · "*" s so far" ]] || false
}

@test "killing the pid a waiter is shown frees the lock" {
  holder "gate in a"
  run ! lock_is_free
  kill -9 "$(named_pid)"
  turn hold "gate in b" echo went
  [ "$status" -eq 0 ]
  [ "$output" = went ]
  [ ! -e order ] # the first run never finished
}

@test "a holder whose lockf is killed leaves no lock behind" {
  holder "gate in a"
  pkill -9 -f "lockf .*$APEX_TURN_LOCK"
  turn hold "gate in b" echo went
  [ "$output" = went ]
  : >release
}

@test "a process the command leaves behind does not hold the lock" {
  turn hold "gate in a" sh -c '(sleep 5 >/dev/null 2>&1 3>&- & echo $! >left)'
  [ "$status" -eq 0 ]
  kill -0 "$(cat left)" # it is still alive
  lock_is_free
}

@test "a command whose own exit status is the one for a lock not got is run once" {
  turn hold "gate in a" sh -c 'echo ran >>count; exit 75'
  [ "$status" -eq 75 ]
  [ "$(wc -l <count | tr -d ' ')" -eq 1 ]
}

@test "it is run once even when the next in line has put its name in the lock file" {
  turn hold "gate in a" sh -c 'echo ran >>count; echo "gate in b, pid 1 since 00:00:00" >"$APEX_TURN_LOCK"; exit 75'
  [ "$status" -eq 75 ]
  [ "$(wc -l <count | tr -d ' ')" -eq 1 ]
}

@test "a lock that cannot be made fails, and the command does not run" {
  : >"$BATS_TEST_TMPDIR/locks"
  turn hold "gate in a" sh -c 'echo ran >>count'
  [ "$status" -ne 0 ]
  [ ! -e count ]
}

@test "a lock file that cannot be made fails at once, and the command does not run" {
  mkdir "$BATS_TEST_TMPDIR/locks"
  chmod 555 "$BATS_TEST_TMPDIR/locks"
  turn hold "gate in a" sh -c 'echo ran >>count'
  [ "$status" -ne 0 ]
  [ "$status" -ne 75 ]
  [ ! -e count ]
  [[ "$stderr" != *"waiting"* ]] || false
}

# Issue 180 (Ben, option 1): a build or the Mac tests started in another checkout while a run times its tests made
# them slower. They wait for that run first, and hold nothing while they work.
@test "wait goes on at once when no run holds the Mac, and leaves the lock free" {
  turn wait "build in a"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [ -z "$stderr" ]
  lock_is_free
}

@test "wait waits for the run that holds the Mac, saying whom it waits for, and holds nothing after" {
  holder "gate in first"
  "$TURN" wait "fast in second" 2>waiting 3>&- && echo second >>order &
  until_in "waiting" waiting
  [ ! -e order ] # the wait has not ended
  first="$(named_pid)"
  : >release
  wait
  [ "$(tr '\n' ' ' <order)" = "first second " ]
  [[ "$(sed -n 1p waiting)" == "mac-turn: waiting for another simulator test run to end (gate in first, pid $first since "*") · "*" s so far" ]] || false
  lock_is_free
}

# Issue 202: `make boot` waits for a run too, and every run boots through it while it holds the Mac
# (scripts/sim-tests.sh). A wait there would be for the run it is in, for good.
@test "wait inside the run that holds the Mac goes on at once" {
  "$TURN" hold "gate in a" sh -c '"$0" wait "boot in a" 2>>said; echo "went on" >>said' "$TURN" >/dev/null 3>&- &
  until_in . said
  # A wait that did not go on waits for as long as its holder lives: the holder goes, and the test fails.
  [ "$(sed -n 1p said)" = "went on" ] || { kill "$(named_pid)"; false; }
  wait
  lock_is_free
}

@test "the Mac itself gives a reading: the real measuring command, once" {
  unset APEX_MAC_READING
  APEX_CALM_CAP=0 turn calm
  [ "$status" -eq 0 ]
  [[ "$output" =~ ^CPU\ [0-9]+%\ idle,\ load\ [0-9]+\.[0-9]+(,\ [0-9]+\ other\ xcodebuild\ running)?\ ·\ (calm|BUSY: ) ]] || false
}

@test "a calm Mac is not waited for" {
  readings "85 2.10 0"
  turn calm
  [ "$status" -eq 0 ]
  [ "$output" = "CPU 85% idle, load 2.10 · calm" ]
  [ -z "$stderr" ]
}

@test "a busy Mac is waited for, each check saying what for, until it is calm" {
  readings "12 30.50 0" "40 28.00 0" "85 20.10 0"
  turn calm
  [ "$status" -eq 0 ]
  [[ "$output" == "CPU 85% idle, load 20.10 · calm after a wait of "*" s" ]] || false
  [ "$(grep -c "^mac-turn: waiting for a calm Mac" <<<"$stderr")" -eq 2 ]
  [[ "$stderr" == *"waiting for a calm Mac: CPU 12% idle, load 30.50 · "*" s of $(calm_cap) (calm is $(calm_idle)% idle or more and no other xcodebuild)"* ]] || false
  [[ "$stderr" == *"CPU 40% idle, load 28.00 "* ]] || false
}

@test "idle CPU at the line is calm, and one point under it is not" {
  readings "$(calm_idle) 2.00 0"
  turn calm
  [ -z "$stderr" ]
  readings "$(($(calm_idle) - 1)) 2.00 0" "100 2.00 0"
  turn calm
  [ "$(grep -c "waiting for a calm Mac" <<<"$stderr")" -eq 1 ]
}

@test "another xcodebuild running is not calm, however idle the CPU" {
  readings "95 2.00 1" "95 2.00 0"
  turn calm
  [[ "$stderr" == *"waiting for a calm Mac: CPU 95% idle, load 2.00, 1 other xcodebuild running · "* ]] || false
  [[ "$output" == "CPU 95% idle, load 2.00 · calm after a wait of "* ]] || false
}

@test "the first reading is a short one, and each one after a wait is longer" {
  printf '#!/usr/bin/env bash\necho "over $1 s" >>asked\n"%s"\n' "$APEX_MAC_READING" >asking
  chmod +x asking
  readings "12 30.50 0" "12 30.50 0" "85 2.00 0"
  APEX_MAC_READING="$BATS_TEST_TMPDIR/asking" turn calm
  [ "$(tr '\n' ' ' <asked)" = "over 2 s over 5 s over 5 s " ]
}

@test "past the cap the wait ends, and the reading says the Mac was busy" {
  readings "12 30.50 2"
  APEX_CALM_CAP=0 turn calm
  [ "$status" -eq 0 ]
  [[ "$output" == "CPU 12% idle, load 30.50, 2 other xcodebuild running · BUSY: not calm after a wait of "[01]" s" ]] || false
  [ -z "$stderr" ]
}

@test "a Mac that cannot be read is said so, and nothing waits" {
  readings "iostat: no such thing"
  turn calm
  [ "$status" -eq 0 ]
  [ "$output" = "not read: the measuring command gave 'iostat: no such thing'" ]
  [ -z "$stderr" ]
}

@test "anything else is a usage error" {
  turn
  [ "$status" -eq 64 ]
  turn hold "only a name"
  [ "$status" -eq 64 ]
  turn wait
  [ "$status" -eq 64 ]
  turn wait "build in a" extra
  [ "$status" -eq 64 ]
  [[ "$stderr" == "usage: mac-turn.sh "* ]] || false
}
