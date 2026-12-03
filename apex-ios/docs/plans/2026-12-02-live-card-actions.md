# The live card's actions: Note, to failure, Reorder, est. 1RM, Swap, Add exercise

Worker `seg5x`, 2026-12-02. What `docs/superpowers/handoff.md` ("Left from segments 5 and 6") lists as not built on
the live workout's cards. Design: `design/export/app/live.dc.html`, `workout-notes.md`, `workout-decisions.md`,
`logging-decisions.md` (Locked turns only).

## 1. Note on a card (pull request A)

**The demo** (`live.dc.html`: `openNote`, `saveNote`, the Note sheet): the open card's foot is Detail · Swap · Note,
three tonal pills. Note opens a sheet (the app's sheet: ✕ discards, a blue ✓ keeps) titled Note, with one text field
holding the draft ("Note for Barbell Row" as its placeholder) and three chips under it, "felt heavy", "machine busy",
"form cue": a chip adds its words to the draft, after ", " when the draft has text. ✓ keeps the draft trimmed.
A card with a note shows it above the foot: a ✎ and the note in grey, 12 px; a tap opens the sheet on it.

**Storage:** none new. `workout_note` (v11) already holds one note an exercise of a workout, and the open workout's
read already reads it (`WorkoutRecord.notes`). One write is added: `WorkoutStorage.note(exerciseID:_:)` on the open
workout, through `Store.replaceNotes`' shape (changed in place, made, or removed when blank). Session detail then shows
and edits the same record.

**States:** the card with a note (a designed state from the demo: the Barbell Row card with "felt heavy" saved), the
sheet open. The sheet's draft is the screen's (never stored until ✓).

## 2. To failure (pull request A)

**The rule is written** (`workout-notes.md` "Timed sets" and "The progression prompt"; `workout-decisions.md` turn on
the timed card, Locked; `logging-decisions.md` "Timed sets", "Rest after a timed set"):

- A set to failure is a timed set with no time to reach: its target line reads "To failure", its value is empty until
  run, ▶ counts its clock **up** until ■, and ■ writes the time held as the set's value and starts the prescribed rest.
- No progression prompt ("Going to failure gets no prompt: there is no target to raise").
- PRs: the app has two kinds, est. 1RM and rep records; a time is neither, so a hold to failure is never a PR (as any
  timed set today).
- The rest is prescribed, never worked out from how long he held.

**Model:** `SetWork.Amount.toFailure`, a timed amount with no seconds. None of Ben's programs asks for one; the demo's
sample does (Plank, on the switch "Hold to failure"), so the designed state adds it to the sample as the carry is added.

## 3. Reorder (pull request B)

**The demo** (`live.dc.html`, "Reorder (earlier round 34a, 35b)", Locked in workout-decisions turn 416): ••• › Reorder
opens a large sheet, ✕ discards and ✓ keeps; Done (finished exercises, grey, their tally, not movable) and Remaining
(rows dragged, a superset one row; the dragged row has the accent outline and a dashed slot where it lands); an added
row swipes to a grey bin (no added rows until Add exercise). Pick-up and drop play Ben's light haptic. ✓ lands on the
Exercises part.

**Storage:** the order is Ben's choice in a workout and must survive a kill, so it is stored. Migration `v15` (the
first free name; `v14` is seg14's): a `position` for each slot of the workout, in a table of its own
(`workout_order`: workout, slot id, position), since a slot is an exercise or a superset and `workout_exercise` is one
row an exercise. A workout with no rows keeps the session's order.

## 4. Est. 1RM entry: not built

No demo draws it (Program Preview Demo: "Not drawn: a main lift with no est. 1RM"), and Ben said on issue 111 that an
est. 1RM is asked for at Start or in a small onboarding, both waiting for his mocks (`docs/roadmap.md`, "Waiting on
design"). Reported to the lead; nothing built.

## 5. Swap and Add exercise (pull request C)

Both pick an exercise from All exercises' list and store (segment 14, pull request #242, migration v14), worker
`seg5w`.

**The picker** is All exercises' catalog (`ExerciseCatalog(programs:stored:)`), its rows (`ExerciseRow`) and its
search (`AllExercisesPage.sections(matching:filter:)`), shared, not copied. It leaves out an archived exercise and
one already in the workout: everything a workout holds is keyed by exercise id, so an exercise is in it once.
The demo's Swap sheet ranks four suggestions by movement pattern and an optional reason (round 17a); the app holds
no movement patterns, and the brief makes the list All exercises', so Swap's sheet is the same picker with no
reason (NEEDS BEN). Add's ✓ places the pick Next (after the open slot) or At the end (round 28a-32a).

**Storage: migration `v17`, `workout_change`** (workout, exercise, `replaces`: the planned exercise it stands in
for, or nil for one added). A table is truly needed: no table holds which exercise stands in for a planned one, nor
an exercise the session does not plan, and both must survive a kill and reach Workout complete, Session detail and
History. `workout_exercise` (v7) is one row an exercise for its RPE and would need the same migration to hold it.
It depends on nothing of v16. One row an exercise a workout; Undo swap and the bin remove the row.
- A swap of a slot's first exercise rewrites `workout_order.slot_id` in the same write (seg5z's note).
- Add's Next writes the new order in the same write as the row (`reorder`'s statements, shared).
- The read gives `WorkoutRecord.changes`; an exercise Ben added to the app comes with it from the `exercise` table,
  a built-in one is found in the programs (`LiveWorkout`).

**The live workout:** a swapped-in exercise takes the planned one's place, sets, reps and rest kind; its weight
starts from its own last time, never from a percent of the other lift's est. 1RM. An added exercise is a slot of
its own laid into `LiveWorkout.exercises` before `WorkoutOrder.arranged`, with last time's sets and reps, or 3 sets
to fill in when never done (the demo: "Never done, you fill in the first set"; `0/3`). Its last time and PR history
are read when it comes in.

**Defaults (NEEDS BEN):** Swap is offered while the exercise has nothing logged (a swap would strand logged sets);
swapped, the pill reads Undo swap, again only while nothing is logged. A swapped-in exercise's PRs are judged
against its own history (the demo shows none, its sample having no history).

## Where it stands

- [x] A: Note on a card (#246, merged 979500e)
- [x] A: To failure (#246, merged 979500e)
- [x] B: Reorder (coded by seg5z; see its hand-off)
- [ ] C: Swap, Add exercise (waits on #242)

## Hand-off (seg5x, 2026-12-02 evening): plan written, no code yet

Context ran out reading the docs. Pointers for the next worker, so the reading is not done twice:

- **Note write:** mirror `Store.rate(exerciseID:rpe:)` (`Store+Workouts.swift`) for the open workout; reuse
  `Store.replaceNotes`' UPDATE / INSERT ... WHERE NOT EXISTS statements for one exercise, and DELETE when
  `WorkoutNotes` would drop the text (only spaces). Add `note(exerciseID:_:)` to `WorkoutStorage`
  (`Training/WorkoutStorage.swift`); the open workout's read already fills `WorkoutRecord.notes`
  (`Store.workout(_:in:withWhatItHolds:)`). Store+Notes' doc comment ("written only by Edit session") and AGENTS.md
  "Data" (v11 sentence) change with it.
- **Card foot:** `Screens/Workout/Live/ExerciseCardView.swift` ~line 150 draws Detail alone in the first of three
  places; Swap stays out until C, Note joins as the third pill (demo: Detail · Swap · Note). The saved note line
  (✎ + note, 12 px grey, tap opens the sheet) sits above the foot (`live.dc.html` lines 201-205).
- **Note sheet markup:** `live.dc.html` line 424 (title "Note", ✕ / ✓, field with placeholder "Note for <name>",
  chips "felt heavy", "machine busy", "form cue", 32 tall, 12/600, border `#2C3039`); logic lines 748-754.
- **To failure:** `Training/SetWork.swift` (`Amount`), timed logic in `ScreenModels/Workout/Live/LiveWorkoutModel+Timed.swift`
  and `CardClock.swift`; `Progression` must skip it. The demo's target string is "To failure" and its ghost
  "Last 0:52 · 0:47 · 0:41" (`live.dc.html` line 1039). The designed state would add Plank to the sample as
  `Program.samplesWithCarry` adds the carry (`TestSupport/DesignedState.swift` ~line 111).
- **Reorder:** demo logic `live.dc.html` lines 966-1000; Locked in workout-decisions lines 403-417 (no undo toast).
  Migration name v15 must be settled with the lead (v14 is #242's).
- **Est. 1RM entry:** not built, see section 4. NEEDS BEN: where it is asked (issue 111 says his mocks).

## Hand-off (seg5y, 2026-12-02 night): PR A coded, not pushed

Usage limit reached. Branch `feat/ios-live-card-actions`, commits 0fbcb3a and the hairline fix after it, NOT pushed.
Done: `Store.note` / `WorkoutStorage.note`, `NoteSheet` + `NoteSheetView`, the note line and the Note pill
(Detail · Note, Swap's place empty until C), `SetWork.Amount.toFailure` (counts up, logs time held, Finish logs it,
no prompt or PR), designed state `live.failure` with mock and picture; live.exercises/rpe/prompt re-recorded (the
Note pill). `make fast` and `make lint` green before the hairline fix. Images: `~/projects/apex/apex-ios/build/seg5y/`.

Next for PR A:
1. Merge origin/main (#243 is merged, 67f1b11), `make fast`, `make lint`, `make retest ONLY=ApexSnapshotTests/LivePictureTests`.
2. Not seen: the Plank card in the app below the fold (picture is the page top; add `.defaultScrollAnchor(.bottom)`
   to `LiveWorkoutView`'s ScrollView as a throwaway, `make run STATE=live.failure`, screenshot, revert).
3. Docs: Store+Notes comment done; AGENTS.md "Data" v11 sentence and "The Workout tab" (Note, to failure) not yet.
4. `make unused`, `make affected`, push, PR, review by a second agent, `make gate`. No journey (lead: never extend
   LiveWorkoutJourneyTests; Note's rules are Mac-tested).

NEEDS BEN: Note pill in the second place until Swap exists; a to-failure target drops the RPE cap; plan rows say
"3 × to failure"; the Note sheet and the saved-note card have no mock (the renderer finds two tappable "Note"s and
cannot tap the demo's ✓ svg), so they were checked by eye only.

## Hand-off (seg5y, 2026-12-02 late): A merged, B not started

PR A merged as #246 (979500e). The hand-off above is done. This branch, `feat/ios-live-reorder` (off main), holds
only this note.

For B (Reorder), read only these:
- The demo's ✓ (`reDone`, `live.dc.html` ~line 992): finished slots keep their places in the order, and the
  remaining slots fill the other places in the new order. The sheet opens on the slots not finished
  (`openReorder`). A superset is one slot. Drag pitch is 60 and the drop index is `round(dy / 60)`. There is no
  undo toast (Locked, workout-decisions lines 403-417). Swiping to the bin applies only to added rows, which C
  brings.
- Migration `v15` (`Store/Migrations.swift`): `workout_order` (workout, slot id, position). With no rows, the
  session's order holds. The live order is read where `LiveWorkout` builds `exercises` from `session` (its init).
  Card order is `LiveWorkoutModel.cards` (now in `LiveWorkoutModel+Cards.swift`).
- `LiveWorkoutJourneyTests` is at 19.2 of 20 s: never add steps to it (the lead). Reorder's rules are Mac tests,
  plus the designed state `live.reorder` if the renderer can reach it (••• › Reorder: the "•••" name exists).
- Lessons from A: the renderer cannot tap a sheet's ✓ (an unnamed svg); `DesignedState.swift` is at the 400-line
  lint limit (move code into `DesignedState+*.swift`); `LiveWorkoutModel` is at the 250-line type-body limit (add
  through extensions).

## Hand-off (seg5z, 2026-12-02 night): B in pull request #250

B (Reorder) is built: `ReorderSheet` / `ReorderSheetView` / `ReorderList` (shared with the lab), `LiveWorkout.order(remaining:)`
(the demo's `reDone`; a slot finished while the sheet is open keeps its place, and the drag is merged, never thrown
away), migration v15 `workout_order` (`Store+WorkoutOrder.swift`). No designed state: the renderer meets two tappable
"•••" on the live demo; the sheet was checked by eye (`~/projects/apex/apex-ios/build/seg5z/reorder-sheet.png`).

For C (Swap, Add exercise), from #250's review:
- A slot is keyed by its first exercise (`WorkoutOrder.slotID`). A Swap of a slot's first exercise (or a superset's
  first member) changes that id: C must rewrite the matching `workout_order.slot_id` in the swap's own write, or the
  slot falls to the end (`WorkoutOrder.arranged`). Added exercises are not in `program.planned`: C must lay them into
  `LiveWorkout.exercises` before `arranged` runs, so Reorder sees them (and gives them the swipe-to-bin row).
- Not verified on the phone: press-and-hold pick-up inside the scrolling sheet (the lab's pattern).

## Hand-off (seg5w, 2026-12-02 night): C planned in section 5, store tests red, no product code

The harness loaded `AGENTS.md` whole into context (the CLAUDE.md `@AGENTS.md` include); hand-off at ~40%. Branch
`feat/ios-live-swap-add`, not pushed. Section 5 above is the design; build it as written. Already read, so do not
read again: the demo's Add and Swap logic (`live.dc.html` lines 879-1025: Add's `place` puts the pick after the first
unfinished slot (Next) or last (At the end); its seed line is "Last 120 lb × 10", or "Never done", 3 sets; Swap keeps
the sets and takes the new exercise's weights; the card shows "for Barbell Row" under the name, line 144; Workout
complete's swap row is "Dumbbell Row" / "for Barbell Row", line 1104; the foot labels at line 822).

**Step 1, red now:** `Tests/StoreTests/WorkoutChangeStoreTests.swift` (committed, does not compile yet). The API it asks for:
- `Training/WorkoutChange.swift`: `public struct WorkoutChange: Equatable, Sendable { exerciseID: Exercise.ID;
  replaces: Exercise.ID?; stored: Exercise? }` with `init(exerciseID:replaces:stored: = nil)`. `stored` is the
  exercise itself when Ben made it in New exercise (from the `exercise` table); nil for a built-in, which
  `LiveWorkout` finds in `[program] + Program.builtIn` (as `Progression` does with `programs`).
- `WorkoutRecord.changes: [WorkoutChange]` (init default `[]`), by `created_at` then id; read in
  `Store.workout(_:in:withWhatItHolds:)` (`Store+Workouts.swift` ~line 281) beside `order`.
- `Store+WorkoutChanges.swift`: `swap(_ planned:for:)`, `undoSwap(of:)`, `add(_:order:)` (order nil = none written;
  otherwise the same statements as `reorder`: pull `reorder`'s body into a `static func keepOrder(_:of:in:)` and call
  it from both). `swap`/`undoSwap` also `UPDATE workout_order SET slot_id = ? WHERE workout_id = ? AND slot_id = ?`.
  `StoreError.noWorkout` with no open workout. To decode a stored exercise, pull the row mapping out of
  `Store.exercises()` (`Store+Exercises.swift` lines 9-42) into a static helper and reuse it.
- `Migrations+WorkoutChange.swift` `workoutChangeV17`, registered as `"v17"` after v15 in `Migrations.swift` line 313
  (v16 is seg13e's; settle the name with the lead if v16 has merged first). Columns: id, workout_id REFERENCES workout,
  exercise_id, replaces NULL, created_at, updated_at; checks copied from `workoutOrderV15` (slot_id's check for both
  ids, `replaces <> exercise_id`); `UNIQUE (workout_id, exercise_id)` and `UNIQUE (workout_id, replaces)`. Also:
  `schema.sql`, a migration test in the `WorkoutOrderTableTests` shape, `"workout_change"` in `removeWorkouts`'
  list (`Store+Workouts.swift` line 223), `WorkoutStorage` gets the three writes. An exercise already in the workout
  (planned, swapped in or added) is refused: check in the write against the session's planned ids is not possible in
  Store, so the model refuses it (the picker leaves those out) and the unique index catches a second add.

**Step 2, `LiveWorkout`** (`Training/LiveWorkout.swift` init ~line 140): map each planned member through
`record.changes` (a swap replaces `planned.exercise`, keeps sets/amount/rpeCap/note, drops `percent`, so the weight is
from `last[newID]`; `kind` stays the slot's); append each added change as `.single(PlannedExercise(...))` built from
`last[id]` (`LastTime.sets.count`, reps of its first set) or 3 sets of `.reps` empty (needs a look at how an empty
reps target is drawn), BEFORE `WorkoutOrder.arranged`. Add `Entry.replaced: Exercise?` (the planned exercise it
stands for) and `Entry.isAdded: Bool` for the card line and Workout complete. `WorkoutSummary` and Session detail
follow, since both build a `LiveWorkout`.

**Step 3, model:** `LiveWorkoutModel` storage becomes `any WorkoutStorage & ExercisesStorage` (only
`ProgramsModel.swift` line 190 builds it; tests use the real store). `last`/`histories` become `var`, read again for
an id that comes in, and read for `record.changes` ids at open (line 87). The model is at its 250-line limit: put the
picker in `LiveWorkoutModel+Swap.swift`. The picker reuses `AllExercisesPage` / `ExerciseRow` / `sections(matching:)`
(`ScreenModels/Exercises/`); it needs `figures` from History, as `AllExercisesModel.read` builds them (line 99), so
either share that read or pass empty figures (NEEDS BEN if rows then lose "last day · best").

**Step 4, views and states:** foot Detail · Swap · Note (`ExerciseCardView.swift` ~line 150, Swap in the empty second
place; "Undo swap" when swapped); "for <planned>" line under the name; ••• › Add exercise (the menu that holds
Reorder); Reorder's swipe-to-bin for added rows; Workout complete's Added and Swapped sections
(`WorkoutComplete.swift`, `WorkoutCompleteView.swift`). Designed state: the demo's "every section" summary (line
1122) if `states.json` can reach it, else pictures by eye into `~/projects/apex/apex-ios/build/seg5w/`.

## Hand-off (seg5v, 2026-12-02 night): C steps 1-2 green, 3 written, 4 next

Branch `feat/ios-live-swap-add`, not pushed. Done: step 1 (`5fd8b83`: `workout_change` v17, `WorkoutChange`,
`Store+WorkoutChanges.swift` with `swap`, `undoSwap`, `addToWorkout` (renamed from `add`), `removeFromWorkout` for
Reorder's bin; `keepOrder` shared with `reorder`; `Store.addedExercises` shared with `exercises()`), step 2 (same
commit: `LiveWorkout+Changes.swift`, `PlannedExercise+Changes.swift`, `Entry.replaced`, `Entry.isAdded`; an added
exercise's rows come from its last time set by set). In flight (`2315d0f`, lint only, not compiled: the Mac was held):
step 3, `LiveWorkoutModel+Swap.swift` (`swapLabel`, `swapTapped`, `openAdd`, `pickRow`, `addPicked(next:)`,
`closePicker`), `ExercisePicker`, `AllExercisesModel.page` shared, `sections(…excluding:)`, History's read carries
changes, `LiveWorkoutModel+Reading.swift` (moved for the 250-line limit), tests `LiveWorkoutSwapTests`. Next: run
`make fast`, then step 4 (views).

## Hand-off (seg5v, 2026-12-02 23:45): C coded, pictures to re-record, not pushed

Steps 1-4 are built (`20d15f0f`, main merged `e61f1bbc`, AGENTS.md `84e1b63c`): `make fast` green, `make build` green,
lint clean. `make affected` (mac before the run: CPU 60% idle, load 3.70 · calm): 34 passed, 1 failed:
`LivePictureTests` states `live.exercises`, `live.rpe`, `live.prompt` differ because the open card's foot now
draws Swap in its middle place (the demo's Detail · Swap · Note). Next: shut down and boot this checkout's simulator
fresh, `make snapshots-record ONLY=ApexSnapshotTests/LivePictureTests`, `make retest`, `make compare` for the three
and open them; pictures for Ben into `~/projects/apex/apex-ios/build/seg5v/` (the foot, the picker, Workout
complete's Added and Swapped, by eye: no designed state reaches them); `make unused`; review; push; gate.
NEEDS BEN: the picker has no suggestions, reasons or filter; Swap only while nothing is logged; Reorder's bin is a
button (the demo swipes); Workout complete lists Added, Swapped, Skipped in that order; an added exercise with nothing
logged counts as skipped; Session detail's target for an added exercise reads its last time's reps ("3 × 0" when
never done).

### Hand-off (seg5v, 2026-12-03, ready to push)

Done: steps 1-4, the second agent's review fixed (a stood-in-for exercise refused by the store and left out of the picker; the bin and Swap hidden once a set is logged or running; Reorder's ✓ with the bin is one write; History searches what was swapped in and added; shared change reader), merged with main (v16 Edit exercise; ours stays v17). make fast, build, lint, unused, affected (35 passed) green. Next: push, PR, gate, merge, device.
Not done from the review: Workout complete, Session detail and the resume card build an added exercise's plan without last time (3 sets of reps), so they can differ from the live screen for a timed one.
