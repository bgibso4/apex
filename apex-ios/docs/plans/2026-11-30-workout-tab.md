# The Workout tab at rest, and a session's preview (segments 4 and 2e) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. The session that wrote it executes it (the lead's brief, 2026-11-30).

**Goal:** Every session of a program holds its exercises; a session's row in a program's Weeks opens its preview; the Workout tab shows this week, the day picked on its strip, and that day's session laid out.

**Architecture:** `Training` gains what a session is made of (exercises with their work in every week, supersets, warm-up and post-workout protocols) and one function that answers "what does this session ask in week N". `ScreenModels/Session/` turns that into the preview's rows once (`SessionPlan`), and two screens draw it with one view: the pushed preview (`SessionPreviewModel`, on `PushedPage`) and the Workout tab (`WorkoutModel`, on `TabPage`). The tab reads the run from Programs' one read, as Home does, and lists its days from `ProgramRun.sessions(of:)`.

**Tech Stack:** Swift 6, SwiftUI (iOS 27), the `ApexKit` package's modules. No new package, framework, table or migration.

**Spec:** `apex-ios/design/export/Workout Landing Demo.dc.html` (phone-only: `app/workout.dc.html`), `workout-decisions.md` (turns 1 to 11, "where it stands", the landing reference build, turns 22 and 23), `workout-notes.md` ("The Workout tab at rest"), `APEX README.md` (Week circles; Workout tab, session preview; Large titles), `calendar-decisions.md` turn 8a and `app/calendar.dc.html` (the pushed preview page), `overview-decisions.md` ("a session previews"). Ben's own programs: `apex-rn/src/data/*.json`, read only.

## Scope: two pull requests, in this order

| # | Branch | What |
|---|---|---|
| A | `feat/ios-session-preview` (cut from `main`) | **Every session's exercises, and a session's preview (2e).** The data needs a first use in the app or the dead-code scan fails, so it comes with the smallest screen that shows it: the pushed preview, opened from a session's row in a program's Weeks (the overview and the program preview). Home's Today gains its line ("6 exercises") |
| B | `feat/ios-workout-tab` (this worktree's branch, on top of A once A merges) | **The Workout tab at rest.** The strip, the day card by state, the rest day, the session laid out, no program, paused, past the last week. Home's Start Workout and Preview session land on today. The docs, the roadmap's ticks, the hand-off note |

**Not built, and why:**

| Not there | Why |
|---|---|
| Starting a workout. Start Workout and Do this today are drawn and do nothing | Segment 5. NEEDS BEN: what they do meanwhile |
| A done session: the moss tick, "· Done", View session, What you did, the PR tag, "Done Tue, Aug 18" | Nothing records a session until segment 5 |
| A missed session: the dashed ring, "· Not logged" | The same rule Home and the overview follow (`AGENTS.md`: nothing says done or missed until a session is recorded). A past session reads as planned, with Do this today. Default 3 |
| Logged today, Logged that day, Also logged today | Session and cardio records: segments 5 and later |
| A weight on an accessory's row ("4 × 8 · 165 lb") | The design fills it from his own last session (workout-decisions, Review: "no estimates"). No session is recorded, and his definitions' starting weights are his numbers, which never go into code |
| A session's length ("about 55 min") | Ben: never shown beside a session |
| Exercise notes, per-side marks, the conditioning finisher, a protocol's steps | The preview's row is a name and an amount (workout-decisions, Locked 2026-11-21). The live workout (segment 5) and Exercise detail (13) are where they would show |
| The strip's day marker sliding, the day's content sliding in from the side, Start Workout's fade-through, today's tick popping | The slide between days is built (it answers a tap; `slidesIn`). The rest belongs to segment 5's flow (w15, w20) |
| Start date, est. 1RM entry, a program scheduled but not begun, the Accessories sheet, the failure screen, Settings, Log a workout without a program | Ben's mocks to come |

`PushedPage`, `TabPage`, `SheetFrame`, `BlockBars` and the confirmations are not changed. Issues 113, 121 and 131 are left as they are.

## Decisions

1. **`Lift` becomes `Exercise`** (a whole-word rename, first commit of A). A session lists runs, planks and carries beside lifts, and one thing known by an id and a name must not have two types. `MainLift` keeps its name and gains nothing; its property `lift` stays (it is one). `estimated_max` and its SQL do not change.
2. **A session holds slots.** `Program.Session.slots: [ExerciseSlot]`, each `.single(SessionExercise)` or `.superset([SessionExercise])`; `exercises` is the flat list (a superset's members each count: workout-notes). A `SessionExercise` is an `Exercise` and its plan: `.mainLift` (its work is the program's `MainLift`'s, stated once) or `.weeks([SetWork], isAccessory: Bool)`, one `SetWork` a week of the program. `SetWork` is sets of an `Amount`: `.reps(Int)`, `.seconds(Int)`, `.meters(Int)`.
3. **The RPE a main lift aims at is the week's**, as Ben's definitions state it (each block's main-lift scheme, the same for every main lift): `Program.Week.mainLiftRPE: Int?`, given to `Block` as `mainLiftRPE: [Int]`. His ranges ("7-8") are held by their top, which is the cap the row shows ("RPE ≤ 8").
4. **One function resolves a week:** `Program.planned(_ session: Session, inWeek number: Int) -> [PlannedSlot]`, each slot's `PlannedExercise` holding the exercise, `sets`, `amount` (nil for a test week), `percent` and `rpeCap`. A main lift takes its percent from `mainLifts` and its cap from the week; an accessory takes the block's `rpeCap`, and none in a deload week (his deloads state none; the progression prompt is silent there); anything else has no cap.
5. **A program counts its accessories from its sessions** (`accessoryCount` becomes computed; the stored numbers 15, 17 and 18 must come out the same, and the samples' 8).
6. **Warm-up and post-workout are protocols**: `TrainingProtocol(name:minutes:detail:)`. A row's right side is `detail` in the program's words ("8 exercises", "Pick 3 to 5"), or its minutes ("3 min"). Ben's programs state warm-ups for every session and no post-workout protocol, so his sessions show no Post-workout section (a section shows only when it has rows); the sample program has the demo's two.
7. **The preview's rows are made once**: `SessionPlan` (ScreenModels/Session/): `count` ("6 exercises", nil with none) and `sections: [PlanSection]`. A row: name, amount ("4 × 8", "4 × 8 · 260 lb", "30 min", "3 × 30 sec", "3 × 60 m"), and the line under it ("75% · RPE ≤ 7", "RPE ≤ 8"). A main lift's weight is `PlannedWeight` of its est. 1RM; with none the row has no weight and still says its percentage. A superset whose members share their sets reads "Superset · 3 rounds" with each row's amount for one round ("8", "30 sec"); when they differ the label has no rounds and each row keeps its own sets.
8. **A session's preview is a pushed page on Home's path** (`HomeDestination.session(SessionPreviewModel)`), as Calendar's 8a draws it: the date as the title, the day's card with no button, the lists. `SessionLine` gains an id (`week`, `index` in that week) and `ProgramContentModel.preview(of:)` makes the model; the overview and the program preview both open it. With no run the title is "Week 4" and the card's eyebrow "Week 4 · Hypertrophy".
9. **The Workout tab's model reads Programs' read**: `WorkoutModel(programs:)`, held by `AppModel` beside Home, over the same `ProgramsModel`. Its `content: Loaded<WorkoutContent>` is `.week(WorkoutWeek)` or `.card(ActionCard)` (no program, paused, past the last week: Home's own cards). The strip is the calendar's seven days Home's This week shows (one function, `RunProgress.calendarWeek`, which `WeekStripDay` now reads too). The picked day is kept as a `Day` and is today whenever it is not one of the seven.
10. **What the tab's cards do is the app's wiring** (`AppModel`, as `home.showWorkout`): Choose a program selects Home and opens Programs; Resume program is Home's write, and its alert moves from `HomeScreen` to `RootScreen` so a failure is said on whichever tab he is. Home's Start Workout and Preview session select the tab and put it on today.

## Defaults taken (each goes in the report under NEEDS BEN)

1. **Start Workout and Do this today are drawn and do nothing** until segment 5.
2. **A session's line is "6 exercises"** alone, on the tab's card, the preview's card and Home's Today.
3. **A past session of this week reads as planned** (the hollow ring, no "Not logged"), with Do this today, until sessions are recorded.
4. **Accessory rows show no weight; a main lift with no est. 1RM shows none either**, and says its percentage under the amount.
5. **The warm-up label's right says "about 18 min"**: the sum of the protocols' minutes, which his definitions state. It is a part's length, not the session's.
6. **No Post-workout section in his programs**; his conditioning finisher (a line of text on four days) is shown nowhere.
7. **"4 × 1" for Trap Bar Squat to Box Jump and "3 × 1" for Core Circuit**: his definitions give one rep and say what a set is in a note the row does not show.
8. **A superset whose members' sets differ** (Landmine Explosive Row 3, Landmine Rotation 2) has no rounds on its label.
9. **The strip opens on the day Home's does** (Sunday for his programs, the chosen day after Change schedule) and shows the calendar's week, so after a pause or a changed week it can ring a day of the run's next week.
10. **Paused: Home's paused card in the tab, no strip.** Past the last week: Up next. Before the first day: the strip with the days the run dates, today a rest day with the first session as its footnote.
11. **The rest day's footnote** is the mock's on the tab ("Tomorrow · …"), and "Sat, Aug 22 · …" when the next session is later, as Home's; another day picked on the strip that is a rest day has no footnote (the mock: today only).
12. **Two sessions planned on one day** share the card (names joined by a comma) and their exercises follow each other. No program has such a day.
13. **Exercise ids** are their names in lowercase with hyphens ("kb-swings-heavy", "farmers-carry"); the names are his definitions'. Segment 5's tables will keep these ids.
14. **The sample program keeps the overview demo's week** where the Workout demo draws another (Tuesday and Friday swap, Saturday differs), so pictures of the tab match their mock on Thursday and Monday only.

## For segment 5, to bring to Ben early

- Where an accessory's first weight comes from: the design says his last session, and an empty field the first time. His old records (segment 11) and his definitions' starting weights are the two other sources.
- What a set of "Trap Bar Squat to Box Jump" (3 squats and a jump) and of "Core Circuit" (2 to 3 exercises) is when logged, and "per side" reps.
- Distance and time exercises: the distance column was "not redrawn in today's style" (workout-notes, Still open).
- How the tab learns a workout was finished (it reads when it appears; `AGENTS.md`, "Data", Reading).
- The conditioning finisher: a row, a post-workout protocol, or nothing.

## Global Constraints

- Every hard rule in `apex-ios/AGENTS.md`: tokens only (a measurement with no token is a named private constant citing its source), no shadows, no accessibility work (an identifier only where a journey needs one), middots and never em dashes, one primary type per file, `package` between modules, Swift Testing on the Mac.
- None of Ben's numbers in code: no `default_weight`, no `one_rm`, no weight from a note. Sets, reps, seconds, meters, percentages and RPE targets are the program's.
- A day is the run's (`ProgramRun.sessions(of:)`), never `Program.sessions`' weekdays. A failure is shown, never passed off as no data.
- No lint config, hook config, tolerance or limit changes. A journey may take 20 s, a picture test 2 s a state. No new journey class: steps are added to launches that exist.
- Only `apex-ios/` and `docs/superpowers/handoff.md` change. Every existing reference picture matches unchanged, bar `home.workoutDay` (the new line), named in its commit.

## Review Focus

1. **The transcription.** Every session of his three programs against `apex-rn/src/data/*.json`, by script: names, order, sets and amount in every week, supersets, warm-ups. (`BuiltInSessionsTests` pins counts and samples; the reviewer is asked to port and compare.)
2. **A deload and the Realization week**: a main lift's sets and percent change, an accessory loses its cap in a deload, a test week has no amount. Tests in Task A2 and A4.
3. **A paused run and a run after Change schedule on the tab**: the paused card and no strip; the strip on the chosen weekday ringing the run's days. Tests in Task B1.
4. **The picked day across midnight and across weeks**: a day picked yesterday in last week's strip falls back to today. Test in Task B1.
5. **A session with no exercises** (the samples' numbered ones): no line, no Exercises section, and its preview still opens. Test in Task A4.

---

## Pull request A: a session's exercises and its preview

### Task A1: `Lift` becomes `Exercise`

**Files:** every file under `Packages/ApexKit` that names the type `Lift` (18); `Training/Lift.swift` → `Exercise.swift`, `BuiltInLifts.swift` → `BuiltInExercises.swift`.

- [x] Rename the type whole-word (`\bLift\b`), never `MainLift`, `LiftPlan`, `LiftSheet` or a property named `lift`. Search string literals afterwards.
- [x] `make fast`, `make build`, `make lint` green. Commit.

### Task A2: What a session is made of (`Training`)

**Files:** Create `Training/SetWork.swift`, `SessionExercise.swift`, `ExerciseSlot.swift`, `TrainingProtocol.swift`, `PlannedExercise.swift` (with `PlannedSlot`), `Program+Planned.swift`. Modify `Program.swift`. Test: `Tests/TrainingTests/PlannedSessionTests.swift`.

**Produces:**
- `SetWork(sets: Int, _ amount: Amount)`, `Amount` = `.reps(Int) | .seconds(Int) | .meters(Int)`.
- `SessionExercise(exercise: Exercise, plan: Plan)`, `Plan` = `.mainLift | .weeks([SetWork], isAccessory: Bool)`.
- `ExerciseSlot` = `.single(SessionExercise) | .superset([SessionExercise])`, `var exercises: [SessionExercise]`.
- `TrainingProtocol(name: String, minutes: Int, detail: String? = nil)`.
- `Program.Session.init(_ name:, on:, warmUp: [TrainingProtocol] = [], slots: [ExerciseSlot] = [], postWorkout: [TrainingProtocol] = [])`, `var exercises: [SessionExercise]`.
- `Program.Week.mainLiftRPE: Int?`; `Block.init(…, mainLiftRPE: [Int] = [])`.
- `PlannedExercise(exercise:, sets: Int, amount: SetWork.Amount?, percent: Double?, rpeCap: Int?)`; `PlannedSlot` = `.single(PlannedExercise) | .superset([PlannedExercise])`.
- `Program.planned(_ session: Session, inWeek number: Int) -> [PlannedSlot]` (empty for a number that is no week's); `var accessoryCount: Int` computed.

- [x] Tests first, on a small program written in the test: a main lift takes week 2's sets, reps and percent and the week's RPE; a test week has sets 1 and no amount; an accessory takes the block's cap, and none in a deload week; another exercise has none; a superset stays a superset; a week past the last gives nothing; `accessoryCount` counts `isAccessory` across sessions; a `.mainLift` the program does not list is left out and never traps.
- [x] Implement; `make fast`. Commit.

### Task A3: Ben's sessions, and the sample's (`Training`, `TestSupport`)

**Files:** Create `Training/BuiltInSessions.swift` (the three programs' weeks), `BuiltInProtocols.swift`; extend `BuiltInExercises.swift`; modify `BuiltInPrograms.swift` (sessions from the new file, `mainLiftRPE` on the blocks, `accessoryCount:` gone), `TestSupport/SamplePrograms.swift` (Pillars' Monday, Thursday and Friday from the Workout demo; the demo's warm-up and post-workout; `mainLiftRPE` 8). Test: `Tests/TrainingTests/BuiltInSessionsTests.swift`, `TestSupportTests/SampleProgramsTests.swift`.

- [x] Tests first: each program's accessories count 15, 17, 18; every session of every program has a warm-up and at least three exercises; every exercise has work for every week of its program; ids are unique for a name and match `^[a-z0-9]+(-[a-z0-9]+)*$`; every `.mainLift` is one of the program's and every main lift is in exactly one session; Pillars week 1 Monday is the eight of his definition in order with "Tricep Pushdown" and "Overhead Tricep Extension" a superset; week 5 drops a set; Sunday's circuit is 3, 3, 4, 4, 2, 4, 4, 5, 5, 3, 6 rounds; Tuesday's run is 900 s in week 1 and 1500 s in week 11; the sample's Thursday is the demo's six.
- [x] Implement with helpers for his three shapes of a week list (the usual three sets and two in a deload; the circuit; one value throughout). Check the whole of it against the JSON with a scratch script fed by a temporary test's dump (neither committed).
- [x] `make fast`. Commit.

### Task A4: The preview's rows, and the preview's model (`ScreenModels/Session/`)

**Files:** Create `SessionPlan.swift`, `PlanSection.swift`, `PlanRow.swift`, `SessionPreviewModel.swift`, `SessionCard.swift`. Modify `Program/SessionLine.swift` (an `id`), `Program/ProgramContentModel.swift`, `Home/HomeDestination.swift`, `Home/HomeModel.swift`, `Home/ActionCard.swift` and `TodayCard.swift`/`HomeRun.swift` (the line). Tests: `SessionPlanTests.swift`, `SessionPreviewModelTests.swift`, additions to `ProgramContentModelTests`, `HomeRunTests`, `HomeModelTests`.

**Produces:**
- `PlanRow(name:, amount: String?, note: String?)`; `PlanSection(title:, note: String?, groups: [Group])`, `Group` = `.rows([PlanRow]) | .superset(rounds: String?, rows: [PlanRow])`.
- `SessionPlan(of sessions: [Program.Session], inWeek: Int, of: Program, maxes: [Exercise.ID: Double])`: `count: String?`, `sections`.
- `SessionCard(eyebrow:, title:, line: String?)`.
- `SessionPreviewModel` (`@Observable`, `Hashable` by identity as the other pushed models): `title`, `card: SessionCard`, `plan: SessionPlan`.
- `SessionLine.ID(week: Int, index: Int)`; `ProgramContentModel.preview(of id: SessionLine.ID) -> SessionPreviewModel?`; `HomeModel.open(session:)` appending `.session(model)`; `ProgramPreviewModel`/`ProgramOverviewModel` hand the content's `openSession` to Home through a closure given when they are made.

- [x] Tests first, with the copy as written in Decisions 7 and 8 and Defaults 2, 4, 5 and 8, and Review Focus 2 and 5.
- [x] Implement; `make fast`. Commit.

### Task A5: The lists and the page (`Screens/Session/`), the state, the picture, the journey

**Files:** Create `Screens/Session/SessionPlanView.swift`, `PlanRowView.swift`, `SessionCardView.swift`, `SessionPreviewScreen.swift`; modify `Program/SessionRow.swift` and `WeeksBlockCard.swift`/`WeeksView.swift` (a row is a button), `Home/HomeScreen.swift` (the destination), `design/states.json`, `TestSupport/DesignedState.swift` (`session.preview`), `scripts/test-map.txt`, `SnapshotTests/SessionPictureTests.swift`, `UITests/ProgramOverviewJourneyTests.swift`.

- [x] Measurements from `app/workout.dc.html`: a row 48 pt, 56 with a line under its amount, 44 in a superset; name 14/600; amount 13/600 `text-secondary`, and in `#C9CAD0` when a line is under it (a token from the demo, `text-soft`); the line 11/600; the superset's rail 2 pt `#4A4D56` (`rail`), 12 pt from the text; label over card 8, sections 24 apart.
- [x] `session.preview`: the calendar demo's pushed page, if `make mocks` can reach it by taps (three renders the same); otherwise no designed state, and scratch screenshots in the report.
- [x] The journey: in the overview, open week 2, tap its first session, find "Exercises", go back. No new launch.
- [x] `make build`, `make fast`, `make lint`, `make affected`, `make compare`. Commit.

### Task A6: Verify, review, merge

- [x] `ios-verifier` (make targets only), a fresh reviewer (Review Focus 1 by script), push, `make gate`, CI `checks`, merge with a merge commit, delete the branch.

## Pull request B: the Workout tab at rest

### Task B1: The tab's values and model (`ScreenModels/Workout/`)

**Files:** Create `WorkoutModel.swift`, `WorkoutContent.swift`, `WorkoutWeek.swift`, `WorkoutStripDay.swift`, `WorkoutDayCard.swift`. Modify `AppModel.swift`, `Program/RunProgress.swift` (`calendarWeek`), `Home/WeekStripDay.swift`, `Home/HomeModel.swift`. Tests: `WorkoutModelTests.swift`, `WorkoutWeekTests.swift`, additions to `AppModelTests`.

**Produces:**
- `RunProgress.calendarWeek: [Day]` (seven).
- `WorkoutStripDay(day: Day, letter:, number:, mark: Mark, isPicked: Bool)`, `Mark` = `.today | .planned | .rest`.
- `WorkoutDayCard` = `.session(SessionCard, button: Button)` with `Button` = `.start | .doToday`, or `.rest(RestDayCard)`.
- `WorkoutWeek`: `subheader`, `strip`, `card`, `plan: SessionPlan?`.
- `WorkoutContent` = `.week(WorkoutWeek) | .card(ActionCard, Action)`, `Action` = `.choosePrograms | .resume`.
- `WorkoutModel`: `content: Loaded<WorkoutContent>`, `pick(_ day: Day)`, `showToday()`, `primary()`, `refresh()`; the closures `choosePrograms`, `resume`, `readAgain` set by `AppModel`.

- [x] Tests first: today picked by default; Start Workout on today's session, Do this today on another, past or ahead; a rest day's card and footnote (Default 11); the eyebrow "Today · Thursday, Aug 20" and "Friday, Aug 21"; Review Focus 3 and 4; no program, paused and finished give Home's cards; a failed read is `.failed`; `AppModel` wires Home's two buttons to the tab on today, and the tab's cards to Home.
- [x] Implement; `make fast`. Commit.

### Task B2: The screen (`Screens/Workout/`), the states, the pictures, the journey

**Files:** Create `WorkoutScreen.swift`, `WorkoutDayCardView.swift`, `WeekStrip.swift`; modify `RootScreen.swift`, `Home/HomeScreen.swift` (the alert moves), `DesignSystem/` (a tonal button style, `size.button-tonal` exists), `design/states.json`, `DesignedState.swift` (`workout.today`, `workout.otherDay`, `workout.restDay`, `workout.noProgram`), `scripts/test-map.txt`, `SnapshotTests/WorkoutPictureTests.swift`, `UITests/StartProgramJourneyTests.swift`.

- [x] The strip is inside the card over a hairline (3c): letter 11/700, a 32 pt circle, the 16 × 3 pt marker under the picked day. The picked day's content slides in from the side it lies on (`slidesIn`).
- [x] The journey: after Start, the Workout tab shows `workout.day`; pick the next day on the strip and find the card change; back on Home. Nothing depends on the weekday.
- [x] Look at the tab's foot on a long day (the section's gap above the tab bar: segment 3's note).
- [x] `make build`, `make fast`, `make lint`, `make affected`, `make compare` for each state. Commit.

### Task B3: The docs, then verify, review, merge

- [x] `AGENTS.md` (a section "The Workout tab and a session's preview", the map, the journeys' times), `CLAUDE.md`, the roadmap's ticks for 2e and 4, the hand-off note rewritten, this plan's last section.
- [x] `ios-verifier`, a fresh reviewer, push, `make gate`, CI, merge, delete the branch. `make compare` for every state on the merged code, copied to `~/projects/apex/apex-ios/build/segment-4-workout/`. Report to the lead.

## What did not go as planned

**Pull request A.**

- **A session's preview is a value, `SessionPreview`, not a model.** The page does nothing, so `HomeDestination.session` holds the value itself. It is not shown the day again: a preview left open across midnight still says "Today".
- **`accessoryCount` is counted from the sessions unless it is stated** (Decision 5 said always counted). The mock's Summit and Pillars state 8 and the demos list no sessions to count them from; inventing sessions to keep two reference pictures was the worse choice. Ben's three programs state none, and count 15, 17 and 18.
- **One generic `ExerciseSlot<Member>`** serves a session as written and a week as planned, where the plan had `PlannedSlot` beside it.
- **`SessionLine.ID` is spelled `Place`** in its declaration (SwiftLint wants three letters in a type's name); `SessionLine.ID` still names it.
- **A session's row became a button**, so the overview journey finds a session by a button's label where it counted static texts.
- **`CardHeading`** (the eyebrow, the title, the line) was taken out of `ActionCardView` so the session's card draws the same three lines. No picture of a card with a button changed.
- **The row's name is the design system's `card-name` (14/700)**, where the Workout demo draws 14/600: a size the type scale has under no name a row could use.
- **The transcription was checked by script** (`reference.py` over the three JSON files against a dump from a temporary Mac test: 1,151 lines, none different). Neither is committed.
- **TDD in one step for the data and the values**: each test file was written before its code, and the first run of each was the compiler refusing it; no test was first seen failing on an assertion.
- **The review of A** (a fresh reviewer, told to build nothing): PASS WITH FIXES, nothing Critical. Its own script, independent of the author's dump, evaluated the Swift source and compared 1,133 exercise-weeks with the three JSON files: none differed, and nine mutations it made were each caught. Two Important things, both taken: a session's row was a dead tap when the est. 1RMs could not be read (the preview now opens and says the failure where the lists would be: `SessionPreview.plan` is `Loaded<SessionPlan>`), and nothing proved what Home's refresh does with a preview on the path (two tests: it leaves with its overview when the run ends; left open overnight it says the day it was opened for). Minors taken: a superset left with no member is no slot (proved); "1 round" and the two-minute boundary proved; a main lift whose weeks stop short proved; one function pushes a preview; "a program of one block names none" has one home (`Program.blockName(ofWeek:)`); a card's count of exercises has one (`SessionPlan.count(of:)`); the Weeks lists iterate by the row's id; `preview(of:)` is private, `isAccessory` and `ExerciseSlot.compactMap` internal; `sessionsInOrder` sits with `Program`; a number that is no week's lays nothing out. Not taken: the sample Pillars states 8 accessories while the three sessions the Workout demo draws list 7 (the overview demo's Progression says 8, and no demo lists the other two sessions); `planned.mapValues` written in `HomeRun` and `TodayCard` (pull request B gives the run's sessions by day one home, `RunProgress.planned`). Noted by the reviewer, not a finding: `pillars-hypertrophy.json`'s `run_progression` says 12 minutes for week 5 where the exercise's own targets say 18; the app follows the targets, as the old app does.
- **Numbers.** Main in this worktree, second run: 15 tests, 76.8 s of test time (`mac before the run: CPU 92% idle, load 25.54 · calm`). With A: 16 tests, 78.8 s (`CPU 87% idle, load 33.62 · calm`). The new picture class is about 0.9 s and the overview journey went from 11.7 to 12.8 s. No launch was added.

**Pull request B.**

- **`WorkoutContent` is a line and a body**, where the plan had the two cases alone: the paused card and Up next keep the line under the title ("Pillars · Week 3 of 11 · Paused").
- **The strip's day is Home's `WeekStripDay`** with its `Day` added, and the picked day is `WorkoutWeek.picked`; the plan's `WorkoutStripDay` would have been a second type for one day of a strip.
- **`WorkoutModel` takes Programs' model alone**: the est. 1RMs come through `ProgramsModel.estimatedMaxes()`, and the read-or-failure with its log is `Loaded.reading`, which `ProgramContentModel` now uses too.
- **The second pass's four minors on A were taken here**: the helper checks the preview is on the path, "1 × 1" has its test, a comment line was wrapped, and the count's doc was corrected. Then CI's dead-code scan found the stored `SessionPlan.count` unread in A, and it went from A itself (one more commit there, a second gate).
- **The tab's models were written before their tests** (they were drafted outside the checkout while A's verifier held it still), and the tests passed on their first run. Each was then read against the code it claims: none was seen failing first.
- **Not built, against the plan's list:** nothing more. The marker slides and the day's content slides in (both built); Start's fade-through and today's tick are segment 5's.
- **Seen on the simulator with Ben's real Pillars** (a scratch journey, never committed): a long day's foot stops a section's gap above the tab bar, and the small title sits at the bar's centre once the large one has gone under it.
- **The review of B** (a fresh reviewer, told to build nothing): PASS WITH FIXES, nothing Critical. It ported `ProgramRun`'s arithmetic, Home before and after the refactor, and the tab's week and pick to Python and ran 120,000 random histories (open and resumed pauses, chosen week starts, mid-week starts, days from before the run to after it, two sessions on a day): Home's Today and strip were identical before and after, the picked day was always one of the seven, a paused run never showed a week, Start appeared only for a session dated today, and no day held sessions of two program weeks; three mutations were each caught. One Important thing, taken: no test proved that a failed read of the est. 1RMs is a failure on the tab (the storage that fails read fails the run's read too). `FailingStorage` can now fail that read alone, the week is then the failure, and the cards that read no est. 1RM (no program, paused, Up next) stay. Minors taken: a pick is of the run it was made in; two sessions on one day are proved on the tab; `planned` no longer traps for a program with no weeks and is made once a read of the tab; the rest day's room is the demo's (4 pt under its three lines, not under the footnote: `workout.restDay` recorded again, for that reason); the lists that follow a rest day slide in with the card; the line under a tab's title is one view (`TabSubheader`), the pressed opacity one constant, the read of the est. 1RMs one function, a day's title and today's eyebrow one each; `WorkoutContent`'s init is the synthesized one; a comment back on its function; the older of two tests that proved the same wiring deleted; Choose a program proved to replace what is over Home; four places that still said Home reads `sessions(of:)`; two journey times. Not taken: the 52 pt row of a tab's title is written in `WorkoutScreen` and in `Wordmark` (it belongs to `TabPage`, a shared piece under review: told to the lead); the demo scrolls the page to its top on a pick and the app does not (NEEDS BEN); the Workout types are `public` as Home's are; the commit named "wip" stays in the branch's history, which is never rewritten.
- **A second pass over B's fixes** passed, with four minors, all taken: Up next is proved to stay under a failed read of the est. 1RMs; a program with no weeks has its test (it traps with the closed range put back: seen); the rule about a failed read of the est. 1RMs is worded as the screen draws it (in the tab's place, when the tab would show a week); a rest day's footnote and a row of Change schedule's week name a day's sessions through the same function a card does.
