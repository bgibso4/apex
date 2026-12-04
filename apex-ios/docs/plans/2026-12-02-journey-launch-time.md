# Journey launch time: what a launch costs (tidy1, 2026-12-02)

Why: `LiveWorkoutJourneyTests` took 19.2 s of its 20 s limit in a gate (lead, 2026-12-02). Splitting it the way #243 split the start journey does not help, because the cost is in the launches, not in the steps.

## Measured

Source: the xcresult step timings (`xcrun xcresulttool get test-results activities`), from the time of each `Open com.cadre.apex.dev` step to the next step. That covers XCUITest's launch and its wait for the app to be idle. The runs are `make steady RUNS=10` on the split's two journeys. Every run was green, with "mac before the run" readings of CPU 62–79% idle, load 6–8, calm.

| Launch | 10 runs |
|---|---|
| `-FreshData`, the first test of the run (`FinishWorkoutJourneyTests`) | 7.2 – 8.6 s |
| `-FreshData`, the second test (`LiveWorkoutJourneyTests`) | 6.5 – 8.2 s |
| Relaunch after `terminate()`, no flag, same database | 5.2 – 6.2 s |

One run, step by step (steady-9, the kill journey, 19.2 s in all):
- 0.0 Open (`-FreshData`)
- 8.2 Home is there; Programs; Start program; Workout tab; Start Workout; tick
- 11.8 Terminate
- 12.9 Open
- 19.0 the workout is found again

So the two launches are about 14 s of 19 s, and walking the screens about 4 s. Finishing the workout (the skip sheet and Workout complete) was about 3 s of the old journey.

Split (local WIP commit 306806b on branch `test/ios-live-journey-split`, not pushed): start and kill take 16.7–19.4 s, finish 12.7–14.6 s. That is not well under 20 s, so it is held until the launch is understood (lead, option a/b/c).

## What it suggests (not yet proven)

- A plain launch with no new data already costs about 5.5 s. That is XCUITest's launch plus its wait for idle, plus the app's own start: `ApexApp.init` opens the store (migrations on an existing file are a no-op), builds `ProgramsModel(programs: Program.builtIn…)` and runs Home's first read.
- `-FreshData` adds about 1–2 s: `Store.remove` + `Store(.file)` creating the schema (migrations v1…v14 on an empty file), plus whatever seeding the first open does.
- The first test of a run pays a little more again: a cold app after install.

## Next steps (one cause at a time, one simulator)

1. Time the app's own start without XCUITest. Use `xcrun simctl launch --console-pty <sim> com.cadre.apex.dev -UITest -FreshData`, with `os_signpost` / `Logger` timestamps around `Store.remove`, `Store(.file)` (migrations), `ProgramsModel.init` (first read) and `RootScreen`'s first `onAppear`. Compare against the same without `-FreshData`. This says how much of the ~5.5 s is the app and how much is XCUITest's idle wait.
2. If XCUITest's wait for idle is the bulk, look for anything keeping the main run loop busy at launch: a repeating animation or timer on Home, or the check-in pulse. Under `-UITest`, UIKit's animations are off, but SwiftUI's `repeatForever` and `TimelineView` are not.
3. If the migrations are the bulk, a test-support-only fix (a pre-built empty database copied in place of `remove`) would change nothing Ben sees. That kind of fix is the worker's to make; product behaviour, limits and tolerances go to the lead first.

## Later the same evening: whole gates got slower

#249, the mean-RPE refactor, touches no journey. Its gate on 3b1ad6e failed twice on time alone. Both times all 34 passed, with 4 over their limit and a test time of about 300 s. The same suite took 213–217 s three times earlier that evening.
- First gate: load 19.10, a 49 s build.
- Re-run (the one allowed): CPU 68% idle, load 5.77, calm. Over: Calendar 20.9, Live 20.2, Pause 22.7, StartProgram 22.1. Three of the four are two-launch journeys.

So launches got slower over the evening, with the Mac reading calm. Worth checking whether the simulator itself degrades (a long-booted sim: `xcrun simctl shutdown` then reboot, then measure one launch again) before blaming app code.

## Measured again on a quiet Mac (perf1, 2026-12-02, after the display fix)

Sources: this checkout's gate at 21:11 (`mac before the run: CPU 90% idle, load 2.35 · calm`), feat-ios-progress's gate at 21:23 (`CPU 87% idle, load 48.24 · calm`, read only), and `make steady ONLY=ApexUITests/AppJourneyTests` with RUNS=3 (`CPU 74% idle, load 10.42 · calm after a wait of 13 s`; `CPU 81% idle, load 8.69 · calm`) and with RUNS=2 (`CPU 79% idle, load 6.14 · calm after a wait of 17 s`; `CPU 85% idle, load 5.64 · calm`). DisplayLinkUserAgent read under 1% before each, except 14.9% before the RUNS=2 run. The phases come from the xcresult's child steps under each `Open` (script: `xcrun xcresulttool get test-results activities`, walking `childActivities`).

**A launch costs about 4.8 s, the same in every journey, with or without `-FreshData`.** Every launch in the 21:11 gate but the run's very first (below the table). That bundle has since been overwritten by a later gate; these numbers were read from it before:

| Step (XCUITest's own names) | First launch of a test | Relaunch after `terminate()` |
|---|---|---|
| Terminate the app left by the previous test (or the kill) | 1.24 – 1.29 s | 1.03 – 1.07 s (the kill step) |
| Launch | 0.00 s | 0.21 – 0.22 s |
| Setting up automation session | 1.94 – 1.99 s | 1.93 – 1.97 s |
| Wait for the app to idle | 1.54 – 1.60 s | 1.57 – 1.64 s |

The run's first launch (`AppJourneyTests`) has no app to kill. It has a longer Launch step: 0.26 s at 21:11, 0.41 s at 21:23, 0.47 s in a `steady`. Its session and idle are at the top of the range: 1.99 s and 1.61 s at 21:11, 2.06 s and 1.66 s at 21:23.

The other checkout's gate gave the same: 1.91 – 1.99 s and 1.51 – 1.62 s without its first launch. tidy1's 7.2 – 8.6 s were the hours when the display was burning 1.7 cores: on a quiet Mac it is 4.8 s, and `-FreshData` adds nothing that shows.

**The app's own share is about half a second of it.** With timestamps added for one run and taken out again (never committed), one launch of `AppJourneyTests` (21:27:06):

| When | What |
|---|---|
| 07.249 | the app's process logs its first line |
| 07.250 → 07.272 | `ApexApp.init`: `-FreshData`'s `Store.remove`, `Store(.file)` (migrations v1 to v14 on an empty file), `ProgramsModel`, `AppModel`: **22 ms** in all (remove 2 ms, store 17 ms) |
| 07.28 → 08.95 | nothing of ours: the app is held until XCUITest has its automation session (the test daemon registers in the app at 08.950, the step ends at 08.98) |
| 08.98 → 09.101 | 0.12 s, most likely the app setting up its scene, up to `RootScreen`'s first `onAppear` |
| 09.528 | the app tells XCUITest its main run loop is idle: **0.43 s** of first render (Home, the tab bar, accessibility on) |
| 09.53 → 10.54 | nothing logged anywhere on the simulator by the app, the runner or testmanagerd; XCUITest's first query arrives at 10.541. That **1.0 s** is inside XCTest, after the app said idle |

So the app's share is 22 ms + 0.12 s + 0.43 s, about 0.57 s, or 0.45 s without the scene setup. The app answers "animations idle" at once. There is no `repeatForever`, `Timer.publish` or `scheduledTimer` in the app. The only `TimelineView`s are Home's Resume card and the live workout. The live workout's (once a second) is on screen after the kill in `LiveWorkoutJourneyTests`' kill test, and that relaunch's idle wait was the same 1.55 s, so a ticking `TimelineView` does not hold XCUITest's idle. XCUITest logged no idle timeout in the gate. Launched by `simctl` with no XCUITest, the same build is up (UIKit's launch task ended) 0.58 – 0.95 s after `simctl launch` returns plain, and 1.07 – 1.31 s with `-FreshData` (three runs each).

**The simulator's age is not it** on a quiet Mac: this checkout's simulator, booted 10 minutes before, gave 2.08 s and 1.56 s for a run's first launch (21:24, `steady`), against 1.99 s and 1.61 s for the same launch at 21:11 and 2.06 s and 1.66 s on feat-ios-progress's long-booted one.

### So: a launch costs what it costs

Of the 4.8 s, about 4.2 to 4.3 s is XCUITest's: killing the old app, setting up its session while it holds the new one, and a second's pause after the app is idle. No public XCUITest setting shortens those, and a test-support fix can only reach the app's half second, of which the 22 ms of database work is nothing to win. A pre-built database in place of `-FreshData` would save under 20 ms a launch. No fix is made.

What a gate spends on it: 14 tests, 18 launches (four journeys launch twice), so about 18 × 3.6 s of launch and idle plus 17 kills of about 1.1 to 1.3 s: roughly 85 s (86 s summing the 21:23 gate's steps) of the 159 s the UI tests took at 21:11 (219 s for the whole suite of 34).

### Proposals (not this worker's to make)

1. **A two-launch journey has about 9.6 s of launches** inside its 20 s limit, leaving about 10 s for its steps; the four of them (Start, Live's kill, End, Pause) run 13.4 to 15.7 s on a quiet Mac. When one must grow, splitting it does not help (each half pays 4.8 s again); moving a step to a Mac test does. Whether the limit should count launches is Ben's (the limits are his).
2. **Fewer launches are the only big lever:** a journey that exists only to start a program from nothing and walk one screen pays 4.8 s for the start. Folding such walks into another journey's launch saves 4.8 s each, against the rule that one journey walks one flow. The lead's call, with Ben.
3. **The slow gates of the evening** (about 300 s against 213 – 217 s) were not the app, nor the simulator's age: on a quiet Mac at 21:11 every launch measured as above. If gates slow again with the Mac reading calm, read `ps -o pcpu= -p $(pgrep DisplayLinkUserAgent)` and what else draws on the CPU or GPU before suspecting the app.

The rest of the app's 0.43 s first render could be looked at with a Time Profiler trace of a `-UITest` launch (`xctrace` was not allowed in this session); at best it saves a few tenths of a second a launch, and it is product code.

## Where perf1 is (2026-12-02, 22:35)

- Done: the measurement above; #253 merged (exercise.archiveAsk's picture waits for its dialog), make device after it.
- In flight: this PR (#251), main merged in locally, not pushed; held by the lead while the Mac is short of memory.
- Next, on the lead's go: push, `make gate`, merge on green.

## 2026-12-03: launches slower again, journeys split to make room (perf1)

Two journeys came near or over 20 s on calm gates. Each was split where it walked two flows, and no step that proves a kill and restore was dropped. #294 split `LiveWorkoutJourneyTests` after 21.1 s. This branch splits `PauseProgramJourneyTests` after 19.5 s.

Splitting cannot get a two-launch journey much lower, because XCUITest's launch steps grew. Readings from `make steady` on the Pause kill test at 14:50 (`CPU 81% idle, load 10.03 · calm`, four simulators booted):

| Step | First launch | Relaunch after the kill | Quiet Mac, 2026-12-02 |
|---|---|---|---|
| Setting up automation session | 4.2 s | 3.1 s | 1.95 s |
| Wait for the app to idle | 1.9 s | 2.2 s | 1.55 s |
| The whole launch | 6.9 s | 5.4 s | 4.8 s |

That run's two launches and the kill took 13.4 s of its 17.2 s. A two-launch journey therefore spends 11 to 14 s before its first step, depending on the Mac. Proposal 1 above still stands: whether the limit counts XCUITest's launches is Ben's call. One lever is the worker's, and is not taken here: a test-support launch flag that opens the fresh database with Pillars already running, in the way `-Maxes` gives every lift a max. It would save about 1.2 s in every journey that starts Pillars.
