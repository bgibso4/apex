# The program overview · Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The active program opens its overview from Home's card and from its card in Programs: the top card (the week the run is in, the bars with progress, the day tiles, Started and Ends), Weeks (This week, then every week with its dates), Progression (each main lift's work this week, its sheet with this week tinted, the blocks with where each stands), and ••• with Browse programs.

**Architecture:** The preview is the overview in another state (overview-decisions, turn 11), so what the two share becomes one piece instead of two copies: `ProgramContentModel` holds the tab, the weeks, the Progression and the open sheet for a program, with or without a run, and `ProgramPage` draws it under whatever top card a screen gives it. `ProgramPreviewModel` keeps Start; the new `ProgramOverviewModel` holds the run's top card and the menu. `Training` gains the dates of a run's weeks and sessions, all worked out from `program_run.started_on` as the tables hold it today. Nothing is written and no table changes.

**Tech Stack:** SwiftUI, Observation, Swift Testing (Mac tests), XCTest (four pictures, one new journey, one journey rerouted). No new package, framework or migration.

**Spec:** `apex-ios/docs/roadmap.md` segment 2; `docs/superpowers/handoff.md` (repo root), "Do now"; `design/export/APEX README.md`, "Lists, search, filters" › Program overview, Program actions, Program screens motion; `design/export/overview-decisions.md` turns 1 to 22; the reference build `design/export/app/program.dc.html`. Rules: `apex-ios/AGENTS.md` ("Data", "Pushed screens and motion"). The lead's brief of 2026-11-29: build the weeks on what the tables hold today; choosing the start date, a program scheduled but not begun, entering an est. 1RM and where weeks begin after a mid-week start are open with Ben (issues 111 and 113) and are not built.

## Scope: segment 2 is five pull requests

The hand-off note and the lead asked for a split if the plan showed more than one pull request. It shows five. This plan is the first.

| Part | What | Why it is its own pull request |
|---|---|---|
| **2a · this plan** | The overview, read only: top card, Weeks, Progression, the lift and block sheets, ••• with Browse programs. Home's card and Programs' active card open it | The screen every later part hangs its action on. No write, no migration |
| 2b | **End program:** the system dialog, `ended_on` written on the run, Home's "No Active Program" naming what ended from storage (`HomeModel.lastEnded` is handed in today) | The first write after Start. Its landing place, the Program summary, is segment 15: until then End lands on Home, a default Ben must see |
| 2c | **Pause and resume:** the dialog, the paused card on the overview, the grey current week, Ends "—", undated sessions, the menu's Resume program; the rule of turn 19 as arithmetic | A new table and the one real algorithm of the segment (below) |
| 2d | **Change schedule:** the content-height sheet, seven pills, Your week, "Starts next week", Save | A second new record, and it changes what a session's weekday is |
| 2e, or with segment 4 | **A session's preview** | The overview demo does not wire it ("Opens the session preview" is a note). Its design is the Workout tab's (`Workout Landing Demo`), and it needs every session's exercises, which no program holds yet (hand-off note, "Left from 1c"). Recommended: build it with segment 4, where its mock is |

Each of 2b to 2d is a data decision made by the worker that builds it, by `AGENTS.md`, "Data" (a table is designed with the first screen that stores the data). What this plan's worker would propose, for that worker to weigh:

- **2b, End.** No migration: `ended_on` is there. `ProgramsStorage.endRun(on:)` sets it on the run that has not ended. A second read, the run that ended last (`ORDER BY ended_on DESC, created_at DESC, id DESC`), feeds Home's line; a clock is not an order, and this only names a program, so the rule in "Data" allows it.
- **2c, Pause.** A table of what Ben did, never of what follows from it: `program_pause` (`id`, `run_id REFERENCES program_run`, `paused_on` and `resumed_on` as dates, `created_at`, `updated_at`), with an index refusing a second pause not yet resumed on one run. The shift is derived: the session he left off is the first one planned on or after `paused_on`; it comes back on its own weekday, the first time that weekday comes round on or after `resumed_on`; every later session moves by the same whole weeks. With session records (segment 5) "left off" becomes "first not done", and no row changes. `ProgramRun`'s three date functions (Task 1) are the one place that learns it.
- **2d, Change schedule.** Also what Ben chose, not its consequence: `program_week_start` (`id`, `run_id`, the weekday, the day it was chosen, the timestamps). The demo's rule: the week in progress stays, the next week opens on the first such weekday on or after the day it would have, and every session keeps its place in the week, so each moves by the same number of days. Same three functions.
- **Mock tooling for 2c and 2d.** Their designed states sit behind the ••• button, which shows no text, and `make mocks` taps by text. `scripts/mock-frame.html` needs a way to tap it before either state can have a picture.

## What the tables hold today, and what each of Ben's open answers would change

The overview's weeks come from one fact, `program_run.started_on`: week 1 is that day and the six after it (`ProgramRun.week(on:of:)`, from 1b), and each session sits on its weekday inside those seven days. Three functions in `Training/ProgramRun.swift` hold all of it (Task 1): `firstDay(ofWeek:)`, `lastDay(of:)`, `sessions(inWeek:of:)`.

| Open with Ben | What would change |
|---|---|
| Choosing the start date (issue 111) | Nothing in the overview for a run that has begun. A run whose first day is ahead reaches the state below. `currentRun()` then needs today's date (hand-off note, "A run that starts in the future") |
| A program scheduled but not begun | Today the overview of a run before its first day reads "Starts Aug 3 · 11 weeks", every bar upcoming, no This week. It cannot be reached in the real app (Start begins today) except by a phone whose date moved back. His mock replaces that default, here and on Home and Programs |
| Entering an est. 1RM | Every lift in the real app reads in percentages until then ("4×8 this week · 79%"). When a screen writes one, an open overview or preview must read again: `ProgramContentModel` reads the est. 1RMs once, when it is made |
| Where weeks begin after a mid-week start (issue 113) | Today (c) below. (a) A program can only start on its week's first day: the three functions stand, Start changes. (b) Week 1 is the rest of that week: `firstDay(ofWeek:)` and `week(on:of:)` cut week 1 short at the program's week start, `sessions(inWeek:of:)` drops week 1's sessions before the start day, and the end comes earlier. (c) Weeks run from the start day: nothing changes, and a week's list opens on the start day while the day tiles open on Sunday, as now |

## Global Constraints

- Every hard rule in `apex-ios/AGENTS.md` holds: tokens only (a measurement with no token is a named private constant citing its design source), no shadows, no accessibility work (an identifier only where a journey needs one), middots in copy and never em dashes, one primary type per file, `package` access between modules and `public` only for what the app or tests use, `os.Logger`, `try?` only with a comment, Swift Testing for Mac tests.
- Every pushed screen is built on `PushedPage`; it sets no navigation title and no content-top of its own. Anything that moves on arrival goes through `Arrives`.
- No table, migration or write. `Store` does not change.
- None of Ben's numbers is written into code. The designed states use the demo's sample numbers (368, 272, 413) on the demo's sample program.
- A week opens on the day its program says (Ben, 2026-11-29: Sunday), so the day tiles read S M T W T F S where the mock draws Monday first.
- Only `Screens` imports SwiftUI or UIKit.
- No lint config, hook config, test tolerance or time limit changes. A journey may take 20 s, a picture test 2 s for each state.
- Only `apex-ios/` and `docs/superpowers/handoff.md` change. Nothing under `apex-rn/`.
- Where a demo and `APEX README.md` differ, the README wins: section gap 24, label 8 above its card, card padding 14 × 16, 12 px text is 12/500.
- Behaviour is proved on the Mac through the models. Pictures prove appearance, the journeys prove wiring.
- The four preview pictures must match their references unchanged: the refactor moves code, not pixels.

## Defaults taken (each goes in the report under NEEDS BEN)

1. **Nothing in the overview says a session is done.** No table records one until segment 5. So: no "2 of 5 done" beside This week, no ✓ on a session, no "5 of 5 ✓" on a past week (it shows its first day, as a week ahead does), no "12 of 25 sessions" and no bar on the current block's row, and no So far on a block's sheet. Each arrives with the session tables.
2. **What is behind you is grey, by the calendar.** A past week's bar, its title in Weeks, its row in a lift's sheet, and a past day's session name are drawn in the mock's grey. The mock's grey means done; here it means the day has passed. A session missed is designed with the Workout tab (segment 4).
3. **No session length.** The mock draws "45 min" at the right of a session ahead; Ben's programs state none (issue 111, item 7). Today's session reads "Today"; the others show nothing there.
4. **A session's row opens nothing.** The session preview is not in this pull request (Scope).
5. **The Accessories row opens nothing,** as in the preview. Its sheet lists each accessory with this week's sets and weight and the change since the program started: exercises no program holds yet, and weights nobody has logged.
6. **••• holds Browse programs alone.** Change schedule, Pause program and End program join it with 2b to 2d. A menu item that did nothing would be worse than one not there yet.
7. **Browse programs pushes Programs over the overview.** The active program's card there goes back to the overview under it and never stacks a second one.
8. **A run before its first day or past its last week** has no "Week N": the top card reads "Starts Aug 3 · 11 weeks" or "Finished · 11 weeks", and there is no This week. Program complete is segment 7; scheduled-not-begun waits for Ben's mock.
9. **A lift's line with no est. 1RM:** "This week 4×8 · 79%". A week that tests reads "Heavy single this week".
10. **The lift sheet in the overview shows no percentage beside a weight,** as its mock draws it; the preview's does (15c). A block's label there carries the sets and reps alone ("4×8 → 4×6"), as its mock.
11. **A block's row:** "Week 3 of 5" in blue for the block the run is in, "Starts Sep 7" for one ahead (both the mock's), "Ended Sep 6" for one behind, which the mock does not draw. Its sheet carries the same words at the right of The plan, and its Weeks row gains the dates ("6–9 · Sep 7 – Oct 4").
12. **The step line with its dot is 120 pt wide,** the overview demo's; the preview's, with no dot, stays 96. The dot sits in the middle of this week's step.
13. **Type from the scale:** "Week 3" is `readout` (24/800, the demo's size), "of 11 · Hypertrophy" `record-value` (15/700). The tint behind this week's row in a lift's sheet is `accent-tint` (10%), where the demo draws 8%.
14. **The fourth main lift of the demo, Weighted Pull-up, is drawn in percentages.** The demo plans it in added weight ("+29 lb"), which no lift of Ben's programs has and the app does not model. In the pictures it is the lift with no est. 1RM.
15. **The app left open overnight on the overview** reads the day again when it comes back, as Home does.

## Review Focus

1. **The day changes under an open overview.** Expected: "Today", the week and the bars move when the app comes back. Pinned in Task 4.
2. **A run before its first day, or past its last week.** Expected: no crash, no This week, the default headline. Pinned in Tasks 1 to 3.
3. **The read of the est. 1RMs fails.** Expected: Progression's lifts show the failure; Weeks, the top card and the Blocks rows stay. Pinned in Task 3.
4. **A run started in the middle of its program's week** (the sample's run starts on a Monday, its week opens on Sunday). Expected: a week lists its sessions in date order, each on a day inside that week. Pinned in Task 1.
5. **The active program opened twice** (its Programs card with the overview already under it, or a fast double tap on Home's card). Expected: one overview on the path. Pinned in Task 4.

---

### Task 0: The numbers before

- [x] `make setup`; `make fast` and three `make gate-tests` on main's code, `uptime` beside each. Record in "What changed against this plan while it was built".

### Task 1: The dates of a run

**Files:** modify `Sources/Core/Day.swift`, `Sources/Training/ProgramRun.swift`, `Sources/Training/Program.swift`; create `Sources/Training/ScheduledSession.swift`; tests in `Tests/CoreTests/DayTests.swift`, `Tests/TrainingTests/ProgramRunTests.swift`, `Tests/TrainingTests/BuiltInProgramsTests.swift`.

**Produces:**
- `Day.adding(days: Int) -> Day`, `Day.weekday: Weekday`, `Day.formatted(_ style: Date.FormatStyle) -> String` (the style is read on the day's own calendar, GMT).
- `Program.blockIndex(ofWeek number: Int) -> Int?`: the block that holds the week, nil for a number that is no week's.
- `ProgramRun.firstDay(ofWeek number: Int) -> Day`, `ProgramRun.lastDay(of program: Program) -> Day`, `ProgramRun.sessions(inWeek number: Int, of program: Program) -> [ScheduledSession]`, in date order, two sessions on one day in the order written.
- `ScheduledSession { session: Program.Session, day: Day }`.

- [x] Tests first: 2026-08-03 is a Monday; `adding(days: 77)` of it is 2026-10-19; a negative count; `formatted(.dateTime.month(.abbreviated).day())` reads "Aug 3" whatever the machine's zone. A run from 2026-08-03 of an 11-week program: week 3 opens 08-17, the last day is 10-18. Review Focus 4: a program with sessions Sunday to Friday started on a Wednesday lists week 1 as Wed, Thu, Fri, Sun, Mon, Tue with their dates, all within the seven days. `blockIndex(ofWeek:)` for 1, 5, 6, 11, and nil for 0 and 12.
- [x] Implement; `make fast`; commit.

### Task 2: What the two screens share gets its own names

A move with no change in behaviour. `git mv`, then the new names.

**Files:**
- `ScreenModels/ProgramPreview/` → `ScreenModels/Program/` for `PreviewTab` (→ `ProgramTab`), `PreviewBlock` (→ `WeeksBlock`), `PreviewProgression` (→ `ProgramProgression`), `PreviewSheet` (→ `ProgramSheet`), `LiftPlan`, `BlockPlan`, `DayTile`, `ProgressionText`. `ProgramPreviewModel` and `StartQuestion` stay.
- `Screens/ProgramPreview/` → `Screens/Program/` for `PreviewBlockCard` (→ `WeeksBlockCard`), `PreviewProgressionView` (→ `ProgressionView`), `PreviewRow` (→ `ProgressionRow`), `LiftSheet`, `BlockSheet`. `ProgramPreviewScreen`, `PreviewTopCard`, `StartBar` stay.
- Create `ScreenModels/Program/ProgramContentModel.swift`, `Screens/Program/ProgramPage.swift`.
- `scripts/test-map.txt`: rows for the two new folders.

**Produces:**
- `ProgramContentModel` (`@Observable public final class`): `tab`, `blocks: [WeeksBlock]`, `openWeeks`, `toggle(week:)`, `progression: Loaded<ProgramProgression>`, `sheet: ProgramSheet?`, `open(lift:)`, `open(block:)`. `init(program:storage:)` reads the est. 1RMs once and logs a failure. `ProgramPreviewModel` holds one as `content` and loses those members.
- `ProgramPage<TopCard: View>(title:content:topCard:)`: `PushedPage` holding the top card, the switch, the chosen half sliding in, and the sheets.

- [x] Move and rename; the preview's tests read `model.content.…`; `DesignedState` likewise.
- [x] `make fast`, `make build`, `make lint`; `make affected`: the four preview pictures match unchanged, both journeys pass. Commit.

### Task 3: A program's content with a run

**Files:** create `ScreenModels/Program/RunProgress.swift`, `SessionLine.swift`, `BlockRow.swift`, `ScreenModels/DayNames.swift`; modify `WeeksBlock`, `ProgramProgression`, `LiftPlan`, `BlockPlan`, `ProgressionText`, `ProgramContentModel`, `Programs/ProgramCard.swift`; tests beside each (`RunProgressTests`, `WeeksBlockTests`, `ProgramProgressionTests` (the renamed `PreviewProgressionTests`), `LiftPlanTests`, `BlockPlanTests`, `ProgramContentModelTests`).

**Produces:**
- `RunProgress(run:of:on:)`: `week: Int?`; `fill(ofWeek:) -> WeekBar.Fill` (before the first day every week is upcoming, past the last every week done); `blockLine(ofBlock:) -> String` ("Week 3 of 5", "Starts Sep 7", "Ended Sep 6"); `isCurrent(block:)`. `ProgramCard` takes its bars' fills from it, and its private `fill` goes.
- `Day.monthAndDay` ("Aug 3") and `Day.weekdayAndDay` ("Mon 17"), English as the app is.
- `SessionLine { day, name, note: String?, isPast: Bool }` (was `PreviewBlock.Session`). `WeeksBlock.Week` gains `fill`. `WeeksBlock.all(of:progress:)`: with a run a week's note is "This week" or its first day, and its sessions carry their dates.
- `ProgramContentModel.thisWeek: [SessionLine]?` (nil with no run or outside its weeks), `blockRows: [BlockRow]` (`id`, `name`, `line`, `isCurrent`; the preview's line is "Weeks 1–4"), `init(program:storage:progress:)`, `show(_ progress: RunProgress?)`. With a run no week is open at first; a preview opens week 1.
- `ProgramProgression.init(of:maxes:progress:)`: `LiftRow.currentStep: Int?`; the line "This week 4×7 · 260 lb" in a week of the run, the span outside one; the note "Planned weight"; the Accessories line "This block 3×10–12 · step up when easy".
- `LiftPlan.init(of:in:max:progress:)`: `Row.fill`; "Planned in Pillars · …"; block notes as sets and reps; no percentage beside pounds.
- `BlockPlan.init?(ofBlock:in:progress:)`: `note: String?`; the Weeks row with dates.

- [x] Tests first, on the demo's sample (Pillars from 2026-08-03, today 2026-08-20): This week is Mon 17, Tue 18, Thu 20 "Today", Fri 21, Sat 22, the first two past; week 3's note "This week", week 4's "Aug 24", week 1's "Aug 3" and grey; Back Squat "This week 4×7 · 260 lb" with `currentStep` 2; a lift with no est. 1RM in percentages; a test week; the Accessories line; block rows "Week 3 of 5", "Starts Sep 7", "Starts Oct 5", and "Ended Sep 6" on a later day; the lift sheet's week 3 current and weeks 1 and 2 done; the block sheet "6–9 · Sep 7 – Oct 4" and "Starts Sep 7". Review Focus 2: the day before the run and the day after it. Review Focus 3: with `FailingStorage`, `progression` is `.failed` and `blocks`, `thisWeek`, `blockRows` are still there. `show(_:)` on the next day moves "Today" and keeps the tab and the open weeks.
- [x] Implement; `make fast`; the preview's tests still pass untouched; commit.

### Task 4: The overview's model, and the way in

**Files:** create `ScreenModels/ProgramOverview/ProgramOverviewModel.swift`, `OverviewCard.swift`; modify `Programs/ProgramsModel.swift`, `Home/HomeModel.swift`, `Home/HomeDestination.swift`; tests `OverviewCardTests`, `ProgramOverviewModelTests`, and in `ProgramsModelTests`, `HomeModelTests`.

**Produces:**
- `OverviewCard { headline, note, bars, days, stats }` from a `RunProgress`: "Week 3" / "of 11 · Hypertrophy"; Started "Aug 3", Ends "Oct 18".
- `ProgramOverviewModel` (`@Observable public final class`, `Hashable` by identity as the preview's model is): `title`, `card`, `content`, `refresh()`, `browsePrograms()`.
- `ProgramsModel.overview(browse:) -> ProgramOverviewModel?`: of the program its last read found active; nil with none.
- `HomeDestination.overview(ProgramOverviewModel)`. `HomeModel.openOverview()` (Home's card), `HomeModel.open(program:)` (a card in Programs: the active one its overview, another its preview; replaces `openPreview(of:)`), and `refresh()` also refreshes an overview on the path.

- [x] Tests first: the card on the sample day, the day before the run, the day after it. Review Focus 1: `refresh()` after the day moves to 08-24 gives "Week 4" and a new This week. `overview` is nil with no run. Home: the card opens the overview; Browse programs puts Programs over it; Review Focus 5: the active card in Programs then leaves one overview on the path, and `openOverview()` twice leaves one; another card still opens its preview; Start from there clears the path.
- [x] Implement; `make fast`; commit.

### Task 5: The screen

**Files:** create `Screens/ProgramOverview/ProgramOverviewScreen.swift`, `OverviewTopCard.swift`, `Screens/Program/WeeksView.swift`, `SessionRow.swift`; modify `WeeksBlockCard`, `ProgressionView`, `LiftSheet`, `BlockSheet`, `DesignSystem/StepLine.swift`, `Home/HomeScreen.swift`, `Programs/ProgramsScreen.swift`; `TestSupport/SamplePrograms.swift`, `DesignedState.swift`; `design/states.json`, `design/mocks/overview.*.png`; `SnapshotTests/OverviewPictureTests.swift`; `scripts/test-map.txt`.

- [x] The sample Pillars gains the demo's main lifts and block facts: every week's sets, reps and percentage chosen so each weight is the demo's (a Mac test compares all 33 with the demo's numbers).
- [x] Four designed states: `overview.weeks`, `overview.progression`, `overview.lift` (Back Squat), `overview.block` (Strength: the block the run is in would show So far, which is not built). `make mocks` for each, three renders each the same.
- [x] The views. ••• is the system's menu on a toolbar button titled "More"; a session's row and a week's row share `SessionRow`.
- [x] `make build`, `make lint`; record the four pictures on a fresh simulator; `make compare` each and open the image; `make affected`. Commit.

### Task 6: The journeys

**Files:** create `UITests/ProgramOverviewJourneyTests.swift`; modify `UITests/StartProgramJourneyTests.swift`; `scripts/test-map.txt`.

- [x] `ProgramOverviewJourneyTests`: fresh data; start Pillars; Home's card opens the overview ("Week 1", This week); a week opens to its sessions; Progression reads Back Squat "This week 4×8 · 75%" and its sheet "Planned in Pillars · no est. 1RM yet"; ••• › Browse programs opens Programs; the active card goes back to the overview.
- [x] `StartProgramJourneyTests` reaches Programs for its second program through the overview's menu.
- [x] `make steady ONLY=ApexUITests/ProgramOverviewJourneyTests` and the same for the start journey: ten in a row each, times in the pull request. Commit.

### Task 7: Docs, evidence, review, merge

- [x] `AGENTS.md` (the map, the journeys, the picture classes), `CLAUDE.md` "Where we are", `design/README.md` where it counts states, the roadmap's rows 2a to 2e, this plan's last section.
- [x] One `ios-verifier` for the evidence, one fresh reviewer; take what holds.
- [x] Push, `make gate`, CI `checks`; merge on both green; delete the branch; rewrite the hand-off note; report to the lead. (Pull request 118. This box is ticked in the commit the gate and CI test: their results are on the pull request and in the report to the lead.)

## What changed against this plan while it was built

**The numbers before** (Task 0), Ben's Mac, 2026-11-29, main at fd2e6aa in this worktree: `make fast` 196 passing lines; `make gate-tests` three times, 11 tests each, 36.4 s, 32.3 s and 28.6 s of test time (the first three runs of a new simulator; `uptime` read 3 before the first and 70 to 200 after each, the runs' own load).

- **The content model computes what it shows.** The plan gave `ProgramContentModel` stored lists and a `show(_:)` that re-made them. It keeps the run's progress and the est. 1RMs and makes `thisWeek`, `blocks`, `blockRows` and `progression` from them when asked: a new day is one assignment, and nothing can be stale.
- **`BlockRow` is made from the Weeks list** (`BlockRow.all(of:progress:)` takes the blocks), not from the program again: a preview's line is that list's own "Weeks 1–4".
- **The lift sheet's tint rounds its own corners.** Clipping the card to its shape, the first way, changed the preview's lift sheet by enough to fail its picture. The tinted row is an `UnevenRoundedRectangle` that takes the card's radius where it is the card's first or last row; `preview.lift` matches its reference unchanged.
- **The sample program came before the screen.** Task 5's first step (the sample Pillars with the demo's lifts) moved to Task 3, whose tests are written on it; the designed states, their picture class and the test-map rows moved to Task 4, because `TestSupport` is in the Mac build.
- **`SessionLine` and `OverviewCard` have `package` inits** and `RunProgress` is `package`: the Mac tests build them directly.
- **A block's sheet keeps the preview's wording for its main lifts** ("5×5 · 75% → 5×3 · 82%"), where the overview demo's sample reads "5×5 → 5×3". One wording for the row; default 16 below.
- **A sixteenth default:** on a block's sheet the Main lifts row reads as the preview's does, with the percentages, in both states.
- **A seventeenth, found by the reviewer:** the lift sheet's last block reads "4×2 → 1×1" where the mock's label reads "4×2 → TEST". The demo's own week 11 row is "1×1 · 350 lb", a planned single, so the sample plans it and the label follows the rows.
- **Tests were written before the code of each task, and first run with it:** a new function's test cannot fail before the function exists except by not compiling, and that was the red seen. Afterwards five rules were broken on purpose, one at a time, and the Mac tests failed each time: weeks read as done before the run begins; today counts as a day behind; the active card stacks a second overview; a week's sessions leave date order; Home's refresh does not reach an open overview.
- **Both journeys passed on their first run, and ten in a row.** `ProgramOverviewJourneyTests`: 9.1, 10.8, 8.9, 9.0, 9.0, 11.0, 9.0, 8.9, 11.0, 8.9 s. `StartProgramJourneyTests`: 12.9, 13.2, 12.7, 12.8, 14.7, 12.9, 14.8, 12.7, 14.7, 14.9 s.
- **Some runs are 2 s longer, and the 2 s is the app's launch.** In the slowest start run the step "Open com.cadre.apex" took 6.1 s and its second launch 3.7 s; every tap after it took about 0.35 s, the new ones through the menu included. A control, `AppJourneyTests`, which this branch does not touch, ran ten times straight after: 10.1, 10.0, 10.0, 9.9, 10.1, 9.9, 11.8, 9.9, 9.9, 10.0 s, one launch stalled the same way. In pull request 116 the same two journeys held within 0.2 s. So a launch on this Mac stalled about 2 s in roughly one launch in five this evening, on old code and new. Not found: why. `uptime` read 6 to 8 before each set.

**The evidence** (the `ios-verifier` agent, at ca12cf1, before the review's changes; `uptime` 2.6 to 2.9 before each run): `make build` succeeded; `make fast` 257 passing lines; `make lint` clean; `make gate-tests` three times, 13 passed each, 42.0, 41.8 and 42.1 s of test time (the start journey 13.4 to 13.6 s, the first journey and the overview's 9.7 s each, the two picture classes 3.6 to 3.7 s each); `make ci-checks` green in 64 s. After the review's changes: `make fast` 263 passing lines, `make affected` 13 passed in 41.9 s, `make unused` clean.

**The review** (a fresh agent, reading only). Nothing Critical. Two Important, both taken, each with a test that failed first:

- **An open sheet went stale when the day changed.** `show(_:)` moved everything the content computes and left the one stored value, the sheet, as it was made: last week tinted over a page that had moved on. It now makes the open sheet again, in place. Not seen on a screen: that the system's sheet redraws for a new value with the same id is taken from how `sheet(item:)` is documented.
- **A read that failed left the overview up.** Home's refresh read again, then refreshed an open overview from the run the overview held, whatever the read had found: a failure under it would not have shown. An overview now leaves the path when the read no longer finds its run (it failed, or the app is on another), and Home says what the read found. This is also what End program needs in 2b.

Also taken: a week's last day has one home (`ProgramRun.lastDay(ofWeek:)`, where `RunProgress` had worked a block's out for itself); a weekday's sessions have one (`Program.sessions(on:)`, where the Weeks list and the run each filtered); a function that returns a colour is no longer named for a weight; default 17 above. Not taken:

- **The overview's model and its content each hold the run's progress,** and `refresh()` keeps them in step. The content's is optional, a preview having none, so the card would have to unwrap it.
- **A program is passed beside a progress that already holds it** (`WeeksBlock.all`, `ProgramProgression`, `LiftPlan`, `BlockPlan`, `ProgramCard.Block.all`): a pair that disagreed would compile. Each has one caller, which passes the same program. Taking the program out of `RunProgress` is the fix, when a second caller appears.
- **`WeekBar.Fill.done` means "behind the run by the calendar"**, as it has since 1a, while a session calls the same fact `isPast`. With nothing saying done, `past` would be the truer name; the rename touches the bars and their tests, and waits for the segment that records a session, which will need both words.
- **The tint's rounded corners have no picture:** `overview.lift` tints week 3, a middle row. The first row was seen once, in the screenshot of the real app in week 1.
- **The step line is 120 pt wide only while it has a dot,** so an overview outside its run's weeks draws the preview's 96. Both such states are undesigned.
- **Nothing proves the screen's `onAppear` refresh:** removed, no test fails. It is Programs' pattern.
- **`openOverview()` goes back to any overview on the path** without asking whose it is. After a refresh that is always the active run's; 2b should keep it so when End takes a run away.

