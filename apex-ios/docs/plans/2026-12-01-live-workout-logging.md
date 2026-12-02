# Segment 5a: the live workout, logging

> **For agentic workers:** REQUIRED SUB-SKILL: use superpowers:executing-plans to carry this plan out task by task. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Ben can start a session from the Workout tab, log it set by set (weight and reps, a timed set, a superset's round), rate it, rest between sets, leave and come back to it as it was, and finish or discard it; the Workout tab and Home then show it as done.

**Brief:** worker `seg5a`'s brief from the lead. **Decisions:** `docs/specs/2026-11-30-live-workout-decisions.md`, "Ben's answers (2026-12-01)", which win over that spec's recommendations. **Design:** `Workout Session Demo` (the phone-only page `design/export/app/live.dc.html`), `workout-notes.md`, `logging-decisions.md`, `workout-decisions.md`, `APEX README.md` ("Workout session", "Workout flow"). Where a demo and the README differ, the demo wins (memory "Align to the mock").

**Architecture:** new tables (`v6`) behind a storage protocol in `Training` (`WorkoutStorage`), implemented in `Store`. The rules of a live workout (the next set, a finished exercise, the rest and its length, the count in the header) are a value in `Training` (`LiveWorkout`), built from what the program plans and what was logged, so they are Mac-tested without a screen. `LiveWorkoutModel` (`ScreenModels/Workout/Live/`) holds one and writes each change at once (4B). The store rings a bell after every write (3B, `StorageBell`); `AppModel` listens and reads again, replacing the hand-wiring between screens. `Screens/Workout/Live/` draws it.

## Scope and the split

Two pull requests, each merged on its own (`AGENTS.md`, "Merging"). Each is whole: the app works at every merge.

| PR | Brings | Designed states (pictures) |
|---|---|---|
| **A** (`feat/ios-live-workout`) | Migration `v6` (workout, its sets, its exercises' ratings, its protocol ticks). `WorkoutStorage`; the bell. `LiveWorkout` rules. Start Workout and Do this today start the session; the live workout replaces the tab's day view (header, the Warm-up · Exercises · Post-workout tabs, the protocol card and its ticks, an exercise card open with its set rows and ticks, closed rows with their tally, a superset's members one at a time, the rest countdown, Continue and Finish workout with their three colours, ••• with Finish workout and Discard workout). Finish and Discard; resuming after a kill; the four-hour question. The tab's done states (the tick on the strip, the done card) and Home's This week moss day; `isNotLogged` gains "and none was logged". The program's corrections (6a, 6b, 6c: target lines). Rest lengths by kind (11). Distances as a planned number and a tick (7A). | `live.warmUp`, `live.exercises`, `live.postWorkout`, `workout.done` |
| **B** (`feat/ios-live-workout-b`) | The set editor (two wheels, the weight wheel on 2.5 lb, 123 to type any weight, This set · All sets) and the time editor; timed sets (▶, ■, the clock); the RPE row and the card closing after a rating; an accessory's empty first weight (5A: set 1 cannot be ticked without one, later sets take it). Migration `v7` if a running timed set must survive a kill | `live.setEditor`, `live.timed`, `live.rpe`, `live.allLogged` |

A first: PR A's weighted rows can be ticked only when their weight is known (a main lift with an est. 1RM; nothing else until PR B), so a real Pillars session is fully loggable only after B. Nothing runs on Ben's phone in between that he relies on (cutover is segment 17).

Out of scope (brief): the lock-screen card and the rest-over buzz (a small seam only, below), haptics (one empty place per moment, below), the distance wheels, est. 1RM entry, Swap, Add exercise, Reorder, Note, Detail (segment 13), the skip sheet's reasons, Workout complete and PRs (segment 6), the progression prompt (segment 6: it needs last session's numbers and Edit exercise's step).

## Decisions taken in this plan

**The tables (`v6`).** Rules of `AGENTS.md`, "Data": UUID ids as lowercase text, moments in UTC to the millisecond with the IANA zone beside what Ben did, `STRICT`, `CHECK`s from `Stored.swift`, `created_at`/`updated_at` with their check, an index on every column that points at another record.

```sql
CREATE TABLE workout (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '<id>'),
    run_id TEXT NOT NULL REFERENCES program_run (id),
    week INTEGER NOT NULL CHECK (week >= 1),
    session_id TEXT NOT NULL CHECK (session_id <> '' AND session_id NOT GLOB '*[^a-z0-9-]*'),
    started_at TEXT NOT NULL CHECK (started_at GLOB '<instant>'),
    started_zone TEXT NOT NULL CHECK (started_zone <> ''),
    finished_at TEXT CHECK (finished_at IS NULL OR finished_at GLOB '<instant>'),
    created_at …, updated_at …,
    CHECK (finished_at IS NULL OR finished_at >= started_at),
    CHECK (updated_at >= created_at)
) STRICT;
CREATE UNIQUE INDEX workout_open ON workout ((finished_at IS NULL)) WHERE finished_at IS NULL;   -- one in progress
CREATE UNIQUE INDEX workout_session ON workout (run_id, week, session_id);                       -- done once
CREATE TABLE workout_set (
    id …, workout_id TEXT NOT NULL REFERENCES workout (id),
    exercise_id TEXT NOT NULL CHECK (<slug>), set_number INTEGER NOT NULL CHECK (set_number >= 1),
    pounds REAL CHECK (pounds IS NULL OR (pounds >= 0 AND pounds < 10000)),
    reps INTEGER CHECK (reps IS NULL OR reps >= 0),
    seconds INTEGER CHECK (seconds IS NULL OR seconds >= 0),
    meters INTEGER CHECK (meters IS NULL OR meters >= 0),
    logged_at TEXT CHECK (logged_at IS NULL OR logged_at GLOB '<instant>'),
    logged_zone TEXT CHECK (logged_zone IS NULL OR logged_zone <> ''),
    rest_skipped INTEGER NOT NULL DEFAULT 0 CHECK (rest_skipped IN (0, 1)),
    created_at …, updated_at …,
    CHECK ((logged_at IS NULL) = (logged_zone IS NULL)), CHECK (updated_at >= created_at)
) STRICT;
CREATE UNIQUE INDEX workout_set_place ON workout_set (workout_id, exercise_id, set_number);    -- also the FK index
CREATE TABLE workout_exercise (id …, workout_id … REFERENCES workout (id), exercise_id …,
    rpe INTEGER CHECK (rpe IS NULL OR rpe BETWEEN 6 AND 10), created_at …, updated_at …, …) STRICT;
CREATE UNIQUE INDEX workout_exercise_one ON workout_exercise (workout_id, exercise_id);
CREATE TABLE workout_protocol (id …, workout_id … REFERENCES workout (id),
    part TEXT NOT NULL CHECK (part IN ('warm-up', 'post-workout')), name TEXT NOT NULL CHECK (name <> ''),
    ticked_at <instant> NOT NULL, ticked_zone TEXT NOT NULL, created_at …, updated_at …, …) STRICT;
CREATE UNIQUE INDEX workout_protocol_one ON workout_protocol (workout_id, part, name);
```

- **A session is known by its run, its week and its id** (`Program.Session.id`: its name in lowercase with hyphens, as an exercise's and a program's are; a Mac test holds every built-in program's ids unique). "A done session can't be done again" is the index `workout_session`; Discard removes the row, so the session can be started again.
- **A set's row holds its numbers whether logged or not** (`logged_at` nil): a weight entered before the tick, and the numbers of an un-logged set ("the numbers stay in the row"), survive a kill. Ticking writes `logged_at` and the zone; un-ticking clears both and keeps the numbers.
- **The rest is never stored**, only whether it was skipped: it is the latest logged set's (by `logged_at`, then id) rest length from its `logged_at`, so a kill and a relaunch find it still counting. The rest a set starts is its exercise's kind (11). Un-ticking that set ends it (its rest is then another set's, or none).
- **The day a workout counts for** is its start's date in its own zone (9A): `Workout.day`, the one function both meanings read.
- **What Discard removes**: the workout and every row of its own, in one transaction ("Nothing you logged in it will be saved").
- **Finish as it is** (the four-hour question) finishes at the last logged set's moment, or at the start when nothing was logged.

**The bell (3B).** `StorageBell` in `Training`: a `Sendable` final class over a `Mutex` (the `Synchronization` module is free in `scripts/gateways.txt`) that holds listeners and `ring()`s them. `Store` takes one (`Store(_:now:bell:)`, a fresh one by default) and rings it after every write transaction, in one private helper every write goes through, so no write can forget it. `AppModel` listens and calls `refresh()`. The overview's hand-made `changed` call to Home goes: the bell reaches Home. A write's own model still updates itself at once; the bell is for the others.

**Rest lengths (11).** `Program.rests`, a `RestLengths` value (main lift, accessory, after a superset's round, anything else) that each program states; Ben's three state his numbers (3:00, 2:00, 1:00, 1:00), and the demos' sample program the demo's (2:00 weighted, 1:00 superset). A member of a superset that is not its round's last starts no rest: the next member opens.

**Units and the wheel (10).** Pounds; stored as entered, never rounded. The 2.5 lb grid is PR B's wheel.

**The program's corrections (6).** Trap Bar Squat to Box Jump: reps 3, with "then 1 box jump" in its target line (a `note` on `SessionExercise`), and the comparison script's one written exception. Core Circuit: one row a round, a tick and no number (a new `SetWork.Amount.rounds`, whose row has an empty load and value column), "2-3 exercises" in the target line. Per side: `SessionExercise.perSide`, written "per side" after the target ("3 × 8 per side"), one tick for both sides. The Copenhagen Plank: one timed set a side's length, ticked once (the spec's default; NEEDS BEN: his suggestion is one minute, switching at 30 s).

**Distances (7A).** A meters set shows its planned meters in the value column under "Meters", and one tap logs it as planned. A carry (weight and meters) shows the weight under Weight and the meters under Meters. Correcting a distance waits for his mock.

**Where the app opens (4, default A)** with a workout in progress: the Workout tab. **An unfinished workout started more than four hours ago (4, default B)** asks with the system's alert: Resume, Finish as it is, Discard.

**The lock-screen seam.** `WorkoutPresence` (a protocol in `ScreenModels`): `show(WorkoutGlance)` (the session, the exercise on, the next set, when the rest ends) and `end()`. `LiveWorkoutModel` calls it after every change; the app plugs nothing in yet (`WorkoutPresence.none`), and a Mac test plugs a recorder. No `ActivityKit`, `WidgetKit` or `UserNotifications`.

**Haptics.** `LiveWorkoutModel.felt(_ moment: WorkoutMoment)` is called at each of the moments the spec counts that this build has (finish, log, un-log, protocol tick, rest at zero, RPE step); it does nothing. The haptics pass replaces its body with a counter the screen's `sensoryFeedback` keys on.

## Tasks, pull request A

Each task: a failing Mac test first (`make fast`), then the code, then `make fast` green, then commit. Screens: `make build`, pictures, `make affected`.

- [ ] **1. `Program.Session.id` and the program's corrections.** `Session.id` (name to lowercase with hyphens); a test that each built-in program's are unique. `SessionExercise` gains `note` and `perSide`; Pillars' Trap Bar Squat to Box Jump becomes reps 3 with "then 1 box jump"; Core Circuit becomes rounds with "2-3 exercises"; the eight per-side exercises are marked. `SessionPlan`'s rows say them. Exception noted in the comparison script's place (the 2e plan's `reference.py` is not committed; the exception is written in `PillarsSessions.swift` beside the line, and in `AGENTS.md`, "Data").
- [ ] **2. `RestLengths` on `Program`.**
- [ ] **3. Migration `v6`** with `schema.sql`, `MigrationTests` (built from `v5`, rows kept), and a test per refused shape.
- [ ] **4. `WorkoutStorage` and `Store+Workouts.swift`:** `openWorkout()`, `startWorkout(week:session:at:zone:)`, `saveSet`, `logSet`, `unlogSet`, `skipRest`, `rate`, `tickProtocol`/`untick`, `finishWorkout(at:)`, `discardWorkout()`, `workouts(ofCurrentRun:)` (the done ones, for the strip and Home). Each through `Stored`. The bell rung after each.
- [ ] **5. `StorageBell`**, and `AppModel` listening; the overview's `changed` to Home removed where the bell replaces it.
- [ ] **6. `LiveWorkout` (Training):** made from the program, the run's week and session, and the stored workout: each exercise's rows (planned numbers, or the stored ones), the next set (earliest unlogged; a weighted row with no weight cannot be ticked), a finished exercise (every set logged: the header's count, the closed row's tick), a started one (a set logged: Continue's and Finish's colour, "· N left"), the header's count, the open exercise on arrival (first unfinished), a superset's open member and round, the rest running at a moment, Finish's state (`· N left`, blue, moss), Continue's.
- [ ] **7. `LiveWorkoutModel`:** start from `WorkoutModel` (Start Workout, Do this today), open, tap a tick, open a closed row, switch tabs, skip the rest, tick a protocol, Finish, Discard (asks first), the four-hour question; every change written at once; a failed write said in `failureAlert` and the screen left as it was; a failed read shown. `WorkoutModel.content` gains `.live(LiveWorkoutModel)`; `AppModel` opens on the Workout tab with one in progress.
- [ ] **8. Done states:** `RunProgress` takes the run's finished workouts; `WeekStripDay.Mark.done` on the tab (the session's, whatever day) and on Home's This week (the date's, moss); `isNotLogged` gains "and none was logged" for Home and becomes "and not done" for the tab; the done card ("· Done", "Done Tue, Aug 18" when the days differ); Do this today no longer offered on a done session.
- [ ] **9. The screen** (`Screens/Workout/Live/`): header (program and week, the name, progress bar, count and clock), the part tabs (`SegmentSwitch`), the protocol card, exercise cards (open and closed), set rows on the four columns, `SetTick` from the lab moved into the design system, the rest countdown, the end button, ••• with Finish workout and Discard workout (`confirmationDialog`), the four-hour alert.
- [ ] **10. Designed states and mocks:** `live.warmUp`, `live.exercises`, `live.postWorkout` from `app/live.dc.html`; `workout.done` from the landing demo if it has the switch. Sample: the demo's session on the sample Pillars.
- [ ] **11. Journey `LiveWorkoutJourneyTests`:** start a program, start a session by Do this today on a day the journey finds a session on (never relying on today's weekday), tick a set, kill, find it as it was, finish, find the strip's tick. `make steady` ten times.
- [ ] **12. Docs:** `AGENTS.md` ("Data", "The Workout tab", a new "The live workout"), the roadmap's row, the hand-off note, this plan's last section.

## Defaults taken (NEEDS BEN)

1. The weight wheel moves on a 2.5 lb grid; a typed weight is any; one off the grid is kept (the lead's reading of 10).
2. The app opens on the Workout tab while a workout is in progress (4).
3. An unfinished workout over four hours old asks Resume · Finish as it is · Discard (4); Finish as it is ends at the last logged set.
4. The Copenhagen Plank: one timed set of a side's length, ticked once for both sides (6c).
5. Distances: a planned number and a tick; no way to correct one until his mock (7).
6. The done card has no View session until Session detail (segment 9) exists; Finish lands back on the tab's day view until Workout complete (segment 6).
7. Main lifts with no est. 1RM show their percentage and an empty weight (12), loggable once PR B's editor exists.

## What did not go as planned

(Filled in as the work goes.)

Pull request A, as built:

- **The lock-screen seam was not built.** `LiveWorkoutModel` already holds all a card would show (`workout`, `workout.rest(at:)`, the session), and a protocol with no plug was dead code to the unused-code scan. The protocol comes with the card's first plug, in its own place (decision 1a is Ben's).
- **`saveSet` is the store's alone for now:** nothing in the app enters a number until the set editor (pull request B), which adds it to `WorkoutStorage`. The designed states write a weight with it.
- **Which exercises take a weight** was not in the code: `Exercise.takesWeight`, from his definitions (a percentage or a starting weight), and Hammer Row and Standing Calf Raises, machines that state none.
- **`workout.done` has no picture:** its mock (the Workout demo's "Today done") draws What you did and View session, which wait for logged sets on a finished workout and for Session detail.
- **Finish workout with exercises not logged asks in the system's dialog** ("5 exercises not logged", Finish Workout), standing in for the skip sheet until its reasons are built (NEEDS BEN).
- **A superset's members are cards under a "Superset" label** that holds the rest after a round; the demo draws them inside one card. To align in B.
- **The overview's `changed` call to Home stays:** it also takes the overview off the path. The bell makes it read twice.

The review (a second agent, of pull request A): one Critical and six Important, all taken.

- **Critical: an open workout outlived its run** and blocked every later start silently. Ending a run, or starting the next, now finishes its workout as it is in the same transaction; the open workout is read only of the run the app is on; a start that writes nothing throws, so the alert says it.
- **A session's id is stored, so it is given**, made from the name only when none is: a renamed session keeps its id (`Program.Session(_:id:on:…)`).
- **`workout_exercise` left `v6`**: nothing writes it before the RPE row, which brings its table with its screen.
- **A protocol's tick stores its zone** (`ticked_zone`), as anything Ben did does.
- **A test week's heavy single** is logged with its weight alone.
- **The tab's strip and its day card read one rule** for a missed day (`RunProgress.isMissed`); Home keeps `isNotLogged`.
- **The four-hour question is asked on every read**, so an app left open overnight asks when it comes back, until he answers Resume.
- Minors taken: a skipped rest marks every set logged in the latest millisecond; the haptic places run only after a write that went through; Start takes the day's first session not done; the stale lines in `AGENTS.md`. Not taken: each write is read twice (the model's own read, then the bell's).

Pull request B was split in two (worker `seg5b`): **B1** (`feat/ios-live-workout-b`) the set editor, the RPE row and the card closing, the last time (5A), a superset as one card and Ben's haptic picks; **B2** timed sets and the time editor (`live.timed`, `live.timeEditor`, whose mocks wait uncommitted), and Note if cheap. B1, as built:

- **Migration `v7`, `workout_exercise`:** an exercise's RPE (6 to 10, or none), one row an exercise a workout. Discard removes it with the rest.
- **`WorkoutStorage` gains `saveSets` (This set or All sets in one write), `rate` and `lastTimes(of:)`.** `saveSet`, the fixtures' own, is gone into `saveSets`.
- **The last time is the exercise's, of any run:** an accessory starts from it set by set; a weight entered today carries to the sets after it; a main lift never takes it. A failed read is said in the alert, and the workout opens without it.
- **The card stays open on its RPE row** after its last set (a superset's member too), and closes 450 ms after the slider is let go with a rating (the demo's `setTimeout(…, 450)`). Without the progression prompt (segment 6) every rating closes the card.
- **A superset is one card** (issue 152, 8): the demo's members inside, its heading the round rest, "Round 2 of 3" or "✓ 3 rounds"; a closed member says "✓ · RPE 7".
- **Haptics:** the lead's message of 2026-12-01 gave Ben's picks; `WorkoutMoment.tap` holds all nine, five play today (finish, log, protocol tick, RPE step, rest at zero), PR, timed set and Reorder are recorded for their moments. The lab's `HapticTap` left the Debug-only lab to be the app's vocabulary.
- **Not drawn:** Detail · Swap · Note (no dead buttons; Note may come with B2), the PR tags (segment 6). The wheels are the system's, each drawing its own band where the demo draws one across both.

Defaults taken in B1 (NEEDS BEN):

1. A weight not known yet (an accessory's first time) opens the editor on 123, the weight field focused: the wheel has no number to start from. On the wheel it reads 0.
2. The weight wheel runs 0 to 1,000 lb, the reps wheel 0 to 50; more is typed.
3. All sets writes the weight and reps into logged sets too (the demo does), each staying logged.
4. The "Last …" line writes the weight again wherever it changes ("Last 160 lb × 8 · 155 lb × 8"); the demo only draws one weight.
5. Every rating closes the card, a main lift's included.

B2 (worker `seg5c`) is split in two: **B2a** (`feat/ios-live-workout-b2`) Remaining sets and distances; **B2b** timed sets, the time editor and the timed set's haptic (`live.timed`, `live.timeEditor`), and Note if cheap. B2a, as built:

- **Remaining sets replaces All sets** (Ben, 2026-12-01, issue 152): ✓ keeps the numbers in the set opened and in every later set not logged, never in a logged one (`SetEditor.keeps`). B1's All sets wrote into logged sets too; `remainingSetsLeavesALoggedSetAlone` fails without the fix (checked by putting the old rule back). A logged set opened to be corrected still takes the change. One reference changed, `live.setEditor`, for the word.
- **Distances** (decision 7: 1A, 2A, 4A): a distance alone is its meters in the load column, headed Meters, and a tick; a carry is Lb, then Meters (`ExerciseCard`'s private `Columns`, the one place a card's middle columns are decided). A tap opens the set editor on a wheel of meters: `SetEditor.Produces` (reps or meters) and one `amount` replace the editor's `reps`, so the time editor is one more case, not a third set of properties. The step is the distance's size's, chosen here: under 100 m by 10, under 1000 m by 50, else by 100 (`SetEditor.metersStep(from:)`), counted from the number there and never rounded; the wheel runs 20 steps past it. Remaining sets and 123 apply.
- **No picture of a distance:** the export has no distance mock; Ben's page of options is the picture (https://claude.ai/artifact/M8uPyZ86jooUgfQFgCJDMK). Mac tests on his own Pillars' Sunday (`LiveFixture.bensSunday()`).
- **The Easy Run** is still a planned time and a tick: a run inside a workout is open with Ben.

Defaults taken in B2a (NEEDS BEN):

1. The meters wheel's thresholds (under 100 m by 10, under 1000 m by 50, else 100) and its length (20 steps past the distance there; more is typed).
2. A carry's load column says "Lb" where every other weighted card says "Weight", as his page drew 2A.
3. The meters wheel starts at the distance's remainder (255 m: 5, 55, …), never rounded; 0 m is then typed.

The review (a second agent, of B2a): nothing Critical; three Important, all taken. The meters wheel was rebuilt from the value under the finger, so it reshaped while spinning: it is now counted from the distance it opened on, or the one typed before ◎ (`metersAnchor`). A typed number had no ceiling (a 19-digit number trapped the wheel's arithmetic): reps take under 1,000 and meters under 100,000, as a weight takes under 10,000 lb. The carry, weight and distance both, had no editor test: four now. Minors taken: one `LiveWorkout.Entry.takesMeters` for the three places that asked; `ExerciseCard`'s `Columns` says whether a card edits; stale comments. Not taken: `LiveWorkout.canLog` does not ask a distance set for its meters where the editor does; every planned distance has them.

**A fix from the phone, before B2b** (Ben, 2026-12-01: "the exercises on a second workout of the day are not logging"). His phone's database, copied read only, held the second workout (Upper Strength · Heavy Pull, through Do this today) with its protocol ticks and no set at all. Every exercise of that session takes a weight; he has no est. 1RM and no last time, so every row's weight was empty, and a tick on a set that cannot be logged returned without a word (`LiveWorkoutModel.tick`). The first workout that day (Run + Hips) had only bodyweight and timed work, so it logged: "the second of the day" was a coincidence. Now a tick on such a set opens the set editor on it (on 123), and ✓ keeps the weight and logs the set (`SetEditor.logsOnKeep`); closed, nothing is kept. A tap on the weight itself still only keeps it. `LiveWorkoutTickWithoutWeightTests` failed before the fix. NEEDS BEN: that ✓ logs the set when a tick opened the editor.
The review of the fix: nothing Critical or Important. Minors taken: ✓ logs through `log(_:set:)`, which never opens the editor again and never takes a set back (a disagreement between `canKeep` and `canLog`, or a stale read, could otherwise have reopened the sheet); `openEditor` no longer shares `open`'s name; tests that the log is felt and that a failed keep logs nothing. Not taken, for B2b to keep in mind: a weighted timed set with no weight would open the reps editor on a tick (none exists today). On the device list: an alert raised as the sheet closes.

**Ben's gym notes, before B2b** (worker `seg5d`, pull request "gym notes"; 2026-12-01):

- **Delete workout** on the done card: a ••• beside View session, the system's dialog, `WorkoutStorage.deleteWorkout(week:sessionID:)` (the finished workout of that session of the run's week, and every row of its own; never the one in progress). A stopgap until Session detail (Ben: "we only need this temporarily until we have session detail"); the roadmap's segment 9 says it moves there. No mock draws its place (NEEDS BEN, with a screenshot).
- **View session** on the done card, the demo's tonal button, inert until Session detail (issue 152, 7).
- **The open card's name row closes it** (`LiveWorkoutModel.close`), and a closed card's name is the open card's size.
- **The RPE row**: the rating under the RPE label, the slider from the label's column to the card's edge. The only earlier mock with the rating by the label is the live demo's effort row B (`ef:'b'`, which puts it beside the label); the 2026-08-05 drafts all put it at the slider's right. Built from B, under the label as Ben said.

**Issue 152's changes, before B2b** (worker `seg5d`):

- **The Copenhagen Plank** is one timed set of 1:00, "switch sides at 0:30" in its target line, not per side (`PillarsSessions.swift`; Pillars and Pillars Hypertrophy): the second written exception to his definitions (30 s a side), beside Trap Bar Squat to Box Jump's.
- **A test week's heavy single** plans one rep (`.reps(1)`): the row shows 1 and logs it with its weight. `PlannedExercise.amount` is no longer optional; `isHeavySingle` keeps "Heavy single" in a session's plan.
- **A superset's sides** are 10 where a card's are 16: its members a little wider, its heading on their edges.
- **The RPE row's rating** is centred under the label (Ben, 2026-12-01).
- **Confirmed by Ben (2026-12-01):** the "Last …" line writes the weight again wherever it changes, up or down (B1 default 4; a test for both); the meters wheel's steps, under 100 m by 10, 100 to 999 m by 50, 1000 m and up by 100 (B2a default 1); Delete workout on the done card's ••• as the stopgap.
- **The skip sheet** (the demo's Jump to · Skip sheet) was rendered beside the app's system dialog for Ben to choose; nothing changed in the app.

**B2b, timed sets and the time editor** (worker `seg5e`, branch `feat/ios-timed-sets`), as built:

- **Which sets are timed is the exercise's:** `Exercise.Timing`, a hold or a carry (the time editor's seconds by 5) or other timed work (by 1); Ben's Copenhagen Plank is a hold, his Hip Mobility Flow (6:30) timed work. An exercise with no timing keeps a planned time and a tick: the Easy Run, as the brief says.
- **Migration `v8`, `workout_timer`:** the set running, one a workout, with the moment ▶ started it and the zone. Logging its set removes it in the same write; Finish, Discard, Delete and ending the run remove it and log nothing. A set that ran out while the app was killed is logged at the moment it ran out, with its set time, as the screen appears (`LiveWorkoutModel.settleTimer`): never from a model's initialiser or a read, whose write would ring the bell inside the read.
- **The rules (`LiveWorkout`):** `running` (its set time is the set's own, as planned or entered), `canStart` (the earliest set not logged, while none runs, with its weight when it takes one), no rest while a set runs (the demo clears it on ▶), and `Running.secondsDone` (whole seconds, at least 1, never past the set time).
- **The card:** ▶ in the ring (grey on a later set, the accent on the next), ■ while it runs, the moss tick once logged; the clock at the name's right counts the set down bare, and the rest after it reads "REST 1:42" on a timed card (a card of reps keeps its bare rest, as its mocks draw it). The running set's numbers open nothing.
- **The time editor:** `SetEditor.Produces.seconds`; the weight wheel at the README's 112 pt behind a hairline, then minutes (0 to 59) : seconds under one caption, "time"; the seconds counted from the time there, never rounded; 123 types digits, the last two the seconds (the demo's reading: "199" is 2:39), up to four. Remaining sets applies.
- **A weighted timed set with no weight** opens the time editor on ▶ (the review of 159), and ✓ keeps the weight and starts the set: the editor's flag is `ticksOnKeep` (it was `logsOnKeep`), doing what the tick meant.
- **Haptics:** start, stop and run-out play `WorkoutMoment.timedSet` (selection).
- **Pictures:** `live.timed` and `live.timeEditor`, on `Program.samplesWithCarry` (the demo's Timed sets switch on "Suitcase Carry, 0:45" adds the carry after Hammer Curl). The demo scrolls to the carry; the picture is of the page's top, so the carry card is cut by the tab bar there. No other reference changed.
- **Not built:** to failure (none of Ben's programs has it), a running set as a picture (no mock draws one), Note.

Defaults taken in B2b (NEEDS BEN):

1. Only the next set starts (the demo's rule); a later set's ▶ does nothing until the ones before it are logged.
2. The minutes wheel runs 0 to 59; more is typed. Typed digits are read as the demo reads them, so "199" is 2:39.
3. Finishing, discarding or ending the run with a set running logs nothing of it.
4. A set's time can be changed before it is run (a tap on a time not logged opens the editor), as a weight or reps can; the README speaks only of a logged time.
5. The Hip Mobility Flow is clocked (6:30 counting down) where it was a tick.
6. While a set runs, a set of reps logged in another exercise starts no rest (no rest shows while a set runs), and ✓ on an editor that ▶ opened elsewhere keeps the weight but starts nothing. Both follow the demo's rule of one clock.

The review (a second agent, of B2b): nothing Critical; one Important, taken: Remaining sets opened on an earlier set also rewrote the time of the set running, which moved its end (a shorter time logged it at once, some seconds in the past). `saveEdit` now leaves the set running out; `remainingSetsLeavesTheRunningSetAlone` failed before the fix. Minors taken: a time of 0:00 cannot be kept; a typed time is under a hundred minutes, so it shows again as the digits it was typed as. Not taken: a stored timer whose set the session no longer has (a program changed between builds) is not shown, and every ▶ then says "Could not start the set" until the workout ends. No build writes one today.

**The editor that came back (Ben's recording from the phone, 2026-12-01, evening).** On Functional Athlete's Upper Power · Push/Explosive, the editor a tick opened on DB Hang High Pull's set 1 (on 123) logged the set on ✓, closed, and slid straight back up on Set 1, again and again. Cause: the sheet's typed field ends its editing as the sheet leaves and writes its text back through the editor's binding, whose setter put the sheet's own copy of the editor back into the model after ✓ had cleared it, so the sheet presented again. Fix: the sheet's changes go through `LiveWorkoutModel.change(_:)`, taken only while that set's editor is open. `aChangeAfterTheEditorClosedOpensNothing` and `aChangeFromAnotherSetsEditorLeavesTheOpenOne` (Mac) and the journey `testTheEditorClosedByItsCheckStaysClosed` (the live demo's Barbell Row on 123, ✓, the editor stays closed) failed before the fix.
