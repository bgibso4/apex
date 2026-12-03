# Exercise detail (segment 13) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans (the worker carries it out itself). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Exercise detail: one exercise's est. 1RM (or, for an accessory, its weight) over a period, its rep records and its sessions, pushed from the live workout's card and from Progress's lift tiles, as the Exercise Detail Demo and its Accessory and Long Name variants draw it.

**Architecture:** `ExerciseDetailModel` (`ScreenModels/Exercise/`) reads History's one read (`HistoryEntry.entries`, every finished workout with its `WorkoutSummary` and PRs) and the runs Progress knows (`ProgressHistory`, `ProgressRun`), once as it is pushed and again when the bell has marked it stale and it is shown (as History and Calendar do). Everything on the page is a value worked out from that read: the sessions of the exercise (`ExerciseSessions`), its rep records and their history (`RepRecords`), the period's numbers (Progress's `LiftSessions`, `ProgressChip`, `ProgressPeriod`, `PercentChange`), and the graph's points (`TrendSeries`, PR 2). Nothing is stored: no table, no migration. The page (`Screens/Exercise/ExerciseDetailScreen`) is built on `PushedPage`.

**Tech Stack:** Swift 6, SwiftUI. Charts drawn in SwiftUI behind `Screens/Charts/` (Ben, 2026-12-02, option B); Swift Charts is never imported (`Charts -` stays in `scripts/gateways.txt`). No package, no framework, no table. If one seems needed: stop and report to the lead.

**Spec:** `design/export/app/exercise.dc.html` (Back Squat, a main lift, everything working), `design/export/app/accessory.dc.html` (Hammer Curl), `design/export/Exercise Detail Demo · Long Name.dc.html` (46a), `design/export/exercise-detail-notes.md` (the rules), `design/export/exercise-decisions.md` (only Locked counts, highest turn wins), `design/export/APEX README.md` ("Exercise session rows", "Est. 1RM graph", "Program blocks on the est. 1RM graph", "Accessory graph", "Editing an exercise"), `design/README.md` "Decided by Ben" (wins over all of them), `docs/decisions/2026-12-02-charts/` (charts: B), `docs/plans/2026-12-02-progress.md` (the periods, chips and est. 1RM shared with Progress).

## Global Constraints

- Tokens only. A measurement with none is a named private constant citing the demo's CSS. Graph labels keep their off-scale sizes (block names 9.5, months and scale 10: turn 50 r1c); every other small text is 11 (r1c) or 12/500 (turn 52).
- Copy: middots, never em dashes. "Est. 1RM", "Now", "Best", "Rep records", "Sessions", "Show all", "What is est. 1RM?", "New", "First", "PR".
- Every pushed page opens on its small title (`PushedPage`), first content at the content top; Rep records and Sessions open the same way with their own titles and no sub header.
- One home for each meaning: a session's est. 1RM is `LiftSessions`' (Epley, `PersonalRecord.estimatedMaxScore`); Now is `LiftSessions.estimatedMax(in:)` (the mean of the best three); the change is `LiftSessions.change(on:over:runs:)`; a period is `ProgressPeriod`'s; a workout's PR is `WorkoutSummary.records`'. Never worked out twice.
- A failed read shows `StorageFailedView`, never an empty page.
- No accessibility work; an identifier only where a journey needs one.

## Shared with Progress (worker `seg12a`)

Progress's Mac values (`feat/ios-progress`, commit "Progress's numbers, periods and chart values") hold the chips, the periods, a lift's sessions and its change. This segment builds on that branch and never ports a copy: PR 1 is based on it and merges after it. `seg12a` owns `BarsChart`, `SparkChart`, `WeeklyBars`, `SparkSeries` and the `chart-range` token; this segment owns `TrendChart`, `TrendSeries` and what draws them. A shared scale or axis helper goes in its own small file, by whoever needs it first.

## Designed states (`design/states.json`, `make mocks`)

| State | Page | Shows | PR |
|---|---|---|---|
| `exercise.main` | `app/exercise.dc.html` | Back Squat on 6M: header, stepper, chips, the est. 1RM card, Rep records | 1 (card's numbers), 2 (graph) |
| `exercise.whatIs` | `app/exercise.dc.html`, taps `What is est. 1RM?` | the explanation open in place | 1 |
| `exercise.accessory` | `app/accessory.dc.html` | Hammer Curl: the Weight card | 3 |
| `exercise.longName` | the Long Name demo | a name on two lines in the bar | 3 |

The pictures are the fixture's numbers on the demo's sample program, not Ben's. The Rep records and Sessions pages have no mock the renderer can reach (two "Show all" on one screen): they are not designed states; Mac tests hold them and they are checked by eye on the simulator (scratch state, never committed).

## Data (no table)

| On the page | From |
|---|---|
| Title, sub header | `Exercise.name`; `Exercise.bodyParts` in `BodyPart`'s order, joined " · ". Equipment is not in code (the exercise library is segment 14): left out, NEEDS BEN 2 |
| Stepper, chips | `ProgressPeriod.periods(of:today:since:runs:)`, 6M first; ‹ pages back, › dim on the latest |
| Now · Best · change | Now: `LiftSessions.estimatedMax(in: period.days)`, whole pounds. Best: the highest session est. 1RM on or before the period's last day, with its day ("370 · Oct 15"). Change: `LiftSessions.change`, `PercentChange` (gain moss, else grey); none, no corner |
| Rep records card | `RepRecords.standing`: tracked counts 1, 3, 5, 8, 12, 15 (`PersonalRecord.trackedReps`), a row per record that stands, reps · weight · New · date; New when its day is within the 14 days up to today |
| Rep records page | `RepRecords`: the latest standing record on its plain card (30 pt, moss only on its +lb), the other standing ones under it, then History by year: every time a record was set, newest first, "+20" over the one it beat or "First"; one beaten since is grey; All reps menu filters History |
| Sessions card, Sessions page | `ExerciseSessions`: every finished workout that logged a set of it, newest first; the card shows three, the page all, in month cards |
| A row | date tile (weekday over day); sets · weight with the PR tag when the workout's `WorkoutSummary.records` holds one for it; "RPE 8 · Pillars" (· Deload); right: est. 1RM (main) or RPE (accessory), labelled once in the header |
| A tap | Session detail of that workout (`openSession(UUID)`), as History's rows |

### Rules taken (defaults where the design is silent: NEEDS BEN)

1. **A rep record is judged as the live workout judges a PR** (`PersonalRecord`): the record for N reps is the heaviest weight of any logged set of N reps or more. A set belongs to the largest tracked count at or under its reps (a set of 6 is a 5-rep set). A record is set when a set beats the record for its count, or is the first for it ("First"). A count's row stands while nothing heavier was lifted for a higher count; else it is beaten (grey on the page, gone from the card). So doing only sets of 8 shows one row, "8 reps", as turn 16b draws, and the card never disagrees with a PR tag. The demo's sample has a "First" that this rule would call "+20" (its records are loose, the notes say so).
2. **A session's sets line:** "4 × 8 · 270 lb" when every logged set has the same reps and weight; "8, 8, 8, 7 · 270 lb" when the weight is one and the reps differ; with weights that differ, the reps then the range, "8, 8, 6 · 270–285 lb". Sets of no weight: "3 × 12" or "12, 12, 10". Only logged sets count.
3. **Main lift or accessory** (Lift type "Automatic", 37a): a main lift when the program the app is on lists it among its main lifts; with no program on, or one without it, when any built-in program does (standing in for "the big barbell lifts" default until the exercise library states one). Edit exercise's override is not built.
4. **Best** is the best session est. 1RM on or before the period's last day (all time to that day), as the demo's Program page shows Best 370 from before its run.
5. **A row opens Session detail at its top**, not scrolled to the exercise (the demo scrolls; `PushedPage` decides its own scroll and is not changed here). NEEDS BEN 1.
6. **Ways in:** the live workout's open card gets the demo's foot with Detail alone (Swap and Note are not built and are not drawn); Progress's lift tiles once `seg12a` has them; All exercises' rows (worker `seg14a`). Session detail's exercise name opens nothing: its demo does not.
7. Resources (links) and the Note card are not built: links need a table and a preview service (still open in the notes); the note needs Edit exercise. Neither card is drawn (the Note card shows only with a note).

## PRs

Each its own branch and pull request, merged per `AGENTS.md`, "Merging".

### PR 1 · `feat/ios-exercise-detail`: the page, read only, for a main lift

**Files:**
- Create: `ScreenModels/Exercise/ExerciseSessions.swift` (a session row's values), `ScreenModels/Exercise/RepRecords.swift`, `ScreenModels/Exercise/ExerciseDetailModel.swift`, `ScreenModels/Exercise/ExerciseDetailPage.swift` (the page's values for a period), `Screens/Exercise/ExerciseDetailScreen.swift`, `Screens/Exercise/EstimatedMaxCard.swift`, `Screens/Exercise/RepRecordsCard.swift`, `Screens/Exercise/ExerciseSessionRow.swift`, `Screens/Exercise/RepRecordsScreen.swift`, `Screens/Exercise/ExerciseSessionsScreen.swift`, `SnapshotTests/ExerciseDetailPictureTests.swift`.
- Modify: `WorkoutDestination` and `WorkoutModel` (push it from the live workout), the live card's view (the Detail foot), `TestSupport/DesignedState.swift`, `design/states.json`, `scripts/test-map.txt`, `AGENTS.md` ("Exercise detail"), `docs/roadmap.md`.
- Test: `Tests/ScreenModelsTests/ExerciseSessionsTests.swift`, `RepRecordsTests.swift`, `ExerciseDetailModelTests.swift`.

**Interfaces:**
- `ExerciseSessions.Row`: `workoutID: UUID`, `day: Day`, `sets: String`, `hasRecord: Bool`, `meta: String` ("RPE 8 · Pillars · Deload"), `number: String` (est. 1RM or RPE). `ExerciseSessions(of: Exercise, in: [HistoryEntry], isMainLift: Bool)`, `rows` newest first.
- `RepRecords(of: Exercise.ID, in: [HistoryEntry], today: Day)`: `standing: [Record]` (by count), `latest: Record?`, `history: [Record]` newest first; `Record`: `reps: Int`, `pounds: Double`, `gain: Double?` (nil is First), `day: Day`, `workoutID: UUID`, `isNew: Bool`, `isStanding: Bool`.
- `ExerciseDetailModel(exercise:storage:programs:source:)`: `title`, `subheader`, `page: Loaded<ExerciseDetailPage>`, `chip`, `pageIndex`, `select(_ chip:)`, `older()`, `newer()`, `whatIsOpen`, `openSession: (UUID) -> Void`, `open(_ row:)`, `storageChanged()`, `appear()`.

Steps (TDD: each test written and seen failing first):
- [ ] `ExerciseSessionsTests`: rows newest first; "4 × 8 · 270 lb"; "8, 8, 8, 7 · 270 lb"; "8, 8, 6 · 270–285 lb"; unlogged sets left out; a workout without the exercise has no row; PR tag from `WorkoutSummary.records`; meta with Deload; number est. 1RM vs RPE ("—" unrated).
- [ ] `RepRecordsTests`: first sets "First"; a set of 6 counts for 5; a heavier 8 beats the 5 row (5 gone from `standing`, grey in history); gain in pounds; New inside 14 days and not on the 15th; two records on one day keep their counts; none logged, empty.
- [ ] `ExerciseDetailModelTests`: 6M first; Now, Best and change on a page; ‹ and › move pages and stop at the ends; a failed read is `.failed`; the bell marks it stale and `appear()` reads again; `open(row)` calls `openSession` with the workout's id; main lift per rule 3.
- [ ] The screen, its cards and the two pages; the live card's Detail foot pushing it on the Workout tab's path.
- [ ] `exercise.main` and `exercise.whatIs`: states, mocks, fixture (a Pillars history with Back Squat PRs), pictures, `make compare`, images opened.
- [ ] `make build`, `make fast`, `make lint`, `make affected`, `make unused`; second agent's review; push; `make gate`; merge.

### PR 2 · `feat/ios-exercise-graph`: the est. 1RM graph, drawn, with the drag

- `TrendSeries` (`ScreenModels/Charts/`, values only): each session placed 0…1 along the period and up the scale; the line smoothed by `TrendLine`'s rule (median of 3 from 8 sessions); the best-so-far staircase; PR dots (a session that raised the best), merged when closer than 7 pt at the chart's width; the three scale lines labelled low, middle, high at round values; the program strip's segments (one per block in range, greys by block, deload nearly blank; programs past 10 blocks); a range with no PR: best dashed, "No PR in this range".
- `TrendChart` (`Screens/Charts/`): the drawn renderer ported from `spike/ios-charts` (`DrawnTrendPlot`, `BlockStrip`), its plot filling the card's width and its PR dots sized as the spike's Swift Charts version (Ben, 2026-12-02: "go towards what the Swift charts does"; measured in the spike) with a "Decided by Ben" row where that departs from the mock; the legend under it.
- The drag: the nearest session, snapping to a PR group within 6 pt; the readout ("PR · Oct 15" / "3 PRs · Sep 18 – Oct 15", Previous best / From, program · block · Top set); a faint column over the block and its strip segment outlined; one selection haptic on a snap through `sensoryFeedback`, the app's one way to play a haptic (`WorkoutMoment`'s, a new moment).
- Mac tests for every rule above; the drag's arithmetic (nearest, snap, merge) in a value with tests. Picture `exercise.main` re-recorded with the graph.

### PR 3 · `feat/ios-exercise-accessory`: the accessory and the long name

- The Weight card: a step line of the weight used, a grey bar per session of average reps per set, buckets past 45 (month, quarter, half-year), three even unlabelled lines at round weights, the change in lb ("Same weight"); press and drag picks the nearest session, no snap, no haptic. Sessions' right-hand number RPE.
- The long name: the small title two lines then …, the large title whole (46a, 47a, 49a), from `PushedPage` if it does not already.
- States `exercise.accessory`, `exercise.longName`.

### PR 4 · `feat/ios-exercise-menu`: the ••• menu

- ••• at the top right (Apple's menu, icons per "Decided by Ben"): what the demo puts in it that exists today. Edit exercise needs a table (name, body parts, equipment, lift type, step, note): not built here, reported to the lead. Archive is segment 14's (`seg14a`), its place left. If nothing in the menu can act, the button is not drawn and this is reported.

### PR 5 · `feat/ios-exercise-edit`: Edit exercise, the Note card, Resources (worker `seg13e`)

What the demo shows (`exercise.dc.html`; README "Editing an exercise", "Link rows"; turns 31 to 37): ••• › Edit exercise opens a sheet as tall as its fields: Name, Body part (pills, several), Equipment (one, Apple's menu), Lift type (Automatic · Main lift · Accessory, with its line), Progression step (2.5 · 5 · 10 lb, or 5 · 10 · 15 sec for a timed exercise, with its line), Note. The line under the large title is the body parts and the equipment ("Legs · Barbell"). The note shows in a Note card above Resources (no note, no card). Resources: one card, a row per link (tile, title on two lines, source), Add link as its last row opening a field in place (Paste, ✓); press and hold a row for Edit link · Remove, Remove with Undo; the one-time hint under the card.

**The table (migration `v16`, not resting on `v15`).** `exercise_edit`: one row per edited built-in exercise, keyed by its id (the slug, no `REFERENCES`: a built-in has no row), holding the whole form as saved (name, equipment, lift type, step, note) and `exercise_edit_muscle`, its muscles. Why an override row with every field, not a copy of the definition nor a row per changed field: the sheet saves every field together, so a row is what Ben saved and nothing is merged field by field; a built-in's timing and whether it takes a weight stay the program's, never stored. An added exercise is edited in its own `exercise` row (it is already Ben's). `exercise_link`: a link under a UUID, the exercise's id, the address, its title, `created_at` (order). The cost: a built-in corrected in code later (its muscles) does not reach one Ben has edited (stated).

**One place reads it.** `ExerciseCatalog(programs:stored:)` applies the edits: its `exercises` and its `programs` (every session's exercise and every main lift replaced by the edited one). `ProgramsModel` builds the catalog at each read and hands `catalog.programs` to everything it makes, so each reader below sees the edit with no code of its own:

| Reader | How it gets the edit | Proof |
|---|---|---|
| The live card (and lock screen) | `RunProgress.program` from `ProgramsModel`'s edited programs | `ProgramsModelEditTests` |
| History, Session detail, Calendar, Program summary (body-part balance), check-in | made by `ProgramsModel` with its edited programs | `ProgramsModelEditTests` (History's row, body parts) |
| Progress | `ProgressModel.Source.programs`, read at each of its reads | `ProgramsModelEditTests` |
| Exercise detail | its own read builds the catalog (it reads `exercises()` already), so its title, line and graph change on Save | `ExerciseEditTests` |
| All exercises | `ExerciseCatalog` | `ExerciseCatalogTests` |
| Lift type | `ExerciseCatalog.isMainLift(_:on:)`, the one rule (Exercise detail's graph, All exercises' filter); the progression prompt skips one set to Main lift | `ExerciseCatalogTests`, `LiveWorkoutTests` |

Left: `LiveWorkout`'s `Program.builtIn` for "the last time was hard" reads only targets, never a name; the old records' import (`CarryOver`) reads definitions, as it must.

**States:** `exercise.edit` (the sheet open on Back Squat), `exercise.note` (the Note card and Resources with links: the state builds its own note and links). Resources empty is the Add link row alone, in `exercise.main`'s below-the-fold (checked by a throwaway scroll).

## NEEDS BEN (defaults built)

1. A row opens Session detail at its top, not scrolled to the exercise (rule 5).
2. No equipment in the sub header until the exercise library states it.
3. Rep records judged as PRs are (rule 1).
4. A session's sets line with weights that differ (rule 2).
5. Main lift or accessory with no program on (rule 3).
6. Resources and the Note card not built (rule 7); link previews still open in the notes (the plainest: not fetched).
7. The live card's foot has Detail alone in the first of its three places: Swap and Note are not built.
8. A section with nothing in it (no rep records, no sessions) is left out; no demo draws one empty.
9. The Sessions card shows three rows, then Show all (turn 9); the Rep records card shows every standing record, then Show all.
10. A rep record is set for the set's own count, while the PR tag names the largest count it beat: 5 × 190 then 8 × 200 tags "5-rep record · 200 lb" in Workout complete but Rep records says "8 reps · 200 · First" (the review of PR 1). Which should both say?
11. A set of no reps or no weight scores no est. 1RM, on this page and on Progress's tile (one home, `LiftSessions.estimatedMax(ofSets:)`); a sets line leaves sets of no reps out ("3 sets · 270 lb").
12. PR 5's defaults: Edit exercise's Body part pills are the app's 17 muscles (New exercise's rule 8), where the demo draws ten body parts; its Note field is New exercise's (no ✎ mark, 11 pt text) where the edit demo draws the mark and larger text; Resources fetches nothing, so every row is the neutral tile with the link mark, titled by the site ("YouTube video", "Instagram reel", "TikTok video", else the site's address) with the address under it; Add link has no Title field (27b's prefilled Title waits for the fetch); Edit link is the system's alert with Title and Address; Undo is a glass capsule at the page's foot for 5 s ("Removed <title> · Undo"); the one-time hint goes once Edit link or Remove is picked (the menu's opening cannot be seen), kept in the app's defaults; the field closes when left empty; a program's main lift set to Accessory keeps its program's planned work and is not asked the progression prompt (only an accessory slot can be); a built-in corrected in code later does not reach one Ben has edited.

## What did not go as planned

- PR 1: the review found Now, the change and a session's est. 1RM worked out a second time beside Progress's (`LiftTile`, `LiftSessions`); they are now read from there, and the wiring of both tabs is one method (`ExerciseDetailModel.push(onto:openingSessions:)`).

### Hand-off (seg13a, 2026-12-02, stopped on a usage limit)

- Branch `feat/ios-exercise-detail`, based on `feat/ios-progress` (a09044a, seg12a's open PR); local only, not pushed.
- Done: the plan; `ExerciseSession` (a row's values) and `RepRecords` (rule 1) with their Mac tests. Both test suites pass in `make fast` (after `PersonalRecord.trackedReps` was widened to `package`).
- Next: `ExerciseDetailModel` and the screen (PR 1's remaining steps), rebasing on `main` once seg12a's PR merges.

### Hand-off (seg13a, 2026-12-02, second, at ~40% context)

- Branch `feat/ios-exercise-detail`, still local, rebased on `main` after PR 231 merged (no conflicts; `make build` and `make fast` green after a1dfe1b). seg12a's next branch, `feat/ios-progress-charts`, brings `PlottedLine`/`SampledLine` (usable for the graph), `Tokens.Motion.chartRange`, `periodSlide` and the lab's Charts exhibit for PR 2.
- Done for PR 1: the model (0ef3b26) and the screens (573b1af): `ExerciseDetailScreen` on `PushedPage(title:subtitle:)` (subtitle added to `PushedPage`, nil by default), `EstimatedMaxCard` (no graph yet: PR 2 goes between the numbers and "What is"), `RepRecordsCard`, `ExerciseSessionRow`, the Show all pages `RepRecordsScreen` (latest, other counts, History by year with Apple's menu, `ExerciseDetailModel.recordsReps`) and `ExerciseSessionsScreen` (`ExerciseDetailPage.months`). One destination shape on both tabs: `.exercise(model, Subpage?)`, drawn by `ExerciseDetailPages`. Ways in: the live card's Detail (`LiveWorkoutModel.detail(_:)` → `WorkoutModel.openExercise`) and Progress's lift tiles (`ProgressModel.open(_:)`, its new `path` and `ProgressDestination`, Session detail through Home's factory set in `AppModel`). All exercises' rows are segment 14's.
- Designed states `exercise.main` and `exercise.whatIs` (Progress's fixture, Back Squat's tile opened; `HistoryFixture.openSquat`), mocks rendered, `ExercisePictureTests`, test-map rows.
- Checked: `make build` green, `make fast` green, `make lint` clean. Not done: `make snapshots-record` for the two states, `make compare` and opening the images, `make affected` (the live card's foot changes Live's pictures: re-record those too and name the reason in the commit), AGENTS.md's "Exercise detail" section and the roadmap line, `make unused`, the second agent's review, push and gate. `make device` is skipped today (lead's order).
- Then PRs 2 to 4 as planned.

### Hand-off (seg13c, 2026-12-02, PR 2)

- Branch `feat/ios-exercise-graph` from `main` (c11c3e1), main merged in at f91b549 (PR 240: the lab's Charts exhibit, `PeriodControl`'s slide).
- Done: `TrendSeries`, `TrendStrip`, `TrendSeries+Pick` (`ScreenModels/Charts/`, Mac tests `TrendSeriesTests`, `TrendStripTests`, `TrendPickTests`); `TrendChart`, `BlockStrip`, `TrendLegend`, `TrendStyle` (`Screens/Charts/`, drawn, no Swift Charts); the readout in `EstimatedMaxCard`; `TrendLine.smoothed` and `LiftSessions.topSet` shared, not copied; `PeriodTurns`, read by Progress and Exercise detail (the arrows slide the label and the est. 1RM card); the graph in the lab's Charts exhibit (`-chartsDrag YES`); tokens `graph-column`, `graph-outline`, `graph-deload`, `graph-block-low|mid|high`, and `graph-label`/`graph-block` at 600 as the demo's svg; "Decided by Ben" row (label column 25, PR dot 8).
- Defaults (NEEDS BEN): a block's grey by its place in its program (block types are not in code); a session dot on the line while it is not smoothed (under 8 sessions; the demo's Program chip draws them, its 6M does not); months labelled at their first day, every other past 7, the period's ends under two; the haptic is `.selection`; the graph takes the drag, so a vertical scroll starting on it does not scroll the page (the demo's `touch-action:none`); the first session ever starts the best and is not a PR.
- Then PRs 3 and 4 as planned.

### Hand-off (seg13d, 2026-12-02, PRs 3 and 4 in one branch, stopped on a usage limit)

- Branch `feat/ios-exercise-menu`, local, not pushed; origin/main (67f1b11, #243) merged in at 10338dc.
- Done: the accessory's Weight card (`WeightSeries`, `WeightChart`, `WeightCard`; `GraphReadout`, `LegendItem`, `ChartMonths` shared with the est. 1RM card); ••• with Archive (asked in the system's dialog) and Unarchive, the page saying "Archived <day>" under its small title (`PushedPage.barSubtitle`, `Day.archivedLine`); `ExerciseDetailArchiveTests`; states `exercise.accessory`, `exercise.longName`, `exercise.archiveAsk` (the demo's confirm sheet: the renderer cannot reach its "Archive Back Squat"), `exercises.archived` (the renderer now taps a word beside its count); the journey archives an exercise and finds it on the Archived screen. `make build`, `make fast`, `make lint` green at cd5b074; mocks tests 22/22.
- Fixed after the limit (lead's order): the long name's two-line centred small title is `PushedPage(bar:)`, set by Exercise detail alone, so no other page's picture moves (`make affected`: only Exercise's five changed, re-recorded).
- Not done: `make steady RUNS=10 ONLY=ApexUITests/ExercisesJourneyTests` (journey never run), `make affected` green, `make unused`, the second agent's review, push, gate, PR. Pictures for Ben not yet copied to ~/projects/apex/apex-ios/build/seg13/.
- Edit exercise not built: no write edits an exercise and `exercise` holds only added ones, so a built-in has nowhere to keep a name, body parts, equipment, lift type, step or note (needs a table: lead's call, v15 is seg5y's). Exercise detail of an archived exercise says so only under the small title, as the demo.
- NEEDS BEN: the Weight card's 12 defaults (bar scale and width, grid lines, readout wording "1 session", a drop "−5 lb" grey, a month's program is its last session's, quarter labels); Unarchive's icon `tray.and.arrow.up`; Archive's dialog button blue (the demo's); the long-name state is an added exercise with no history (the demo draws Back Squat's data).

### Hand-off (seg13e, 2026-12-02, PR 5)

- Branch `feat/ios-exercise-edit`, origin/main merged at b7f4b06 (after #248). Commits ad80c7a (the feature), 9480d68 (state, pictures), 7cd9ad6 (scan fixes).
- Done: migration `v16` (`exercise_edit`, `exercise_edit_muscle`, `exercise_link`; registered after `v14`, nothing of `v15`'s: whichever of v15/v16 merges second registers in name order); `ExercisesStorage.edit`, links; `ExerciseCatalog.programs`, `exercise(_:)`, `isMainLift(_:on:)` (one rule; Exercise detail's own copy removed); `ProgramsModel` reads the catalog each refresh, `ProgressModel.Source.programs`; `ExerciseDraft` and `ExerciseFormFields` shared by New and Edit exercise (`NewExercise` renamed `ExerciseFields`); `EditExerciseModel`/`EditExerciseSheet`; the Note card (`SessionNoteLine`), `ResourcesCard`, `ResourceLink`, `UndoBar`. Lift type Main lift stops the progression prompt (`LiveWorkout`).
- Tests: `ExerciseEditStoreTests`, `ExerciseEditTableTests`, `ExerciseCatalogEditTests`, `ExerciseEditTests` (incl. History's and Progress's names after an edit), `ExerciseResourcesTests`, `ProgressionTests.anAccessorySetToMainLiftInEditExerciseIsNeverAsked`. Written after the code, not watched failing first (stated).
- State `exercise.edit` (mock, picture, compare opened). `exercise.longName` re-recorded (Resources' Add link under its card). Note and links checked below the fold by a throwaway record, reverted.
- Checked: `make build`, `make fast`, `make lint`, `make unused` (clean after 7cd9ad6), ExercisePictureTests and ExercisesPictureTests retest green. Not yet at this note: `make affected` (load 41), push, gate, review's outcome.

- The second agent's review (code only, 2026-12-02 22:30) found, to fix before the PR opens:
  1. High: an open live workout keeps the program it was made with (`LiveWorkoutModel` rebuilds from its captured `program`/`session` at the bell), so an edit made from the live card's Detail reaches neither its name nor the prompt until the next workout. Hand it the refreshed program from `WorkoutModel.follow()`/`ProgramsModel`.
  2. High: models already made keep a copy of the programs: `HistoryModel` (`let programs`, re-read at the bell with the old copy), `SessionDetailModel` on a path, `CheckInModel` (made once in `HomeModel.init`), `ProgramOverviewModel`'s `readHistory` (`ProgramsModel.swift:32` captures `programs`), `ProgramPreviewModel`. Give each a closure reading `ProgramsModel`'s current programs (as `ProgressModel.Source.programs` does), with a test per screen that an open one sees an edit.
  3. Medium: lift type decided twice: `LiveWorkout.swift` (`kind == .accessory && liftType != .mainLift`) beside `ExerciseCatalog.isMainLift`; Accessory on a program main lift disagrees between the two. `Progression.wasHard` reads `Program.builtIn`.
  4. Medium: the hint's `@SwiftUI.AppStorage` is the first product use of `UserDefaults` (an outside system with no gateway, state outside SQLite). Keep "hint seen" in the database or behind a small protocol.
  5. Medium: `Store.edit` on an id that is neither added nor built-in writes an orphan `exercise_edit` row; the store cannot know built-ins, so the model should refuse an id the catalog lacks (or the protocol says so). Its argument list is written twice.
  6. Low: `editLink`/`removeLink` on a missing id change nothing silently; Edit link's Save with a bad address keeps the old one with no word.
  7. Low: `ExerciseDetailModel+Edit.openEdit` repeats "does the program hold it" and builds a placeholder `Exercise`: one catalog method returning (isMainLift, program) instead.
  8. Low: `exercise_edit.progression_step` takes 15 for a weighted exercise (only the form splits pounds from seconds).
- Review fixed in af5e236: 1, 2 (open screens read `ProgramsModel`'s programs through a closure; tests `ExerciseEditOpenScreensTests`), 3 (one rule, `Exercise.isAccessory(writtenAsOne:)`; a main lift set to Accessory still has no RPE cap, so it is not asked: item 12's default, now proved by `ProgressionTests`), 4 (`hint_seen` table in `v16`, `hasSeenLinkHint`/`seeLinkHint`), 5 (arguments once; the protocol documents an unknown id), 6 (Edit link's Save greyed for a bad address; edit/remove of a missing id stays silent: the only caller passes a link it read), 7 (`ExerciseCatalog.automatic`). 8 left: the step's check stays one list (timed and weighted share 5 and 10).
- Then merged origin/main (v15 workout order landed: v16 registered after it; #253 archiveAsk fix in). #252 split not merged yet: the Exercise detail sentence is still in AGENTS.md.
- Merge committed 449997f (build, `make fast`, `make lint`, `make unused` green; `eyebrow` and `count` moved to `LiveWorkoutModel+Cards` to keep the class under the length rule).
- Next: `make affected` when load < 20, push once, PR, then before the gate only: shut down and boot this checkout's simulator, wait for load < 20 and DisplayLinkUserAgent < 20, `make gate`; merge; `make device`; report; shut the simulator down when idle.
- 23:30, `make affected` on a7d5951 (load 14.6 at start): one failure, `testStates` › `live.rpe` does not match its reference. Not yet looked at: open build/ the failure's diff image; check whether origin/main alone fails it (main's reorder merge) or this branch's live-workout change (`show(_:of:)` taking the refreshed program; `eyebrow`/`count` moved, unchanged). Not pushed, no PR, no gate yet. Simulator shut down (idle). Log: scratchpad affected.log.
