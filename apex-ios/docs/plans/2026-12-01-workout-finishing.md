# Segment 6 · The live workout: finishing

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax. Load `principal-engineer` before writing or reviewing code.

**Goal:** PRs in the moment (the PR rule, the tag on a set row and on a closed card, Ben's PR haptic), Workout complete (the screen after Finish, its story, Done back to today ticked), and the progression prompt ("Felt easy. Go to 170 lb?", "Felt hard twice. Drop to 160 lb?") that sets next session's weight.

**Design:** `design/export/app/live.dc.html` (Jump to · Workout complete; the PR tag on `live.exercises`), APEX README ("Workout session, PRs", "progression prompt", "when the progression prompt shows", "Workout complete", "Workout flow" motion), `workout-notes.md` ("PRs during the workout", "The progression prompt", "Workout complete", "Still open"), `motion-decisions.md` w18, w19, w20 (Locked), `home-decisions.md` "App-wide · what counts as a PR", Workout Explorations turn 21 (the drop prompt). Ben's haptics: `design/README.md`, "Decided on the phone".

## The split

Three pull requests, each with its own pictures and Mac tests, in this order (each needs the one before it):

| PR | Branch | What |
|---|---|---|
| **6a · PRs in the moment** | `feat/ios-workout-complete` | The PR rule in `Training`, the history it reads (a storage read, no table), the tag on a set row and on a closed card's row, the PR haptic in place of the set's tap, w18's fade. `live.exercises`' picture gains the tag |
| **6b · Workout complete** | `feat/ios-workout-summary` | The screen Finish lands on, in the Workout tab: the title, the earned card (Time · PRs · Sets · Avg RPE), the PRs section, Done and View session (inert until segment 9). w19's story (the light laps the card's edge, the PRs rise one at a time, a tap skips) and w20 (today's circle ticks after Done). New state `live.complete`; the live journey walks through it |
| **6c · The progression prompt** | `feat/ios-progression-prompt` | Migration `v9` (his answer, stored), the up and down rules in `Training`, the prompt under the RPE row with ✓ ✕ and Undo, the card held open while it shows, and next session's weight starting from his answer |

Added, Swapped and Skipped on Workout complete have no rows until Add exercise, Swap and the skip sheet exist: their sections are never shown (a section shows only when it has rows).

## Rules taken (each a default where the design is silent: NEEDS BEN)

1. **What a PR is** (home-decisions, App-wide 2026-11-07): an est. 1RM above the exercise's best before, or the heaviest weight for 1, 3, 5, 8, 12 or 15 reps; a set counts for every tracked count at or below its reps. One logged working set of weight and reps; a set with no weight, no reps, a time or a distance is never one. Protocols (warm-ups) are not sets and never count.
2. **Est. 1RM is Epley, weight × (1 + reps ÷ 30)**: the design names no formula; this is the old app's (`apex-rn/src/db/metrics.ts`). Unrounded for comparing; shown to the pound. NEEDS BEN.
3. **"Before" is every finished workout of any run**, never the workout in progress: today's sets are judged against history, not against each other. The history is read from `workout_set` (logged sets of finished workouts), as the heaviest weight for each exact rep count per exercise. That one table of numbers answers both kinds: for a rep count the best est. 1RM is its heaviest weight.
4. **A first time sets no PR.** A record needs one to beat: an est. 1RM PR needs a logged set of that exercise before; an N-rep record needs a set of N reps or more before. So an exercise's first session in the new app tags nothing, and until his old history is brought over (segment 11) his first sessions here are measured against this app's history only. The design says nothing of this on screen, so nothing is shown. NEEDS BEN.
5. **One tag per exercise** (the demo; workout-notes "Still open"): of today's logged sets that set a record, the one with the best est. 1RM, the earliest on a tie. It holds the tag from its tick; unticking it or editing it below the record moves or removes the tag at once, since the tag is worked out from what is stored at every read.
6. **What a PR row says on Workout complete** (the demo: "Barbell Row · Est. 1RM PR · 214 lb", "Weighted Pull-up · 5-rep record · 45 lb"): one row per exercise with a tag, its kind the est. 1RM PR when the tagged set made one (the value its est. 1RM), else the largest rep count it set a record for (the value its weight). NEEDS BEN.
7. **Main lifts count**, deloads too: the rule has no exception for either.
8. **The haptic**: a set that is a PR when ticked plays success in place of selection (Ben's pick). A PR made by an edit plays nothing new.

## 6a · PRs in the moment · tasks

- [ ] **1. The rule, Mac tests first** (`Training/PersonalRecords.swift`, `Tests/TrainingTests/PersonalRecordsTests.swift`). `LiftHistory` (an exercise's heaviest pounds by exact reps) and `PersonalRecord` (the set's number and its kind: `.estimatedMax(pounds)` or `.reps(count, pounds)`); `PersonalRecord.of(_ sets: [LoggedSet], history: LiftHistory?) -> PersonalRecord?`. Tests: no history; est. 1RM beaten; rep record only (225 × 6 beats the 5-, 3- and 1-rep but not the est. 1RM); a set at 7 reps counts for 5, not 8; ties go to the earliest; un-logged sets ignored; a set without weight or reps ignored; equal is not a PR.
- [ ] **2. The read** (`WorkoutStorage.liftHistories(of:)`, `Store+Workouts.swift`, store tests). `SELECT exercise_id, reps, MAX(pounds)` over logged sets of finished workouts with pounds and reps above zero, grouped. Tests: the workout in progress is left out; un-logged sets are left out; two workouts give the heavier.
- [ ] **3. Into the live workout.** `LiveWorkout.Entry.record`; the model reads the histories beside the last times (once, at creation, as `last` is); `ExerciseCard.Row.isRecord` and `ExerciseCard.hasRecord`; `log` plays `.personalRecord` when the set it logged is then the entry's record. Model tests through the real store.
- [ ] **4. The tag** (`Screens/DesignSystem/RecordTag.swift`): the demo's pill, 16 high, 5 at the sides, radius full, `moss` on moss at 14%, 10/700 "PR"; tokens for the tint and the size where none exist. Beside the reps of the tagged row (10 to its left), fading in over 180 ms 150 ms after the tick (w18), out at once (100 ms) when it goes; on a closed card's row ahead of the tally, arriving with the row.
- [ ] **5. The picture.** `live.exercises`' sample gains a finished workout of the open exercise so its logged set is a PR, as the mock draws it; re-record on a fresh simulator; `make compare STATE=live.exercises`, open it.
- [ ] **6. Docs:** AGENTS.md ("The Workout tab", "Data": the read), this plan's notes as built.

## 6b and 6c

Each is detailed in this file by the session that takes it, before its first code, from the design references above and these rules:

- **6b:** the summary is a value in `Training` made from the finished `WorkoutRecord` and the session (Time, the PR count, Sets as logged of planned, Avg RPE of the rated exercises), so Session detail (segment 9) reads the same numbers. The screen is the Workout tab's while it shows, held by `WorkoutModel` after Finish, not stored: a kill or Done leaves it. The earned card is a design-system component (README: moss wash and edge). The story's timings become tokens. A new state `live.complete` (taps: "Jump to", "Workout complete" or as the renderer needs), its picture with the story ended.
- **6c:** a table (`v9`, every rule in AGENTS.md "Data"), holding what Ben answered, never what follows from it: the workout, the exercise, up or down, the weight offered, and whether he took it (✓) or not (✕, or the card closed unanswered). Next session's first weight is the taken weight when the exercise's last time has one, else its last time's sets (5A). The step is the exercise's (`Exercise.progressionStep`, 5 lb by default: Edit exercise is not built). Accessories only (not the running program's main lift), never bodyweight, never in a deload. Down reads the last time's sets against the targets its week asked. A set time's prompt is open (workout-notes "Still open"): not built, NEEDS BEN.

## 6b · Workout complete · tasks (worker `seg6b`, branch `feat/ios-workout-complete-b`)

The mock is `live.complete` (the live demo's Jump to · Workout complete): the title, the earned card (Pillars · Week 3 · Hypertrophy, Upper Strength · Heavy Pull, "7:02 am – 8:25 am", 1 h 23 m · 2 · 21 / 21 · 8.0), PRs (Weighted Pull-up · 5-rep record · 45 lb, Barbell Row · Est. 1RM PR · 209 lb), Done, View session.

Defaults where the design is silent (NEEDS BEN): Avg RPE with nothing rated reads "—", the app's word for a value not known (`RunProgress.undated`, the README's); Time is the minutes from start to finish rounded, at least 1, as the demo's (the done card's "1 h 23 m" now follows the same rule: it cut the minutes off before); the clock line is in the workout's own zone, written as the mock writes it ("7:02 am – 8:25 am"); PR rows in the session's order; the title is the tabs' large title (28/800, the README's "large-title size"), where the demo draws 26.

- [x] **1. The kind, Mac tests first.** `PersonalRecord.kind`: `.estimatedMax(pounds:)` when the tagged set beat the est. 1RM (unrounded, weight × (1 + reps ÷ 30)), else `.reps(count, pounds:)`, the largest tracked count it beat (rule 6).
- [x] **2. The summary** (`Training/WorkoutSummary.swift`): from the program, the session, the finished `WorkoutRecord` and the histories read as the workout opened: minutes (`WorkoutRecord.minutes`), PRs in the session's order with their kinds, sets logged of planned, the average RPE of the rated exercises. `WorkoutRecord.finished(at:)`, the record as Finish leaves it (never before its start, as the store writes it). Session detail (segment 9) reads the same value, with the histories before that workout.
- [x] **3. The screen's value and the model.** `WorkoutComplete` (`ScreenModels/Workout/Complete/`): the words the screen shows. `LiveWorkoutModel`'s Finish hands it to `WorkoutModel` (`ended(summary)`; Discard hands none), which holds it until Done (`WorkoutModel.done()`): not stored, so a kill leaves it. Done puts the tab on today and asks the strip to tick today (w20).
- [x] **4. The screen** (`Screens/Workout/Complete/WorkoutCompleteView.swift`) on `TabPage`; the earned card in the design system (`Card(isEarned:)`: moss wash and 40% edge) with its lap of light (`EdgeLight`); the stats under a hairline; the PRs section; Done (primary) and View session (secondary text, inert until segment 9). w19's story: title and card rise, the light laps the edge from 0.6 s for 1.5 s, the PRs rise one at a time (520 ms, 240 ms apart, from 1.1 s), Done and View session at 1.955 s and 2.01 s; a tap skips to the end. Timings are tokens. Finish's success haptic plays as the screen arrives (the live view leaves with the tap that finished, so it could not play it).
- [x] **5. w20.** Back on the tab after Done, today's circle is drawn as today, then fills moss and its check pops 750 ms after the tap (the tick's own pop).
- [x] **6. The state and its picture.** `live.complete` (`design/states.json`, `DesignedState`): the live fixture with every set logged at the demo's numbers, rated as the demo rates them (Avg 8.0), finished 1 h 23 m after a 7:02 start. Record on a fresh simulator, `make compare STATE=live.complete`, open it.
- [x] **7. The journey.** `LiveWorkoutJourneyTests` finishes into Workout complete, taps Done, and finds the day done.
- [x] **8. Docs:** AGENTS.md ("The Workout tab"), this plan's notes as built.

## 6c · The progression prompt · tasks (worker `seg6c`, branch `feat/ios-progression-prompt`)

The mock is `live.prompt` (the live demo's Jump to · "Go to 170 lb?" prompt): Barbell Row, every set 165 × 8, rated 6, "Felt easy. Go to **170 lb**?" under the RPE row, ✓ and ✕ as 40 pt round tonal buttons. The drop prompt is not drawn (the demo's notes: "isn't drawn yet"): it takes the same row, white where Up is moss.

Rules taken (NEEDS BEN where marked):

1. **Who is asked:** an accessory of the program (`SessionExercise.Plan.weeks(_, isAccessory: true)`: the program's lift type, as Automatic reads it while Edit exercise is not built) that takes a weight, of sets of reps, with an RPE cap this week (a deload states none, so a deload never asks). A timed set's prompt ("Go to 1:00?") is open (workout-notes "Still open") and not built. A distance is not asked (the design has no rule for one). NEEDS BEN for both.
2. **Up**, "Felt easy. Go to 170 lb?": every set logged at its target reps or more, rated under the cap. **Down**, "Felt hard twice. Drop to 160 lb?": today hard and the exercise's last time hard, where hard is a set under its target reps (a planned set not logged counts as missed) or a rating of 10, each against the targets of its own week (the last time's program, week and session are read with it). Never both: Up needs no miss and a rating under the cap.
3. **The weight** is the heaviest logged today, plus or minus the exercise's step (`Exercise.progressionStep`, 5 lb: Edit exercise is not built). Down to 0 lb or less is never offered. "The heaviest" is NEEDS BEN (the demo's sets share one weight).
4. **His answer is stored, never what follows from it** (`v9`, `workout_progression`): the workout, the exercise, up or down, the weight offered, taken or not. ✓ writes taken, ✕ writes not; Undo removes the row and the prompt is back (the demo). After ✓ the line reads "↑ Next session · 170 lb" in moss (down: "↓ Next session · 160 lb", grey); after ✕ "Next session · 165 lb", grey, the weight kept (the demo's keep line). Either closes the card, as the demo's `closeIncline`.
5. **Unanswered is ✕:** while the prompt shows the card stays open (the RPE row's let-go does not close it); a card left with the prompt showing (its name row, another card opened) writes ✕, so it is not asked again that session.
6. **A change works the answer out again:** a set of the exercise saved, un-logged, or its rating changed removes its answer in the same write (workout-notes: "If a set is edited or un-logged after the prompt was answered, work the answer out again").
7. **Next session:** an accessory's sets start from the taken weight, every set, when its last time has one; else from its last time's sets (5A). The Last line still says what was done.

- [x] **1. The rule, Mac tests first** (`Training/Progression.swift`): `Progression` (direction, pounds), `Progression.offer(for: Entry, lastTime:)`; `Exercise.progressionStep`; `LastTime` gains where it was done and the weight taken.
- [x] **2. The table** (`v9`, `schema.sql`, `Store+Progressions.swift`, `WorkoutStorage.answer(exerciseID:_:)`), the answers read with the workout (`WorkoutRecord.answers`), cleared by the writes of rule 6, removed with the workout (Discard, Delete). `lastTimes` reads the run's program, the week and session, and the weight taken. Migration and refusal tests.
- [x] **3. The model:** `LiveWorkout.Entry.offer`/`answer`, `ExerciseCard.prompt`, `LiveWorkoutModel.answer(_:taken:)`, `undoAnswer`, the hold and the ✕ on leaving; next session's weights.
- [x] **4. The view** under the RPE row (tokens: `color.prompt-button`, `size.prompt-button`, `type.prompt-strong`), growing open with the quick fade.
- [x] **5. The state** `live.prompt`, its mock and picture; `make compare STATE=live.prompt`, open it.
- [x] **6. Docs:** AGENTS.md ("Data", "The Workout tab"), this plan's notes as built.

## What did not go as planned

### 6a, as built (worker `seg6`, 2026-12-01)

- Built as planned. Tokens added: `color.moss-tag` (moss at 14%, the demo's tag), `type.record-tag` (10/700), `size.record-tag` (16), `motion.duration.record-tag-delay` (0.15) and `motion.animation.record-tag-out` (100 ms ease-out, the demo's removal); the fade in is `quick` (180 ms).
- The fixture's last week gains Weighted Pull-up at 42.5 lb × 8, so the live states' 45 × 5 is the demo's PR (a 5-rep record, under 42.5 × 8's est. 1RM). Six live references changed for the tag on the closed Pull-up and, once logged at 165, Barbell Row; `live.exercises` and `live.allLogged` match their mocks.
- `PersonalRecord` holds the set alone: its kind (est. 1RM PR or an N-rep record) failed Periphery, since nothing in the app reads it until Workout complete names it. 6b brings the kind back with its row (rule 6), on the same function.
- A failed read of the histories is said as the last times' is ("Could not read your last sets"): one read at the workout's opening, one failure title.
- **The review** (a second agent; it ported the rule and the SQL grouping to Python and fuzzed 300,000 random histories against an exact-fraction reading of the rule). Nothing Critical. Important, taken: two equal est. 1RMs could compare as a PR, since a `Double` rounds Epley's division apart (175 × 2 before, 160 × 5 today, both 186⅔); the rule now compares weight × (30 + reps), exact on any weight, with a test. Minors taken: a failed read of the histories alone is tested (`failsHistoriesRead`); the store test proves un-logged sets of a finished workout are left out. Not taken: `LiveWorkout`'s `histories` keeps its default of none, as `last` does (the one production caller passes it; its model tests would fail without it). Noted for Ben: only the tagged set plays success, so a second set that also beat history (but not the first) plays the set's own tap (NEEDS BEN).
- Not seen: the tag's fade (no picture meets motion; the phone judges it), the success haptic on the phone.

### 6b, as built (worker `seg6b`, 2026-12-01)

- Built as planned. Tokens added: `color.moss-wash`, `moss-edge`, `edge-light` (the README's earned card and the demo's light); `type.stat-value` (18/800) and `type.meta` (13/500, the clock line); `motion.animation.edge-light` (1.5 s) and `record-rise` (520 ms); `motion.duration.story-*` (the story's delays: title 0.12, edge 0.6, PRs 1.0, rows 1.1 and 0.24 apart, the rest 1.9) and `today-tick-delay` (0.75); `motion.distance.record-rise` (14).
- **Finish's success haptic had never played:** the live view went with the tap that set it. It now plays as Workout complete arrives.
- **The pop of today's circle is on that one cell, for that moment** (`WeekDayCell.popsIn`): a keyframe animator on every cell moved their circles by a fraction of a pixel and failed five Home and Workout pictures.
- The time line is written with a plain space ("7:02 am"), as the mock writes it, where the system puts a narrow one.
- `live.complete` matches its mock (`build/compare/live.complete.png`). Not seen: the story's motion, the lap of light and w20's tick (no picture meets motion; the phone judges them), the success haptic on the phone.


### 6c, as built (worker `seg6c`, 2026-12-01)

- Built as planned, rules 1 to 7 above. Tokens added: `color.prompt-button` (the README's `rgba(237,238,240,0.08)`), `size.prompt-button` (40), `type.prompt-strong` (13/700: the offered weight and the line after an answer). ✓ and ✕ are the button type (15/700) as the demo's 15 px glyphs.
- The rule reads the last time's targets by finding its program among the one running and the built-in ones; a last time of a program this build does not have is never hard.
- An answer is shown only while it answers the offer the sets make now: the store removes it at any change to the exercise's sets or rating, and the model checks it against the offer as well.
- `live.prompt` matches its mock (`build/compare/live.prompt.png`). The drop prompt has no mock and no picture: Mac tests hold its words. Not seen: the prompt growing open and the card closing after ✓ (no picture meets motion).
- **The review** (a second agent). Nothing Critical. Important, taken: a last set ticked again after an answer handed the card on while the prompt asked again (`handOn`), losing the ✓ without a word; the card now holds open while it asks, with a test that fails without it. Minors taken: the weight ✕ keeps is `Progression.steppedFrom(by:)`, beside the rule that steps it; a test that a rating changed after ✓ asks again. Not taken: Finish or a part switch while the prompt asks writes no ✕ (only a taken answer is ever read, and the prompt cannot come back once the workout ends); a set editor ✓ that changes nothing still removes the answer (rule 6 as written; NEEDS BEN if it annoys him); `LastTime.origin` stays optional (tests build last times without one).

### 6d · the skip sheet, as built (worker `seg6d`, 2026-12-01, branch `feat/ios-skip-sheet`)

Issue 152, item 6 (Ben: "follow the mock"): the skip sheet replaces the system dialog that Finish workout opened while an exercise had nothing logged.

- **Migration `v10`, `workout_skip_reason`:** what Ben gave (the reason, one of the menu's four), never what follows from it. That an exercise was skipped is that nothing of it was logged in a finished workout: Workout complete's Skipped is every such exercise, whether the sheet was seen or not (the four-hour question's Finish as it is, ending the program). Written as it is picked (4B), so a kill keeps it; logging a set of the exercise removes it in the same write; Discard and Delete remove it with the workout.
- **The sheet** (`SkipSheet`, `LiveWorkoutModel+Skipping.swift`, `SkipSheetView`): the mock's title, line, rows, link, Finish workout and Keep going. The close button and a swipe down are Keep going. `live.skip` (the demo's Jump to · Skip sheet) matches its mock (`build/compare/live.skip.png`).
- **Workout complete's Skipped** (`WorkoutSummary.skipped`, `WorkoutComplete.skipped`): the demo's rows, name over the reason in grey, the count at the label's right, rising with the rest of the page. No picture: the demo draws it only beside Added and Swapped, which are not built; Mac tests and the journey hold it.
- **The journey** finishes through the sheet, picking Machine busy in Barbell Row's menu, and finds it under Skipped.

Defaults where the mock is silent (NEEDS BEN):
- The reason picked last, which "Use <reason> for the rest" offers, is held in memory: after a kill the link waits for the next pick (the reasons themselves are kept).
- The pill's fill is the README's tonal fill (6%); the demo draws 8%.
- The reasons open in Apple's menu (APEX README, "Forms and editing"), not the demo's drawn one; the chosen one is ticked.
- A finish that skips the sheet (Finish as it is, ending the program) lists the exercises under Skipped with no reason.
- The sheet has a little more room under Keep going than the demo, as every content-height sheet on `SheetFrame` does.

**The review** (a second agent). Nothing Critical. Important, taken: a failed write was said by the screen's alert, which cannot show over the sheet; the sheet now has its own (as Change schedule's does). A failed Finish closed the sheet before the alert; it now closes only once the workout is finished, with a test that fails without it. The reasons' menu keeps the demo's order whichever way it opens (`.menuOrder(.fixed)`). Minors taken: tests that a cleared row keeps the reason picked last and that the link leaves a reason given alone; Skipped's rows keyed by name; the store's comment says it takes any exercise. Not taken: `PrimaryButtonStyle`'s `isCapsule` stays a flag (one use). `DesignedState.show(on:)` moved into an extension because lint's type-length limit was reached, and the sheet's actions into `LiveWorkoutModel+Skipping.swift` for the same reason.

### A half-done timed set is saved, as built (worker `seg6d`, 2026-12-01, branch `feat/ios-half-done-set`)

Issue 152, item 17 (Ben: "a half-done set should be saved"), in place of the default that Finish and ending the program log nothing of a set whose clock runs.

- **▶ keeps the set's numbers** (its set time among them) in the write that starts its timer, unlogged: the store then knows the set time without a migration, since `workout_set` already holds a set's numbers whether logged or not.
- **One rule, in `Training`:** `LiveWorkout.Running.stopped(at:)`, the moment the set is logged (the end, never before ▶, never after it ran out) and the whole seconds done then, at least 1 (`secondsDone`, ■'s rule). The store's one stop statement (`stopTimers(at:in:)`, for Finish and for ending or replacing the run) writes it, in the zone ▶ was pressed in; Workout complete's record reads it (`WorkoutRecord.finished(at:running:)`), so its Sets count the set.
- Ending the run logs the set at the store's clock; the workout then ends at that set, as "finish as it is" ends at the last set logged.
- Discard and Delete still remove everything. A timer whose set holds no set time (one started before this change) goes, logging nothing.
- **The review (second agent), taken:** the exercise of the set running is not untouched: the skip sheet never lists it (`LiveWorkout.untouched`, which `notStarted` counts), and the store's stop removes its reason and answer, as ■ does; the row's `updated_at` is the store's clock, not the moment logged; a finish never ends before the set it logs (store and record). `stopTimers` moved to `Store+Timers.swift` (`Store+Workouts.swift` reached lint's 400 lines). Noted, not changed: ▶ fixes the running set's weight (`AGENTS.md`, "Data"). Each of the five tests added for it fails without its fix.
- Tests that fail without the change: the store's (Finish, its bounds, the run's end) and the model's (Finish lands on Workout complete with the set counted); a Discard test that nothing is kept.
