# Change schedule · Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** The overview's ••• gains Change schedule: a sheet as tall as its content with seven day pills, Your week, one line saying when the change starts, and Save. Saving records the day Ben chose for his week to open on, and from the next week every week opens on it with each session in its place.

**Architecture:** What Ben chose is a row (`program_week_start`: the run, the weekday, the day he chose it), never what follows from it. `ProgramRun` carries its choices, read with the run in one read, and the one list of a run's weeks gains a step: a choice leaves the week in progress as it is and opens every later week on the chosen weekday. The sheet is a screen model of its own (`ChangeScheduleModel`), which shows what a choice would do by asking `ProgramRun` the same question the overview asks after Save, so the sheet and the screen cannot disagree. The write, the failure and the read that follows are the ones 2b and 2c left.

**Tech Stack:** SwiftUI (`sheet`, `Menu`, `sensoryFeedback`), Observation, GRDB inside `Store` (migration `v5`), Swift Testing (Mac tests), XCTest (one new picture, one journey extended), headless Chrome for `make mocks`. No new package, framework or import.

**Spec:** `docs/superpowers/handoff.md` (repo root), "Do now" › 2d; `apex-ios/docs/roadmap.md` row 2d; `design/export/APEX README.md`, Program actions and Program screens motion; `design/export/overview-decisions.md` turns 20 to 22 (24a, 24c locked); `design/export/motion-decisions.md` turn 5 (p6); the reference build `design/export/app/program.dc.html`. Rules: `apex-ios/AGENTS.md` ("Data", "A program's two screens", "Where tests go").

## Scope: one pull request

The table, the arithmetic and the sheet are one change: none is of use alone, and the mock tooling needs nothing (the sheet's mock renders with `["•••", "Change schedule"]`, the same bytes four times out of four). Branch `feat/ios-change-schedule`.

Not built, each waiting on Ben's mock or a later segment: choosing a start date, entering an est. 1RM, a program scheduled but not begun, the Accessories sheet, the failure screen, Home's paused card (segment 3). Issue 113 is not answered (below: what each answer would change). Another worker (`review1`) is changing `SheetFrame`'s fill, `BlockBars`, the preview's foot and `CardPressStyle`: none of those is touched here, and whoever merges second records its sheet pictures again.

## Decisions (data, the worker's by `AGENTS.md`, "Data")

1. **The table, migration `v5`.** `program_week_start`: `id` (a UUID), `run_id REFERENCES program_run (id)`, `weekday` (the day's English name in lowercase, `wednesday`, held by a `CHECK` to the seven), `chosen_on` (a date, for the reason a pause's days are: "which week was he in when he chose" has one answer), `created_at`, `updated_at`. One index, unique on `(run_id, chosen_on)`: it is the index a column that points at another record has, and it means a day has one choice.
2. **One choice a day: the last.** Saving twice on one day changes that day's row in place (`ON CONFLICT … DO UPDATE`), so which of two came last never rests on a clock.
3. **The write holds the order of the days**, as a pause's does: a choice is dated no earlier than its run's first day, that run's last choice and (added in the second review) its last resume, so a phone whose date went back changes the latest choice, and never writes one that looks older or that falls inside a pause he has come back from. With no run the app is on, nothing is written.
4. **Ending a run, pausing and resuming never touch the table.** A new run starts with no choice: its week is its program's again.
5. **`currentRun()` reads the run, its pauses and its choices in one read**, the choices by `chosen_on`. `ProgramRun` gains `weekStarts: [ProgramWeekStart]`.
6. **The arithmetic** (overview-decisions turn 21: "any of the seven days; starts next week"; the demo: the next week opens on the first such weekday on or after the day it would have, and every session keeps its place in the week). A step in `ProgramRun.weeks(of:)`. For a choice of weekday `W` made on day `C`:
   - The week in progress on `C` stays as it is: its first day and its sessions. With no week after it (the run's last week, or past it) the choice moves nothing.
   - The next week opens on the first `W` on or after the day it would have opened had the week in progress kept its own weekday, and never on or before `C`. Every later week and every session in them moves by the same days, so each session keeps its place in its week. The week in progress lasts until the next one opens: it is the long one, by up to six days.
   - **A choice made again in the same week replaces the one before it.** A week keeps how many days the choices made during the week before it have moved its opening, and the next choice is counted from the day it would have opened without them (revised in review: it was first read back from the two weeks' weekdays, which failed once an earlier choice had moved the week seven days or more): Wednesday on Thursday and then Tuesday on Friday opens the next week on Tuesday the 25th, not on the Tuesday after Wednesday the 26th; and the old weekday chosen again puts the week back where it was. Only when the day it would have opened has already passed (he chooses again inside the days a first choice added) does the week open later than it otherwise would, since no week opens in the past.
   - Choices in different weeks add up: each is counted from the schedule the one before left.
7. **Choices and pauses are applied in the order they happened**, each on what the earlier ones left: a choice made before a pause is applied before it, one made after the resume after it. **A choice made while the run is paused (from the day of the pause to the day before the resume) counts as made on the day of the pause, and is applied before that pause. One made on the day of the resume is applied after it** (revised in review: the days cannot say which came first, and after it the week he came back to stays, as the sheet says). Nothing progresses while paused, so the week it leaves alone is the week he paused in; and the session he left off, when a later week holds it, comes back on its new weekday the first time that comes round on or after the resume. While the pause is still open nothing past it has a day, as before, and the sheet's line says so (default 4).
8. **A session's place in a run's week is counted from the day the run's weeks open on**, which until a choice is made is the weekday the run started on. That is what the tables hold today (issue 113, answer (c)), written once (`ProgramRun.sessionsByPlace(of:)`) and used by the first step of the weeks and by the sheet.

## What each answer to issue 113 would change here

A choice is a step on top of whatever the first step of `weeks(of:)` gives it, as a pause is: it reads the weekday the week in progress opened on and moves later weeks to another. So no answer changes the step. What changes is the base it stands on, and two fallbacks that exist only because the question is open:

| Answer | What changes |
|---|---|
| (a) A program can only start on its week's first day | Nothing in 2d. Every run opens on its program's day, so the sheet always opens with that day picked, and the two fallbacks below are the same day and collapse into one |
| (b) Start any day, week 1 is the rest of that week | The first step of `weeks(of:)` and `sessionsByPlace(of:)` count from the program's day, not the start day; `ProgramRun.weekOpens` falls back to `program.weekStart`. A choice made in the short week 1 leaves it short and moves week 2 on |
| (c) Weeks run from the start day (today) | Nothing in the arithmetic. A run started on a Wednesday opens the sheet with Wednesday picked and Your week listed from Wednesday, which is what (c) means. The top card's tiles still begin on the program's Sunday until a choice is made (`ProgramRun.week(of:)`): if (c) is the answer they should begin on the start day too, one line |

## Global Constraints

- Every hard rule in `apex-ios/AGENTS.md` holds: tokens only (a measurement with no token is a named private constant citing its design source), no shadows, no accessibility work (an identifier only where a journey needs one), middots in copy and never em dashes, one primary type per file, `package` access between modules, `os.Logger`, `try?` only with a comment, Swift Testing for Mac tests.
- Only `Sources/Store/` writes SQL or imports GRDB; every value goes into SQL through `Stored` or `Day.iso`; a change writes `updated_at = MAX(?, created_at)`; the table is `STRICT`.
- A merged migration is never edited: the reviewer reads `v5`'s SQL before the merge. `v5` is the next name on `origin/main` (e0a87e5) and no other worktree adds a migration (checked 2026-11-30).
- A failure is shown, never passed off as no data; a write that fails is said with `failureAlert` and nothing else changes.
- Storage is never faked: models are tested on `Store(.inMemory)`; `FailingStorage` only for a write that fails.
- The copy is the README's and the demo's: "Change schedule", "Pick the day your week starts", "Week starts on", "Your week", "Rest", "Starts next week, Wed Aug 26. This week stays as it is.", "Your week starts on Monday now.", "Save".
- Apple's own sheet and menu. The haptic is SwiftUI's `sensoryFeedback(.success, …)`, one line in `Screens`; anything that needs UIKit's generators, Core Haptics or a new import is left out and reported.
- A fact about a run belongs in `ProgramRun` and `RunProgress`, never in a view.
- No lint config, hook config, test tolerance or time limit changes. A journey may take 20 s, a picture test 2 s for each state.
- Only `apex-ios/` and `docs/superpowers/handoff.md` change. `SheetFrame`, `BlockBars`, `CardPressStyle` and the preview's screen are another worker's.
- Every existing reference picture must match unchanged.

## Defaults taken (each goes in the report under NEEDS BEN)

1. **Choosing again in the same week replaces the earlier choice** (decision 6). The design says only "starts next week".
2. **The top card's day tiles show the week as last chosen, at once after Save**, from the chosen day, though this week's sessions stay where they were. Until a choice is made they begin on the program's day, as before.
3. **Change schedule is not in the menu when no week follows the one the run is in** (its last week, past it, or before its first day): there is nothing to change.
4. **While the run is paused the line has no date**: "Starts next week. This week stays as it is." The day is not known until he resumes.
5. **With the day the weeks already open on picked** (and the week the run is in open on it), the line reads "Your week starts on Monday now." and Save closes the sheet and writes nothing. Whenever Save would change something the line is the dated one, the old day put back included ("Starts next week, Mon Aug 24."). After a choice not yet in effect the sheet opens with that day picked and says when it starts.
6. **Save plays the success haptic every time it closes the sheet**, a choice written or not. Which haptic suits which moment is Ben's to judge on the phone.
7. **The pills are in the order of the program's week** (Sunday first for his programs, as the demo draws them), 40 pt tall as the demo draws them; the README's filter pill is 32.
8. **A day with two sessions is one row**, their names joined by a comma: the sheet is always seven rows. No program has such a day.
9. **Type and spacing from the scale where the demo differs:** "Rest" is 14/700 in `text-dim` (the demo 14/600); the labels are 24 apart (the demo 18); the line under the title is 12/500 (the demo 13).
10. **Two colours from the demo**, which the README does not name: a pill's text (`pill-text`, #A4A5AC) and a picked pill's (`pill-text-picked`, #8FB6D9).
11. **A write that fails** is said in the system's alert over the sheet, "Could not reschedule Pillars", and the sheet stays open.
12. **A choice made while paused counts from the week he paused in** (decision 7).

## Review Focus

1. **`v5`'s SQL**, before the merge: the table, its checks, the index, and `schema.sql` beside it.
2. **The choice step** in `ProgramRun+Weeks.swift`: the week in progress, the replaced choice, the day that is never in the past, the last week.
3. **The order of choices and pauses**, and a choice made while paused, resumed later.
4. **The write's `INSERT … SELECT … ON CONFLICT`**: no run, an ended run, the same day twice, a date that went back.
5. **What the sheet says against what Save then does**: both come from `ProgramRun.choosing(_:on:)`.

## Tasks

### Task 1: The mock

- [x] Add `overview.schedule` to `design/states.json` (`"taps": ["•••", "Change schedule"]`), `make mocks STATE=overview.schedule`, open the image, render it three more times and compare.

### Task 2: A run's weeks with a chosen week start (`Core`, `Training`)

- [x] `Weekday.days(until:)` (Core) with its test: how many days from one weekday to the next time another comes round, 0 to 6.
- [x] `ProgramWeekStart` (`weekday`, `chosenOn`); `ProgramRun.weekStarts`, `weekOpens`, `choosing(_:on:)`, `week(of:)` with `ScheduledWeekday`; `sessionsByPlace(of:)`.
- [x] The step in `weeks(of:)` (decisions 6 and 7). Tests in `Tests/TrainingTests/ChangedWeekTests.swift`: the demo's seven days (Aug 24 to 30), the week in progress unmoved, the long week, the run's last day, the same weekday, two weeks' choices adding up, a choice replaced the same day and a later day, the old weekday put back, a choice inside the added days, the last week, past the run, before its first day; with pauses: before one, after a resumed one, during one then resumed (left off in the paused week, and in the next), during one still open.
- [x] `make fast`: every earlier test of a run's dates passes unchanged.

### Task 3: The table (`Store`)

- [x] Register `v5`; `Stored.weekday`; `StoreError.notAWeekday`; `Store+ProgramWeekStarts.swift` (`chooseWeekStart(_:on:)`, the read); `currentRun()` reads the choices; `ProgramsStorage.chooseWeekStart(_:on:)`; `FailingStorage`.
- [x] `schema.sql` from `sqlite_master` after the migrations; `MigrationTests`: `v4` with rows, migrated, rows as they were.
- [x] `ProgramWeekStartTableTests`: each shape the table refuses (id, run, weekday, day, instants, a second row for one run and day). `ProgramWeekStartTests`: decisions 2 to 5, all seven weekdays, a file closed and opened again.

### Task 4: The sheet's model (`ScreenModels`)

- [x] `Weekday.name`; `DayTile.week(of:run:)`; `RunProgress.hasWeekAhead`.
- [x] `ChangeScheduleModel` (`pills`, `rows`, `note`, `choose(_:)`, `save()`, `failure`), `DayPill`, `ScheduleRow`.
- [x] `ProgramOverviewModel`: `schedule`, `canChangeSchedule`, `changeSchedule()`, `scheduleSaves`; `refresh()` reaches an open sheet.
- [x] Tests: `ProgramOverviewScheduleTests` (the sheet through the overview, the tiles after a choice), `DesignedStateTests`.

### Task 5: The sheet (`Screens`), the state and its picture

- [x] Tokens `pill-text`, `pill-text-picked`; `make generate`; `design/README.md`'s list.
- [x] `PickPill` (`DesignSystem/`), `ChangeScheduleSheet` (`ProgramOverview/`), the menu's item, `.sheet(item:)`, the haptic.
- [x] `DesignedState.overviewSchedule`; `make snapshots-record` on a fresh boot; `make compare STATE=overview.schedule`; open the image.

### Task 6: The journey

- [x] Extend `ProgramOverviewJourneyTests`: ••• › Change schedule, a pill, Your week changed, Save, the next week's day on the overview. No new launch.
- [x] `make steady ONLY=ApexUITests/ProgramOverviewJourneyTests`, ten in a row, the times in the pull request.

### Task 7: Docs, review, merge

- [x] `AGENTS.md` (Map, "Data", "A program's two screens", "Where tests go", "Keeping it fast"), `CLAUDE.md` ("Where we are"), the roadmap's tick.
- [x] `ios-verifier` for the evidence, a fresh reviewer (who reads `v5`), fixes, push, `make gate`, `checks`, merge.
- [x] `make compare` for every overview state on the merged code; the hand-off note; the report to the lead.

## What did not go as planned

- **The review found two cases where the sheet said one thing and Save did another,** both in the arithmetic and neither in a test. (1) A choice on the day of a resume was treated as made during the pause, applied before it as of the day of the pause: it rewound the week he had come back to, and the sheet's "Starts next week" named a day a week later than what Save made. Now a choice on the day of the resume comes after it. (2) "The day the next week would have opened" was read back from the weekdays of the two weeks, which holds only while earlier choices in that week moved it by less than seven days; a choice inside the days added can move it seven or more, and a third choice then stacked on the second. On a day that already had a choice, storage replaced the row where the sheet had appended, so the two disagreed. Now a week keeps how many days such choices have moved it (`PlacedWeek.daysChosen`). The reviewer found both by porting the arithmetic to a script and fuzzing it.
- **Taken from the review, minor:** the line reads "Your week starts on Monday now." only when Save has nothing to change, and is the dated one otherwise (default 5 was rewritten); an open sheet closes when the day moves into the run's last week; the test of an ended run now fails without the write's join condition; `v5` lists its seven weekdays itself, where it took them from `Weekday`'s cases in code (the SQL is byte for byte the same); two stale comments; "by up to six days" now says when it can be more.
- **From the reviewer's second pass, taken:** a phone whose date went back across a resume dated a choice inside the pause, where it counted from the week he had paused in while the sheet spoke of the week he was in. The write and `choosing(_:on:)` now hold a choice to the run's last resume as well.
- **Not taken:** `choosing(_:on:)` still appends where storage replaces a day's row. With `daysChosen` both give the same weeks (`aChoiceAddedToADayThatHasOneGivesTheWeeksOfThatChoiceAlone`), so dropping the day's earlier choice there would be a second copy of storage's rule for no difference in what is shown.
- **The journey was planned to prove the write with the overview's own read, and does,** but its time could not be judged in the gate: two other workers shared the Mac all morning, and every journey ran 1.5 to 4 s slower there than in the 2c note. Alone, on a Mac calm for three minutes, it took 11.0 to 11.3 s ten times (9.7 before).
- **`main` moved under the branch** (pull request 126: the sheet's solid fill): merged in, and the sheet's picture recorded again for that one reason.
- **The haptic needed nothing beyond SwiftUI,** so it is built, as the lead's brief allowed; the hand-off note's own instruction ("build the sheet without it") was the earlier one.
- **No `ChangeScheduleModelTests` file:** the sheet's model is only ever made by the overview's, so its tests go through the overview on Home's path (`ProgramOverviewScheduleTests`), as the pause's do.
