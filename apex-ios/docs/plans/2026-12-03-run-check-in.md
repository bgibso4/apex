# The check-in about a run (follow-up 10)

Follow-up 10 of `docs/decisions/2026-12-02-design-export/changes.md` (and 8 of its second list), issue 208. Home's next-day pain check-in stops asking about the latest finished workout and asks about the latest **run logged on the Run tab**, as the design always meant: home-decisions turn 22, Locked, "ships with run pain only: 0 to 10, 18 to 48h after a run with no delayed rating, program-independent"; the README's Run tab, "a run dated before today also shows a Pain after slider ... a rating saved there is that run's check-in"; Settings, "Pain check-in (the morning after a run)".

## Where I am

- 2026-12-03: plan written on `plan/ios-run-check-in` (from origin/main 5850f7d). No code. The build starts when Run PR 2 (`feat/ios-run-log`, design1) is merged and the lead gives a build slot.
- 2026-12-03: PR 1 built on `feat/ios-run-check-in` after Run PR 2 merged (#289): the rule, the card's words, Save writing the run's Pain after, the designed states, `-RunTwoDaysAgo` and `CheckInJourneyTests` (10/10 under `make steady`), the four Home pictures re-recorded. PR 2 (the 8:00 notification and its Settings switch) waits for the lead's word.

## What the design says, and what it leaves open

- **Card** (Home demo, `app/home.dc.html`): "Check-in due" · "How’s the pain today?" · "Tue’s run · 32 min · 3.4 mi" · Rate. Above Today, as built.
- **Sheet**: "Check-in · Run 2 days ago" · the question · "Tue, Aug 18 · 32 min · 3.4 mi" · the scale, Save, Not now, as built. The demo's day is Thu Aug 20 and its run Tue Aug 18: so the run two calendar days back is still asked.
- **Window**: turn 22's "18 to 48h after a run". A logged run has a day and no time (`logged_run.ran_on`, v19: "the design logs no time of day"), so hours cannot be counted from it. The demo's note: "the card stays until the 48h window ends".
- **"No delayed rating"**: a run whose Pain after is already given is never asked about.
- **One answer, one place**: a Pain after saved in Log a run / Edit run *is* the check-in, so the check-in writes the same field.

## The rule (Mac-tested, `ScreenModels`/`Training`)

1. **Which run**: the newest logged run, `RunLogStorage.loggedRuns().first` (newest first: by its day, then when logged, then id). A newer run supersedes an older unanswered one, as a newer workout does today.
2. **Due** when its `painAfter` is nil and today (the phone's calendar day, `today()`) is **the day after its day or the day after that** (`run.day + 1 ... run.day + 2`). A run dated today is never due (the sheet would not offer Pain after either). A run logged late, dated yesterday with no Pain after, is due at once.
3. **Goes** when it is answered (here, or Pain after in Edit run), deleted, superseded, or the window passes. Read with each read of Home, as today: a run logged on the Run tab shows up on Home's next read.
4. **Save** writes `painAfter` on that run through `RunLogStorage.saveRun(_:)` (the existing call: the run read back, `painAfter` set, saved whole). No new table, no new storage call, nothing in Run PR 2 changed. A Save that fails is said over the sheet, as built.
5. **Words** (from the run, never stored): card "Tue’s run · 32 min · 3.4 mi" (weekday's short name, `’s run`, minutes, distance through `Measures` at one decimal, following the Distance setting); sheet eyebrow "Check-in · Run yesterday" / "Run 2 days ago"; sheet line "Tue, Aug 18 · 32 min · 3.4 mi". Minutes: the run's seconds as Workout complete spells a time (`SummaryStat.time`, "32 min", "1 h 5 m"), rounded down.

## The code

- `PainCheckIn` (Training): keeps `scale`; its subject becomes a `LoggedRun`; `isDue(at:)` becomes `isDue(on today: Day)` by calendar days; `opens`/`closes` go (replaced by the day rule, its numbers named once: `firstDay = 1`, `lastDay = 2`).
- `CheckInModel` (ScreenModels/Home): its storage becomes `RunLogStorage` (both are in `AppStorage`, so `ProgramsModel` passes the same store); `programs` goes (a run names no session); `refresh()` reads `loggedRuns().first`; `save()` calls `saveRun`. `CheckInCard` builds its words from the run and `Measures`; its `id` is the run's id, so a new check-in pulses again (as now, keyed by the workout).
- **The old ask goes**: `CheckInStorage` (`latestFinishedWorkout`, `ratePain`) and `Store+Pains.swift` are removed, with their tests; `FailingStorage` loses them. **The `workout_pain` table and its rows stay**: a merged migration never changes, and nothing deletes what Ben gave. Nothing reads them after this; `docs/areas/data.md` says so. (Ben's native data is test data until he switches, project memory 2026-12-01, so there is little in it.)
- Views: `CheckInCardView` and `CheckInSheet` unchanged but for the strings they are handed. Motion unchanged.
- Docs: `docs/areas/home.md`'s check-in paragraph rewritten (subject, window, words, the write); `docs/areas/data.md` (`workout_pain` kept, no longer written; the check-in writes `logged_run.pain_after`); `design/README.md` "Decided by Ben" untouched (nothing new decided); issue 208 answered by the lead with the PR.

## Mac tests (TDD, each failing first)

`Tests/ScreenModelsTests/HomeCheckInTests.swift` rewritten against `Store(.inMemory)` with logged runs:
- no run, no card; a run dated today, no card; dated yesterday, card; two days back, card ("Run 2 days ago"); three days back, none.
- a run with Pain after given, none; a newer run supersedes an older unanswered one; a newer run dated today hides yesterday's (rule 1, NEEDS BEN 2).
- Save writes `painAfter` and nothing else of the run (distance, time, note, RPE unchanged), and the card goes; Not now keeps it.
- Pain after given through `RunFormModel` (Edit run) takes the card away on the next read.
- a failing read gives `.failed` (Home's failure, as now); a failing write keeps the sheet with "Could not save the check-in".
- the words: "Tue’s run · 32 min · 3.4 mi", in km with the Distance setting on km ("5.5 km"), "1 h 5 m" for a long run; "Run yesterday" / "Run 2 days ago".
- `PainCheckIn` day-rule edges in `Tests/TrainingTests/PainCheckInTests.swift` (the day after, two after, three after, the run's own day).

## Designed states and pictures

- The Home states that show the card (`home.workoutDay`, `home.paused`, `home.noProgram`) and `home.checkIn` (the sheet open) build their fixture from a **logged run** dated two days before the state's day (Tue Aug 18 for Thu Aug 20: the demo's own run, 3.4 mi in 32 min) instead of a finished workout. Their mocks already show "Tue’s run · 32 min · 3.4 mi" (the final export), so the pictures move **toward** the mock: re-record those four on a freshly shut-down simulator, `make retest`, `make compare STATE=` each and open them.
- No new state: the card and the sheet are as designed; only their words change.

## The journey

`CheckInJourneyTests` (new; the check-in has none today): launch `-UITest -FreshData -RunTwoDaysAgo`, Home shows the card (`home.checkIn`), Rate, tap the scale, Save, the card goes; open the Run tab, the run shows After; kill, relaunch with no flag, Home has no card. `make steady` ten times, times in the PR.

- `-RunTwoDaysAgo` (Debug only, with `-UITest -FreshData`, as `-Maxes`): the fresh database starts with one logged run dated two days before today, no Pain after. Walking Log a run with a back-dated day instead depends on the day the journey runs (on the 1st or 2nd, the calendar must page back a month), which a journey must not (AGENTS.md); Run PR 4's `RunJourneyTests` already walks Log a run.
- AGENTS.md's launch-flags table gets the row; `journeys.md` and `scripts/test-map.txt` get the journey.

## The PR split

1. **The check-in about a run** (this plan's rule, code, tests, states, journey, docs). Needs Run PR 2 merged (Edit run's Pain after, for the "answered there" test, and the Run tab showing After). One PR.
2. **The Pain check-in notification and its Settings switch** (Settings' row, built today as a waiting switch): a local notification the morning after a run (the day after its day, at 8:00 in the phone's zone) while it is unanswered and the switch is on; scheduled when a run is saved, moved or removed when it is edited, answered or deleted; tapping it opens Home with the sheet open. `UserNotifications` is imported today only in `Screens/RestBanner/` (`scripts/gateways.txt`): the second use makes that folder the app's one notifications gateway (an app-owned protocol, the rest banner and the check-in both through it), not a second import. The switch's value is stored in `setting`, as the units are. Its own PR after 1, and after the Rest timer switch's owner is known (the two switches share the gateway and the permission ask): the lead's call. A Mac test for every rule of when it is scheduled; the notification itself is phone-only.

## NEEDS BEN (defaults taken, the build does not wait)

1. **The window by calendar days**: a run is asked about on the day after its day and the day after that (the demo asks on Thu about Tue's run); "18 to 48 h" cannot be counted from a run that has no time of day.
2. **Only the newest run**: a run logged today hides yesterday's unanswered check-in (as a newer workout did). The other choice: ask about the newest run that is due.
3. **Answered by Ben, 2026-12-03: "runs only, starting now".** Workouts are no longer asked about at all, the design's "run pain only"; the ratings already given to workouts are kept in their table and shown nowhere.
4. **A run done inside a program session** (the "Run + Hips" sessions, logged as a workout in the Workout tab) is not a logged run and is not asked about until such runs are logged as runs (the Run plan's "a run inside a workout", not built).
5. **The notification at 8:00** the morning after; the switch on by default, the system's permission asked the first time it would be scheduled.
6. **Minutes rounded down** in the card's "32 min", as Workout complete spells a time.
