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
