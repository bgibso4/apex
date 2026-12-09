# A workout without a program: the build plan

rev1, 2026-12-03, for the lead. Read-only work: nothing was built or changed. Line numbers are of `main` at
`f35808eb`, under `apex-ios/Packages/ApexKit/Sources/` unless a path says otherwise. #313 (Edit sets) is open and
changes `Store+Workouts`, `Store+History`, `Store+SessionDetail`, `Store+ExerciseHistory`, `WorkoutRecord` and
`LiveWorkout`, so some lines will move by the time this starts; the names will not.

The mock and its findings: `~/projects/apex/apex-ios/build/noprog-mock/notes.md` (pictures 1 to 6).

**Planned against the recommended picks:**
- title "Workout"
- the empty-state card with Add exercise in it
- Add set always shown in this workout
- a workout logged while a program is paused stands alone, belonging to no run

A different pick changes only the screen PR (PR 2), except the paused one; see "If Ben picks otherwise".

## Order and dependencies

- **After #313.** This stacks on #313. Its set count per exercise is what Add set writes, and here Add set is how
  most sets come into being.
- **Migration number.** #313's migration lands as `v23`, so this one is **`v25`**, or the next number `main` lacks
  when it merges. `MigrationTests` reads the list from the migrator (since #309), so the number is one line.
- **Ben's picks.** PR 1 needs none of them. PR 2 needs the title and Add set picks. PR 3 needs the paused pick only
  if he goes the other way.

## 1. The migration (`v25`, `Store/Migrations+WithoutProgram.swift`)

**Today (v6).** In the `workout` table:
- `run_id TEXT NOT NULL REFERENCES program_run (id)`
- `week INTEGER NOT NULL CHECK (week >= 1)`
- `session_id TEXT NOT NULL CHECK (session_id <> '' AND …slug…)`

**The change.** All three become nullable together.

A check on a table that already exists means a rebuild, as `workoutChangePlanV20` did
(`Migrations+WorkoutChange.swift`): create `workout_new`, copy every row as it is, `DROP TABLE workout`, rename,
make the indexes again.

```sql
CREATE TABLE workout_new (
    id           … as today,
    run_id       TEXT REFERENCES program_run (id),
    week         INTEGER CHECK (week IS NULL OR week >= 1),
    session_id   TEXT CHECK (session_id IS NULL OR (session_id <> '' AND session_id NOT GLOB '<notSlugShape>')),
    started_at … finished_at, created_at, updated_at   as today,
    CHECK (finished_at IS NULL OR finished_at >= started_at),
    CHECK (updated_at >= created_at),
    -- A workout is of one session of one week of one run, or of none: all three, or none.
    CHECK ((run_id IS NULL) = (week IS NULL) AND (week IS NULL) = (session_id IS NULL))
) STRICT;
INSERT INTO workout_new SELECT … FROM workout;   -- columns named, never *
DROP TABLE workout;
ALTER TABLE workout_new RENAME TO workout;
CREATE UNIQUE INDEX workout_open ON workout ((finished_at IS NULL)) WHERE finished_at IS NULL;
CREATE UNIQUE INDEX workout_session ON workout (run_id, week, session_id);
```

- **Why the two-sided `=` check.** It is the shape `workout_change` already uses for its plan (v20), so the schema
  says "all or none" in one way.
- **`workout_session` stays as it is.** SQLite counts NULLs as distinct in a unique index, so any number of
  workouts without a program fit, and a run's session is still done once. Making it partial
  (`WHERE run_id IS NOT NULL`) would say the same thing with one more concept.
- **`workout_open` stays.** Still one open workout at a time, with or without a program. Start Workout already
  refuses while one is open (`Store+Workouts.swift:36`).
- **Children are safe.** Eight tables reference `workout (id)`. GRDB runs a migration with foreign keys off and
  checks them at the end (`foreignKeyChecks: .deferred`, the default, which v20 relied on), and the child rows
  never move. The test runs `PRAGMA foreign_key_check` after it.
- **There are no triggers on `workout`** (schema.sql has none).
- **Every existing row keeps all three values.** `schema.sql` is regenerated: the table appears as `"workout"`,
  quoted, as `"workout_change"` does after v20.

## 2. The type: what "without a program" is in Training

**`WorkoutRecord`.** `week: Int` and `sessionID: String` (`Training/WorkoutRecord.swift:10,12`) become one optional
value. All three or none, as the table says:

```swift
/// Which session of which week of its run a workout did. Nil for a workout without a program.
public struct SessionPlace: Equatable, Sendable { public let week: Int; public let sessionID: String }
public let place: SessionPlace?
```

The run is not on the record today (the store groups by `run_id`), and stays off it.

- **Why one optional value and not two.** The compiler then lists every reader of `week` and `sessionID`, and none
  can read one without the other. That list is the safety net for section 4. Expect about 25 sites; they are
  listed there.
- **`FinishedWorkout.run`** becomes `ProgramRun?` (`Training/FinishedWorkout.swift:7`).
- **History's read.** `HistoryStorage.history()` returns `[RunHistory]` today (`Store+History.swift:9`), keyed by
  run. It becomes:

  ```swift
  public struct WorkoutHistory { public let runs: [RunHistory]; public let withoutProgram: [WorkoutRecord] }
  ```

  so a run's workouts never hold one without a program, and every run-scoped reader (`RunProgress`, Program
  summary, Calendar's runs, a run's Progress page) stays as it is.
- **`LastTime.Origin`** is already optional (`Training/LastTime.swift`). Nil is "not of a program", and
  `Progression.wasHard` already treats nil as not hard.
- **`DoneSession`** (`Training/DoneSession.swift:18`) is only ever made from a run's workouts, so it gets
  `init?(_:)`.

### What "Workout" means in the model

It is not stored: `session_id` is NULL. It is the name of one value in Training:

```swift
extension Program.Session {
    /// A workout without a program: no exercises planned, no protocols, no kind (Upper, Lower or Run is a
    /// program's word). Its name is the title Ben picked (2026-12-0x, pick 1).
    public static let withoutProgram = Program.Session(id: "without-a-program", name: "Workout", kind: nil,
                                                       exercises: [], warmUp: [], postWorkout: [])
}
```

Every screen that names a workout by `session.name` then says "Workout" with no branch:
- the live header
- Home's resume card
- History's row
- Session detail
- Workout complete
- Calendar's day card

Every screen that plans from a session gets nothing planned with no branch: no Warm-up or Post-workout tabs
(`LiveWorkoutModel.parts`, `LiveWorkoutModel.swift:128`, is `[]` when both are empty), and no Upper or Lower pill
(`QuickPill.swift:21-23` reads `session.kind`).

The id is never written, since the column is NULL. Nothing looks it up in a program, because there is no program.
The title lives in that one line, so a later "a name of its own" changes one place.

The eyebrow is the one place that needs the program: "Without a program" where "Pillars · Week 3" goes. It is
written once, as `WorkoutRecord.place == nil`'s words in ScreenModels (`ProgramLine.withoutProgram`), and used by
the live header, Workout complete, Session detail, Calendar's day card and History's group title.

## 3. The store: every statement that changes

All under `Store/`. Every write to the open workout keys on `finished_at IS NULL`, not on a run (Notes,
Progressions, SkipReasons, Timers, WorkoutOrder, the sets, the protocols, finish, discard), so none of them change.

| Where | Today | Change |
|---|---|---|
| `Store+Workouts.swift:17-19` `openWorkout()` | `JOIN program_run … WHERE run.ended_on IS NULL`: a workout without a run is never found | `LEFT JOIN`, `WHERE finished_at IS NULL AND (workout.run_id IS NULL OR run.ended_on IS NULL)` |
| `Store+Workouts.swift:28-43` `startWorkout(week:sessionID:at:in:)` | inserts from the open run | unchanged; a new `startWorkoutWithoutProgram(at:in:)` inserts with all three NULL, under the same `NOT EXISTS` open check, and throws `notStarted` the same way |
| `Store+Workouts.swift:284-288` `workout(_:in:withWhatItHolds:)` | reads `week`, `session_id` | reads them as optionals into `place` |
| `Store+Workouts.swift:240-251` `finishedWorkouts(ofRun:)` | `JOIN program_run` | unchanged: a run's workouts, which is what its callers want |
| `Store+History.swift:9-25` `history()` | groups by `run_id`; a NULL key would be dropped | returns `WorkoutHistory`; rows with `run_id IS NULL` go to `withoutProgram`, oldest first |
| `Store+History.swift:56-75` `finishedWorkouts(in:)` | `workouts[row["run_id"]]` | the key becomes `String?` |
| `Store+SessionDetail.swift:14-31` `finishedWorkout(_:)` | `JOIN program_run`: Session detail of one fails with nothing found | `LEFT JOIN`; `run` is nil when `run_id` is NULL, and the run's workouts are not read then |
| `Store+ExerciseHistory.swift:18-20` `lastTimes(of:)` | `JOIN program_run`: such a workout is never "last time", so the next one never starts from it | `LEFT JOIN`; `origin` nil when the run is NULL |
| `Store+ExerciseHistory.swift:63` `liftHistories` | joins `workout` only | unchanged: PRs and est. 1RM already count every finished workout |
| `Store+ProgramRuns.swift:112-118` `endCurrentRun` | finishes the open workout `WHERE run_id = (open run)` | unchanged on purpose: NULL never equals, so ending a program leaves a workout without one open. A test pins it |
| `Store+ProgramRuns.swift:139-141` `removeUnbegunRun` | `NOT EXISTS (… WHERE run_id = program_run.id)` | unchanged: a workout without a program never makes a run "begun" |
| `Store+OldRecords.swift:67-72` | inserts old workouts with their run | only the type changes (`place:`). Old sessions always carry a `programID` (`Training/OldRecords.swift:43`), so the import makes no workout without a program. Old sessions of a program this build cannot place stay dropped, as today; making them workouts without a program is a later choice, not this build's (made 2026-12-09, issue 234: `docs/plans/2026-12-02-old-records.md`) |

**Exports.** None exist in the code today: no `Store+Export`, nothing writes CSV or a backup. When one comes, it
reads `place` like any reader. Nothing to change now.

## 4. Every reader to change

Found two ways: every `.week` and `.sessionID` of a record, and every lookup of a workout's program. The compiler
will confirm the list once `place` is optional.

**Kept as is: run-scoped.** These only ever see a run's workouts, from `finishedWorkouts(ofRun:)` or
`WorkoutHistory.runs`. Each reads `place` with `compactMap`, never `!`:
- `ScreenModels/Program/RunProgress.swift:91,168`
- `ScreenModels/Program/BlockSoFar.swift:32`
- `ScreenModels/Summary/ProgramSummary.swift:166`
- `ScreenModels/Progress/TrainingWeek.swift:74`
- `Training/DoneSession.swift:18`
- `Training/CarryOver.swift:269,315`

**Changed: they meet a workout without a program.**

| Where | Change |
|---|---|
| `Training/LiveWorkout.swift:135-153` init | `program: Program?`. `rests = program?.rests ?? .byKind`; `programs = (program.map { [$0] } ?? []) + Program.builtIn`; `planned = program.map { $0.planned(session, inWeek: week) } ?? []` with `session` `.withoutProgram`. Every exercise then comes from `record.changes`, as Add exercise's do today (`LiveWorkout+Changes.swift:31-35`) |
| `Training/WorkoutSummary.swift:62` | `program: Program?`, passed through. `setsPlanned` stays the sum of the adds' plans; a `hasPlan` (`program != nil`) decides how it is said |
| `ScreenModels/WorkoutSummary+Lines.swift:5` `setsLine` | "10 sets" when there is no plan, else "10 of 21 sets" (mock 5) |
| `ScreenModels/Workout/Complete/WorkoutComplete.swift:69` eyebrow | "Without a program" (mock 6) |
| `ScreenModels/Workout/Complete/WorkoutComplete.swift:77` Sets stat | no " / 21" without a plan (mock 6) |
| `ScreenModels/Workout/Live/LiveWorkoutModel.swift:20` | `program: Program?` |
| `ScreenModels/Workout/Live/LiveWorkoutModel+Cards.swift:7` eyebrow | "Without a program" |
| `ScreenModels/Programs/ProgramsModel.swift:222-237` `liveWorkout(…)` | with `record.place == nil`: `program: nil`, `session: .withoutProgram`, whatever run is on or paused. Today it returns nil without a run, so the open workout would never show |
| `ScreenModels/Workout/WorkoutModel.swift:216` `follow()` | compares `place`, not `sessionID` |
| `ScreenModels/Home/TodayCard.swift:32` | an open workout without a program is the Resume card, on Home and the Workout tab, whatever the run says. Today only an open workout of the run's session is |
| `ScreenModels/Home/ResumeCard.swift:28-29` | `program: Program?`; title "Workout" from the session |
| `ScreenModels/History/HistoryEntry.swift:8-11,34-70` | `program`, `run` and `runID` become one optional `Run { program, run, id }` (all or none again); `entries(of: WorkoutHistory, …)` interleaves both lists by start, so PRs are judged against every workout before, as today; `isMoved` false; `trained` from `summary.added` |
| `ScreenModels/History/HistoryGroup.swift:25-62` | groups by `entry.run?.id`. A run of entries without a program is a group titled "Without a program" with no date, no block labels, one card a month. With the "stands alone" pick, one done mid-run splits the run's group, as the notes say |
| `ScreenModels/History/HistoryFilter.swift:22-23` | the program filter matches `entry.run?.program.id`; kinds already miss it (`kind` nil) |
| `ScreenModels/History/HistoryRow.swift:24` id | uses `record.id`; the session id is the same for every such workout |
| `ScreenModels/Progress/ProgressHistory.swift:24-48,71` | takes `WorkoutHistory`; `isDeload` false without a run; `entries(of: run)` already filters by run id. Six months and All time count these workouts through `entries(in:)`; a run's page does not |
| `ScreenModels/Calendar/CalendarModel.swift:247-248,277-280` | the eyebrow says "Without a program"; `LabelledRun` only for entries with a run |
| `ScreenModels/Calendar/CalendarDayCard.swift:44` | none: `session.name` is "Workout" |
| `ScreenModels/Exercise/ExerciseSession.swift:53` | `program:` says "Without a program" |
| `ScreenModels/Session/Detail/SessionDetailModel.swift:63-68` | `workout.run == nil`: `program: nil`, `session: .withoutProgram`, no NotInThisBuild |
| `ScreenModels/Session/Detail/SessionDetailPage.swift:62` | builds its `LiveWorkout` with `program: Program?` |
| `ScreenModels/Program/AccessoriesPlan.swift:47` | check where its `workouts` come from: if from all entries, filter to the run |
| `ScreenModels/Home/HomeModel.swift:100-106` `secondary(of:)` | `.paused` (and the no-program card's line, `ActionCard.swift:28`) starts a workout without a program and opens it, instead of doing nothing |
| `ScreenModels/Workout/WorkoutModel.swift` (the no-program content) | the same action on the Workout tab |

**The units code I just wrote** has nothing that reads a run. `Measures`, `SetValues.kilograms`, `holding` and
`LiveWorkout.rows`' `Weight` carry work the same, and a done-before exercise arrives with last time's weights,
kilograms included. One store test covers a kg set in a workout without a program, logged, finished and read back
by History and Session detail.

## 5. The live workout with no plan

Nothing is planned, so every exercise is an add (`workout_change`, `replaces` NULL), with the plan kept on the row
(v20).

- **Done before.** `WorkoutChange.Plan(last:)` (`Training/WorkoutChange.swift:51-62`) plans last time's set count,
  kind and first amount. The rows start from last time's sets (`LiveWorkout.rows`, `fromLast`), with weights and
  kilograms. This is Add exercise's behaviour today, unchanged.
- **Never done.** Today an add plans `setsWhenNeverDone = 3` (`WorkoutChange.swift:48`). The mock shows one empty
  set: a dim "–" for weight and reps, the next set's ring, and "No history yet" for the line.
  - **Plan:** `Plan(last:)` takes the count when never done from its caller: 1 in a workout without a program, 3
    with one (unchanged).
  - **NEEDS BEN:** the picker's n-a-saved says "1 set, no history yet" in general. Should a program's adds go to 1
    too? Default: no, unchanged.
  - **To check first:** a never-done add plans reps 0 (`WorkoutChange.swift:59`). The test pins "–", not "0", and
    the fix goes in the row's values if it reads 0.
- **Add set.** It writes #313's set count. Shown at the card's foot whenever the workout has no program, and through
  ••• › Edit sets otherwise (`LiveWorkoutModel.showsAddSet(_:)`, one rule).
- **"Added" tag.** None: every exercise in this workout is added, so the tag says nothing (`isAdded && program !=
  nil`).
- **Progression prompt.** As for any added exercise today. No rule changes.
- **Empty state.** Zero exercises: a card "No exercises yet / Add them as you go. Each one starts from what you did
  last time." with Add exercise. ••• keeps Add exercise.
- **Picker.** With nothing in the workout, Do it next and Add to end become one "Add". The pair returns from the
  second exercise.
- **Finish.** One part, so Finish workout. Finishing and discarding are the existing writes, keyed on `finished_at
  IS NULL`. Workout complete reads as Session detail's top card does (section 4).
- **Swap.** It works. Its subtitle "<exercise> stays in the program" is dropped with no program.
- **Order.** Reorder (`order`) works unchanged: every slot is an add.

## 6. Tests first

Each is written and seen to fail before its code.

**Store (`Tests/StoreTests/WithoutProgramStoreTests.swift`, the real store in memory):**
1. `v25` keeps every workout before it with its run, week and session, and loses no child row:
   `migrate(upTo: "v23")`, insert a workout with sets, a change and a note, `migrate(upTo: "v24")`, read all back,
   `PRAGMA foreign_key_check` empty.
2. The table refuses one or two of the three: run without week, week without session, and so on (parameterised
   over the six shapes). It takes none, and it takes all three.
3. Two workouts without a program fit, finished on different days, and the open-one rule still holds: a second
   start throws `notStarted`.
4. `startWorkoutWithoutProgram` with no run, with a paused run and with a running run. Each is found by
   `openWorkout()` with `place == nil`.
5. Ending the run leaves a workout without a program open. A run scheduled ahead and ended with only such a workout
   on its days is still removed as unbegun.
6. `history()` puts it in `withoutProgram`, never in a run's.
7. `finishedWorkout(id)` reads it with `run == nil`.
8. `lastTimes` finds it as last time, with `origin == nil`, ahead of an older workout of a program.
9. `liftHistories` counts it.
10. A kg set in it round trips (units).

**Training:** `LiveWorkout` with `program: nil` and two adds (one done before, one never) gives two entries in
order: last time's sets, and one empty set. No parts.

**ScreenModels (`Tests/ScreenModelsTests/`, `LiveFixture` and the real store):**
- Home with no program: the line starts a workout and opens it. Paused: the same, and the run's pause and dates are
  unchanged afterwards.
- The live model with no program:
  - eyebrow "Without a program", title "Workout", parts `[]`, the empty card
  - Add exercise as the single "Add"
  - Add set shown without Edit sets
  - a never-done set shows "–"
  - finish leads to Workout complete with "Without a program" and Sets "10" with no " / "
- Resume after a kill: the open workout without a program is the Resume card, titled "Workout", with a program
  running too.
- History:
  - the "Without a program" group and the row "Workout · 3 exercises · 10 sets · 1 PR"
  - the Upper pill misses it, All and PRs keep it
  - a PR in it is judged against the run's workouts before it, and a later run workout's PR against it
- Session detail: the top card, no Target lines, delete and edit (Edit session writes sets by workout id, so it
  should just work).
- Calendar: its day is done (moss), and the card is "Without a program" · "Workout".
- Progress: All time counts it; the run's page does not.
- Exercise detail: its session line says "Without a program".
- A failing read (`FailingStorage`) of `history()` still gives `.failed`, not the empty state.

**Journey:** one, in PR 2: tap the line on a fresh database with no program, add an exercise, log a set, finish,
see it in History. It must pass `make steady` ten times.

## 7. The pull requests

1. **PR A: data (store, Training, readers).** No screen changes.
   - **Contains:** the migration, `SessionPlace`, `WorkoutHistory`, the store changes, `Program.Session.withoutProgram`,
     and every reader in section 4, so a workout without a program is kept and said rightly wherever it is read.
     The words come with it ("Without a program", "10 sets"), being one line each where the reader is touched.
   - **How it is proved:** nothing in the app can create such a workout yet, so it is proved by store tests and by
     ScreenModels tests that insert one through the store. Behaviour-neutral for Ben.
   - **Pictures:** none change, since no existing state holds such a workout. `make gate` must show every reference
     unchanged.
2. **PR B: the live workout and the way in.**
   - **Contains:** Home's and the Workout tab's line, the empty card, the single Add, Add set always, the
     never-done single set, the Added tag dropped, Swap's subtitle, the journey.
   - **Designed states:** `live.withoutProgram.empty`, `.picker` and `.exercises` (2a, 3, 4a).
3. **PR C: where it is read back.**
   - **Designed states:** History's group and row (5), Session detail (6), Workout complete, Calendar's day card,
     Exercise detail's session row.
   - The model side is already in A, so this is states, pictures and any screen-only layout (Session detail's Sets
     with no "/").

**Mocks (the lead, 2026-12-03).** They become the reference through the decision trail, and only once Ben has
picked. PR B's first commit adds `apex-ios/docs/decisions/<date>-workout-without-a-program/` holding:
- the pictures he chose from (`build/noprog-mock/*.png` and `notes.md`)
- his words and his picks
- the README's "Decided by Ben" lines

The screen is then compared to those pictures, as it would be to an export page.

**When.** PR A waits on no pick, since Ben has asked for the feature twice. It is built as soon as the lead gives
a seat. The 3-to-1 question for a program's adds is with Ben as issue 316, point 3, default "no".

## If Ben picks otherwise

- **Title is the date (2b).** Change `withoutProgram`'s name rule into a function of the day: one place, PR B and C
  only.
- **Add set only through Edit sets (4b).** Drop the `program == nil` half of `showsAddSet`: PR B only.
- **The sheet opens straight away.** One line in the start action: PR B.
- **A workout done while paused belongs to the paused run** (with a grey tag, as Moved). Then the paused case writes
  `run_id` with no week and session, and the check becomes "week and session together; a run without them only
  while…". That makes the run's dates, `RunProgress` and Program summary meet a run workout with no session, and
  is a larger change to PR A. Ask before A starts if there is doubt.

## Not checked

- `AccessoriesPlan.swift:47`'s source of `workouts` (one look when A starts).
- Whether a never-done add shows "0" or "–" for reps today.
- The exact lines after #313 merges.
- Nothing here was built or run.
