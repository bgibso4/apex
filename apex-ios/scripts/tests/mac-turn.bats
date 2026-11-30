#!/usr/bin/env bats
bats_require_minimum_version 1.5.0

# scripts/mac-turn.sh: one simulator test run at a time on this Mac (`hold`), and a calm Mac before the timed part
# (`calm`). The lock is a file of the test's own, so nothing here waits for a real run. The Mac is never measured:
# APEX_MAC_READING is a stand-in that gives the lines of $READINGS one call after another, and its last line for good.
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
lock_is_free() { lockf -k -s -t 0 "$APEX_TURN_LOCK" true; }

@test "hold runs the command and gives back its exit status" {
  turn hold "gate in a" sh -c 'echo ran; exit 3'
  [ "$status" -eq 3 ]
  [ "$output" = ran ]
  [ -z "$stderr" ]
}

@test "a lock already held makes a second run wait, saying whom it waits for, then go" {
  "$TURN" hold "steady in first" sh -c 'sleep 2; echo first >>order' 3>&- &
  sleep 0.5
  turn hold "gate in second" sh -c 'echo second >>order'
  [ "$status" -eq 0 ]
  [ "$(tr '\n' ' ' <order)" = "first second " ]
  [[ "$stderr" == "mac-turn: waiting for steady in first, pid "*" since "*" to finish its simulator tests · "*" s so far"* ]] || false
}

@test "a holder that is killed leaves no lock behind" {
  "$TURN" hold "gate in a" sh -c 'echo $$ >held; exec sleep 30' 3>&- &
  sleep 0.5
  run ! lock_is_free
  pkill -9 -f "lockf .*$APEX_TURN_LOCK"
  kill -9 "$(cat held)"
  sleep 0.2
  turn hold "gate in b" echo went
  [ "$output" = went ]
  [ -z "$stderr" ]
}

@test "a process the command leaves behind does not hold the lock" {
  turn hold "gate in a" sh -c '(sleep 5 >/dev/null 2>&1 3>&- &)'
  [ "$status" -eq 0 ]
  pgrep -f "sleep 5" >/dev/null # it is still alive
  lock_is_free
}

@test "a command whose own exit status is the one for a lock not got is run once" {
  turn hold "gate in a" sh -c 'echo ran >>count; exit 75'
  [ "$status" -eq 75 ]
  [ "$(wc -l <count | tr -d ' ')" -eq 1 ]
}

@test "a lock that cannot be made fails, and the command does not run" {
  : >"$BATS_TEST_TMPDIR/locks"
  turn hold "gate in a" sh -c 'echo ran >>count'
  [ "$status" -ne 0 ]
  [ ! -e count ]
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
  [[ "$stderr" == *"waiting for a calm Mac: CPU 12% idle, load 30.50 · "*" s of 120 (calm is $(calm_idle)% idle or more and no other xcodebuild)"* ]] || false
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
  [[ "$stderr" == "usage: mac-turn.sh "* ]] || false
}
