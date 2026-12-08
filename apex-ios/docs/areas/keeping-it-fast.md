# Keeping it fast, in detail

Moved word for word from `apex-ios/AGENTS.md` on 2026-12-02. AGENTS.md is the core every session reads first; read this file when its table "Before you touch X, read Y" sends you here.

## Time on the Mac, and each class against its limit

- Time is judged on Ben's Mac, per test (issue 101). There the same test takes the same time from run to run: the journey took 7.8 to 10.4 s in ten runs in a row with other work on the Mac, and 7.0 to 7.3 s in 8 of 10 before it opened Programs. CI's runners do not: the same journey took 8 to 36 s there, and once 132.8 s. So CI runs no simulator test and judges no time.
- Two limits, in `scripts/test-times.py`: a journey's steps may take 12 s; a picture test 2 s for each state it draws, counted as the reference images of its class, so the limit is on a screen's average state and one slow state can hide among quick ones. Each journey's time is in its line in `docs/areas/journeys.md`; the Home picture class about 2.7 s for three states, Programs' 1 s for one, the preview's 3.7 s for four, the overview's about 5.5 s for six, a session's preview about 1 s for one, and the Workout tab's about 3.6 s for four.
- **A journey is judged on its steps, not its launches** (Ben, 2026-12-08, issue 302, option B). Launching the app under XCUITest took 4 to 11 s each on this Mac, moving with how busy it was: journeys sat at 17 to 21 s against 20 s with no change, and gates failed at random. So the report takes each launch out of a journey's time, a relaunch after a kill too, and holds what is left, its steps, against 12 s. A launch is the `Open …` activity XCUITest records for `launchApp()`, read from the run's result bundle (`<bundle>.activities.json`, one test a line, kept beside it): it holds the kill of an app still running, the automation session and the wait for the app to go idle. That wait is the app's own start (about 2.5 s), which no limit now holds: a slower start shows only in the launching figure. Activities carry only a start, so a launch ends where the next activity starts. A journey with no launch among its activities is judged on its whole time.
- **The report still shows each launch.** A journey's line in the slowest five reads `16.8 s  <id> (6.0 s launching · 10.7 s of steps, limit 12 s)`: its whole time first, so a slow launch is seen, and the five are still the slowest by whole time. A journey over its limit says `took 12.1 s of steps (20.5 s with 8.4 s launching); a journey's steps may take 12 s`. Measured on 2026-12-08 (two BUSY runs and backup's gate): launches 4.4 to 10.4 s each; steps 1.5 to 10.7 s, Swap's sheet the slowest.

## The waits, what they cannot see, and the numbers

- **A simulator test run waits its turn** (Ben, 2026-11-30; `scripts/mac-turn.sh`). Several checkouts work on this Mac at once, and a build or a test run beside a timed run makes its tests slower through no fault of the code. So build, run `make fast` and start a simulator run whenever you like, in any checkout, and never arrange turns by hand:
  - **One simulator test run at a time on the Mac**, across every checkout, for every target that runs simulator tests (`affected`, `retest`, `gate`, `gate-tests`, `steady`, `snapshots-record`). A second one waits before its `xcodebuild` build and says whom it waits for every 15 s: `mac-turn: waiting for another simulator test run to end (gate in <checkout>, pid 123 since 07:59:27) · 15 s so far`. It waits for as long as that run lives, with no cap: the lock is held only by a live process. Killing the pid the line names frees the lock, and so does that run dying any other way; an `xcodebuild` it leaves running is then seen by the next run's wait for calm.
  - **Then it waits for a calm Mac**, after its own build and boot and just before its tests (before each run of a `steady`): the CPU 60% idle or more, and no other `xcodebuild` running. It reads over 2 s, so a run on a calm Mac pays 2 s; while it waits it reads every 5 s and says what it read.
  - **After 120 s it goes ahead** and says the Mac was busy. Nothing else changes: a test over its limit is still not green, because the limits are Ben's.
  - **A run marked BUSY that failed only on time limits may be run again, once** (Ben, 2026-11-30, asked "may a test run that was marked BUSY and failed only on a time limit be repeated once?": "Yes"). All of these must hold: the run went ahead marked BUSY, that is, the cap on the wait for calm was reached; every test passed; and its only failures are tests over their time limit. The time report then ends with `BUSY and only over time limits: this run may be repeated once (Ben, 2026-11-30). A repeat is never repeated.` Nothing repeats it by itself: the worker decides, runs the same target again, and reports both runs with their `mac before the run:` lines. `make gate` posts the repeat's result on the same commit, as it posts any run's. Never run again: a test that failed for any other reason, a run not marked BUSY, and the repeat itself, whatever it says. The script does not know a run is a repeat (its log holds no commit), so the line is printed for any run that qualifies; the count of one is the worker's to keep. The limits do not change.
  - **The reading is printed under the time report and logged**, so no one notes `uptime` by hand: `mac before the run: CPU 85% idle, load 2.10 · calm`, or `… · calm after a wait of 35 s`, or `… · BUSY: not calm after a wait of 120 s`. Quote that line beside any time you report. The load average is in it for comparison with older notes and is not judged.
  - **Builds and the Mac tests wait for a run too** (Ben, issue 180, option 1, 2026-12-01). With four workers on the Mac, gates failed on time alone, journeys at two to three times their times, because another checkout started a build or a `make fast` after the wait for calm had looked. So every `xcodebuild` outside a simulator test run (`make build`, and `run` and `frames` through it; `make fast`, the Stop hook's included; the unused-code scan, `ci-checks`' included; `make device`) first waits while a simulator test run holds the Mac, saying whom it waits for every 15 s as the runs do (`scripts/mac-turn.sh wait`), then goes on holding nothing: two builds still run side by side, and a run that wants the Mac waits for neither, though its wait for calm does. It waits through the run's build and boot too: short beside its tests, but minutes in a checkout whose first build or first boot it is. A `make fast` (and so the Stop hook) may wait a few minutes behind a gate or a `steady`; the hook's limit is 1200 s.
  - **A new checkout's setup waits for a run too** (Ben, issue 202, 2026-12-02: "Yes, make setup wait"). Three gates failed on time alone on a Mac that read calm, each beside a checkout being set up. So the same wait comes before the heavy work that is not an `xcodebuild`: `make setup`, before it creates the checkout's simulator and generates; `make generate`, alone and before a build, a `make fast` and every other target outside a run; `make boot` run by hand; and `make mocks` (`design-import`'s included). Herdr's worktree bootstrap waits the same way before each XcodeGen, package resolve, `npm ci` and `pod install`, in a checkout that has `apex-ios/scripts/mac-turn.sh` (arsenal, `profiles/`; Ben's own setup, not this repo). Inside a run nothing waits: the run holds the Mac, and boots through `make boot`. A simulator run's own target waits nowhere before its script either: the script takes its place in the queue, and a wait in its `generate` would end with the run before it and leave the Mac, while it generated, to whatever else had waited.
  - **What it cannot see:** a build or a `make fast` already running when a run takes the Mac; the wait for calm waits for its `xcodebuild` to end, up to the cap. Nor `xcodebuild` started by hand or by a tool other than the Makefile (XcodeBuildMCP, Xcode), which waits for nothing. Nor what a simulator target does before its script starts: `make generate` (the token generator and XcodeGen, a few seconds) runs at once in a checkout that is about to wait. Nor a setup step already running when a run takes the Mac: each step waits only before it starts, and the wait for calm sees a bootstrap's package resolve (an `xcodebuild`) and the rest only as CPU. Nor a simulator created by the first target that needs one in a checkout where `make setup` was never run (under a second). Nor the lighter work that waits for nothing: `make lint` (each commit's included), `make format`, `make test-lint`, the bats tests, `make compare`, and what the bootstrap does after its steps (installing the agent tooling). `make affected` works out what to run twice, once before its turn and once when it has it, and says so both times. A slow test in a run that began calm may still be the Mac's.
  - **The numbers are Ben's to change** (`CALM_IDLE`, `CALM_CAP` and the two reading lengths, at the top of the script). Measured on his Mac on 2026-11-30, an M4 with ten cores, reading every 2 s for forty minutes while three checkouts worked:
    - On a quiet Mac (no `xcodebuild`, load under 5; Ben at it, dictating) the CPU was 64% idle or more in 95% of 217 readings, 86% at the middle.
    - A simulator's first boot and run in a new checkout left it 0% idle for two and a half minutes, twice. Every reading was under 60%.
    - The CPU alone misses about half of the rest. While another checkout only built, 66% of readings were under 60%; during its `make fast`, 52%; during its warm test run, 43%, with 70% idle at the middle: a warm run leaves the CPU as idle as a quiet Mac does. A `make fast` sat at 71 to 87% idle for its first ten seconds, then at 0%. The slowest journey, started at 69% idle beside two other checkouts' `xcodebuild`, took 24.4 s. So a running `xcodebuild` is read too.
    - The load average answers too slowly to judge by: 2 s after a warm run ended the CPU was 80% idle and the load 41; after a cold run the CPU was back over 60% in 46 s and the load under 5 in four minutes.
    - What the wait buys, on the same code that morning, with two other checkouts building and testing: the slowest journey (15.1 s on a quiet Mac) took 24.4, 21.8, 19.7 and 17.7 s in four runs that did not wait, two of them over the limit; in two whole gates that waited 58 s and 35 s for another checkout's `xcodebuild` it took 16.1 and 15.9 s, and the gates 72.6 and 73.1 s of test time against 72.0 s on a quiet Mac.
    - The cap is 120 s because one command in another checkout is over by then (a warm `make ci-checks` is 69 to 98 s); a longer wait holds up every run queued behind it.

## Gate turns: one gate at a time, and quiet while it runs

Why: with six checkouts building, gates ran at load 80 to 160 and failed on time alone (#306 four times, #312 once).
The same heads passed first time in a quiet window (305 s and 332 s), so a failed gate costs more than the wait.

The lock is one untracked file in the main checkout: `apex-ios/build/gate-turn/lock`. Its first line says who, the
pull request and the time; its second, the holder's checkout, so the holder's own commands do not wait on it. The
holder writes it by hand; `scripts/gate-turn.sh` reads it.

- **Every make target that loads the Mac waits for it** (Ben, 2026-12-04, issue 302: "Yeah, that seems proper. If it
  ends the lock leaks."): `setup`, `generate`, `boot`, `build`, `fast`, `unused`, `device`, `mocks` (through the
  Makefile's `WAIT_TURN`), so `run`, `frames`, `check-fast-scheme`, `ci-checks` and `design-import` through them; and
  every simulator test run (`affected`, `retest`, `steady`, `snapshots-record`, `gate`), before its `generate` and
  again in `scripts/sim-tests.sh`, before it takes the Mac. While another checkout holds a lock younger than 12
  minutes, the target prints one line, `gate-turn: build in <checkout> waits for the gate turn of <the lock's first
  line>, since <time> …`, and starts by itself when the lock goes or goes stale. It never fails and never skips its
  work for the wait. No bypass. The holder's checkout (the lock's second line, a linked worktree's own folder) passes
  at once, so the holder's `make gate` runs as before; a `make gate` from a checkout that does not hold a live lock
  while another does waits for that turn. With no lock, no main checkout or no git (CI), nothing waits.
- **Not waited for:** `lint`, `format`, `compare`, `shutdown`, `sim` and the bats tests, which build and boot nothing.
  Inside a simulator test run that holds the Mac nothing waits for a gate turn: its `make boot` would hold the Mac from
  the gate it waited for.
- **What it does not close:** the few seconds between a target's check and a holder writing the lock. The holder's two
  calm readings a minute apart still cover it. A simulator test run that waited for the Mac's lock may start inside a
  turn written meanwhile; the gate then waits for it on the Mac's lock and for calm, so it never runs beside it.

- **Before `make gate`:** wait until the lock is absent or older than 12 minutes. Write it
  (`printf '%s\n%s\n' "<name> #<PR> $(date +%H:%M:%S)" "$(cd "$(git rev-parse --show-toplevel)" && pwd -P)" > …/lock`),
  wait for calm twice a minute apart, then gate. Remove the lock the moment the gate ends, pass or fail.
- **Calm** is the gate's own test, not the load average: CPU at least 60% idle and no other `xcodebuild` or
  `swift-frontend` running.
- **Before any other build:** the make targets wait by themselves (above). An `xcodebuild` outside the Makefile
  (XcodeBuildMCP, Xcode, a subagent's raw command) waits for nothing: never start one while the lock is fresh. A
  command already running when the lock appears may finish.
- **The stop hook waits too** (`scripts/hooks/stop-gate.sh`): when it would run `make fast`, a fresh lock makes it
  wait until the lock goes, 12 minutes at most in all, then it runs its tests as always. It never skips them. With
  nothing to build it never waits, and the holder's own checkout (the lock's second line) never waits on it. It looks
  at the turn again right before the build, so one written while it waited for the Mac is waited for too; a turn still
  held when its 12 minutes of waiting are up (a holder rewriting the lock) ends in the block below: `make fast` would
  wait for it with no limit. It also
  waits there for a simulator test run that holds the Mac, which `make fast` would otherwise wait for with no limit.
  Both waits come out of the hook's own deadline (1100 s of Claude Code's 1200, keeping 360 s for the build): when
  what is left cannot fit a build, it blocks before starting one, naming whose turn it is and how old the lock is,
  and asks you to stop again in a few minutes. That block is not one of its three attempts.
- **A turn longer than 10 minutes** (a steady x10, a long gate): the holder rewrites the lock every 8 minutes or so,
  so it never looks stale while the work runs.
- **A stale lock** (older than 12 minutes) is ignored and reported to the lead. If in doubt, look for the holder's
  `xcodebuild` before ignoring it.
- **Two ready at once:** the first lock written goes; the other waits. Do not queue a build behind a gate.
- **A build that starts during your turn:** record whose it is before anything else
  (`ps -Ao pid,etime,command | grep -E "xcodebuild|swift-frontend"`, then `lsof -a -p <pid> -d cwd` for the
  checkout) and report it with the gate's result.
- The time-only re-run rule is unchanged: one re-run when quiet.
- **Shut the simulator down after every run.** A booted simulator holds 9 to 10 GB (measured 2026-12-03,
  `build/perf1/mac-memory.md`); three left up were 28 of the Mac's 32 GB, and gates failed on time. Every
  `make gate`, `affected`, `steady`, `retest` and `snapshots-record` now ends with `make shutdown` of this
  checkout's device, pass or fail (`scripts/sim-tests.sh`). A simulator brought up by hand (`make run`,
  `make frames`, a screen left up to look at) is the worker's to shut down: `make shutdown`. Before a gate, the
  lock holder checks `xcrun simctl list devices booted` and names to the lead any device that is not theirs and
  has no run going.

## Which run, when

Which run, when. Wall time on Ben's Mac on 2026-11-29. The first row was measured with 9 tests and other work on the Mac (load 4 to 8); the others with 11 tests, three runs each, and nothing else running:

| When | Run | Took |
|---|---|---|
| Fixing one test | `make retest ONLY=…` | 5 to 7 s for a picture class, 14 to 15 s for the journey |
| End of a task | `make affected` | 36 to 40 s when the changes touch everything, as they did when this was measured |
| A new journey | `make steady ONLY=…` | 3 min for ten runs of the 12 s journey |
| Before a merge, after the push | `make gate` | 34 to 35 s then: build 3 s, tests 30 s, of which 23 s is test time. With 14 tests (2026-11-30): 65 to 67 s, build 3 to 5 s, tests 62 s, of which 55 s is test time. With 15 tests (segment 2c, the same day): 84 to 86 s, build 3 to 5 s, tests 81 s, of which 72 s is test time. It posts `mac-gate` on the pushed commit |
| On a pull request, on a push to `main` that is not skipped ("Merging"), and by hand | CI: `checks` | about 8.5 to 10.5 min (the jobs of 2026-12-02; 3 min 45 s to 5 min on 2026-11-29, with 8 tests) |

The first run in a new checkout builds everything and boots a simulator that has never run: 90 s, measured once. Every simulator run also pays 2 s for the Mac's reading, more when it waits for its turn or for a calm Mac ("Keeping it fast"); the times above were measured before that.
