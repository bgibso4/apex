# Journey times audit (2026-12-03)

Asked by the lead after two gates failed on time alone. No build and no simulator: every number is read from gate and test results already on disk.

**Limit: 20 s per journey. It is Ben's and is not changed here.**

## Sources

- **Bundles:** every `.xcresult` under `.build/results/` in the main checkout and each worktree, plus `~/projects/apex/apex-ios/build/*/` (54 runs with journeys).
- **Reading:** per-test durations with `xcrun xcresulttool get test-results tests`, and step timings with `... activities`.
- **Load:** each run is matched to its `.build/test-runs.log` line by end time, which gives the Mac's reading before the tests. Calm means a 1-minute load under 20; busy means 20 or more, or marked BUSY.
- **Not on disk:** the CalendarJourney 20.3 s run at load 61. Its bundle was overwritten.
- **Left out of the table:** the 12-03 03:37 `make affected` run on `feat-ios-exercise-detail`. Six journeys took 20.9 to 24.1 s there:

  | Journey | Time (s) |
  |---|---|
  | Pause program | 24.1 |
  | Live workout (finished) | 24.1 |
  | Program overview | 21.6 |
  | Calendar | 21.5 |
  | Start program | 21.1 |
  | End program | 20.9 |

  That was the branch's own code: Start asked for est. 1RMs before its journeys passed `-Maxes` (8b04c355). Its 04:33 gate, with `-Maxes`, is back in line, at 16.2 s or less. So the slowdown was a code change, not the Mac.

## Times (seconds)

Each cell gives the number of runs, the median and the maximum.

| Journey | Calm | Busy |
|---|---|---|
| PauseProgram · paused, kill, resume | 6 · 15.8 · 15.9 | 12 · 15.8 · 15.9 |
| LiveWorkout · started, kill, finished | 6 · 14.7 · 14.8 | 12 · 14.7 · 15.4 |
| Calendar · opens the day, flips the month | 6 · 14.5 · 14.6 | 11 · 14.6 · 15.6 |
| StartProgram · started, kill, another asks first | 6 · 13.9 · 14.1 | 12 · 13.9 · 16.2 |
| EndProgram · ended, kill | 6 · 13.6 · 13.7 | 12 · 13.6 · 13.7 |
| History · listed and found | 6 · 13.3 · 13.3 | 11 · 13.3 · 14.2 |
| ProgramOverview | 6 · 12.7 · 12.8 | 12 · 12.7 · 13.5 |
| Exercises · added, found, asked twice | 6 · 12.5 · 13.0 | 11 · 12.5 · 13.7 |
| App · launches, tabs switch | 14 · 10.1 · 12.0 | 13 · 10.4 · 14.6 |
| LabDoor | 6 · 10.3 · 10.4 | 14 · 10.3 · 15.1 |
| LiveWorkout · editor closed by its check | 6 · 10.2 · 10.4 | 11 · 10.3 · 13.0 |
| WorkoutStrip | 6 · 8.9 · 9.0 | 11 · 9.0 · 11.9 |
| LiveWorkout · RPE slider | 16 · 7.0 · 8.9 | 11 · 7.1 · 7.3 |
| LiveWorkout · superset's rest | 6 · 7.0 · 7.0 | 11 · 7.0 · 7.5 |
| LiveWorkout · timed set | 6 · 6.0 · 6.0 | 11 · 6.0 · 6.2 |

### What the table shows

- **Load barely moves the medians.** `mac-turn` waits for idle CPU before it starts, so "busy" runs begin calm. The spread shows in the maxima: up to +5 s on LabDoor and +4.6 s on App. A run near the limit comes from a code change or a spike during the run, not from the load read before it.
- **No journey is within 3 s of 20 s on a calm Mac today.** The closest four leave 4.1 to 5.9 s of headroom:

  | Journey | Calm max (s) | Headroom (s) |
  |---|---|---|
  | Pause program | 15.9 | 4.1 |
  | Live workout (started, kill, finished) | 14.8 | 5.2 |
  | Calendar | 14.6 | 5.4 |
  | Start program | 14.1 | 5.9 |

  On busy runs, Start program reached 16.2 (3.8 s of headroom) and Calendar 15.6. These four are the ones to watch, and the first a new step would push over.

## Where the time goes

Measured in a calm gate (`feat-ios-home-program-fill`, 12-03 04:23, load 7.01).

| Journey | Total (s) | Launches | Kill (s) | Everything else (s) |
|---|---|---|---|---|
| PauseProgram | 15.6 | 2 = 8.8 s | 1.1 | 5.8 |
| LiveWorkout (finished) | 14.5 | 2 = 8.6 s | 1.0 | 4.9 |
| Calendar | 14.3 | 1 = 4.9 s | – | 9.4 |
| StartProgram | 13.6 | 2 = 8.6 s | 1.0 | 4.0 |
| EndProgram | 13.3 | 2 = 8.7 s | 1.1 | 3.5 |

- **A launch costs 4.3 to 4.9 s** whatever its flags: `-FreshData` and `-State …` launch equally fast. Animations are already off (`-UITest`). The four kill journeys pay about 5.5 s for their second launch and the kill.
- **The setup taps are cheap.** Choose a program › Pillars › Start program takes about 1.1 s. `launchWithTodaysWorkoutFinished()` takes about 3 s after its launch. No journey sleeps or waits a fixed time: every wait is `appears(within:)` or `satisfies(…, within:)`, which returns as soon as its condition holds.
- **One slow query.** Calendar's `swipeFromADate` reads `allElementsBoundByIndex` of the `calendar.day` buttons, then each frame to find the rightmost. That makes 61 element lookups and takes 2.2 s (10.0 to 12.2 s in the run).

## What could be trimmed (the limit stays)

In order of seconds saved for the least coverage lost:

1. **Calendar: find the swipe's date in one query (about −2 s).**
   - Today it reads all 61 `calendar.day` frames.
   - Instead, take one known element: the last by index (`matching(identifier:).element(boundBy: count - 1)`), or a day by its label.
   - Nothing it checks changes. This is the cheapest and the safest trim.
2. **One kill instead of four (about −5.5 s for each kill merged away).**
   - Start, Pause, End and Live workout each prove that their state survives a kill.
   - One journey could make all four states and kill once. Or Pause and End could share one kill, since both run on a started program.
   - This trades a smaller suite for a longer single journey, so it needs the lead's or Ben's call. Not recommended while the gate is green: none is near the limit.
3. **Start a program by launch flag (about −1 s each).**
   - Seven journeys tap Choose a program › Pillars › Start program.
   - A flag such as `-Started pillars` would skip about 1.1 s per journey. The tap path would still be covered by StartProgram's journey and AppJourney.
   - The saving is small, and it adds a launch flag to maintain. Only worth it if a journey is ever within a second or two of the limit.
4. **Already done:** `-Maxes`, on `feat-ios-exercise-detail` (8b04c355), so the est. 1RM prompt does not cost each journey that starts a program.

Not trims: launch time itself (the app's first frame, not the test), and the `appears(within:)` limits (they only cost time when something fails).

## Method notes

- **Scripts:** in the scratchpad, not committed. They read bundles and the run log only.
- **Matching:** a bundle is matched to the run-log line whose end time is within 5 minutes of its own. Ten-run `steady` bundles of one class share one reading.
- **Retired journeys:** some bundles predate today's suite, with `FinishWorkoutJourneyTests` and `LiveWorkoutJourneyTests.testAWorkoutIsStartedAndSurvivesAKill` (both under 19.4 s). They are left out of the table.
