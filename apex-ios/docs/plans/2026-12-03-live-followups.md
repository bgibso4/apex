# Live follow-ups: an added exercise's plan everywhere, and the keyboard rule

## Where I am (parked 2026-12-03 for a Mac restart, seg5v)

- PR 1 (#276, the added-exercise plan, v20): MERGED (e555eb0). Device: installed; launch refused (phone locked).
- PR 2 (the keyboard rule): branch `fix/ios-keyboard-rule`, head e7837d9, local, NOT pushed, no PR yet.
  - Done and verified (a0ea355): KeyboardBar, KeyboardClearance, short sheets that scroll, SheetFrame in a
    NavigationStack with no bar (SwiftUI shows the keyboard's bar only inside one), the sheet's ✓ named `sheet.done`
    (two journeys' lookups changed, no steps added), token `keyboard-clear`. Simulator pictures in
    `apex-ios/build/seg5v/keyboard/` and `keyboard-sheets.png`: the bar in every sheet, fields clear. Eight sheet
    pictures re-recorded (sub-pixel text edges): exercise.edit, exercise.setMax, live.setEditor, live.timeEditor,
    live.skip, overview.block, overview.schedule, preview.block. make fast, unused, retest green at a0ea355.
  - e7837d9 (second agent's review taken, NOT yet built for iOS): one `keyboardForm` modifier, height rounded up,
    `SetField.name` tested. Mac tests green.
- **Next step:** `make build`; `make affected` (the rounding may move sheet pictures again: if so, check and re-record
  with the simulator shut down); `make unused`; merge origin/main; push; open PR 2 (NEEDS BEN: the field's name
  in the bar is drawn by iOS as a glass pill; Add link not rebuilt to the mock, with the demo's picture beside the
  app's); `make gate`; merge; device.
- Review points not taken in PR 2: a journey assertion for the bar (my simulator pictures show it); PushedPage
  snapping back (pictures show Edit session's Next ×6 kept clear on an untouched page).


Worker seg5v, 2026-12-03. Branch `fix/ios-live-followups` from origin/main (a8aa3c2). PLAN ONLY until the lead says go.
Paths are under `apex-ios/Packages/ApexKit/Sources/` unless they say otherwise.

## 1. An added exercise is planned the same everywhere

### Cause

An added exercise's plan (how many sets, of which kind) is worked out each time a `LiveWorkout` is built, from last time:
`Training/PlannedExercise+Changes.swift:16-27` (`added(_:last:)`: last time's set count and its first set's kind, or 3
sets of reps when `last` is nil), called from `Training/LiveWorkout+Changes.swift:32` with `last[exercise.id]`.
Only the live screen passes `last` (`ScreenModels/Workout/Live/LiveWorkoutModel.swift:102` and `+Reading.swift:14`).
The other three builders pass none, so they plan 3 sets of reps:

- `Training/WorkoutSummary.swift:60`: Workout complete and History (`setsPlanned`, Added's sets, the rows' kind).
- `ScreenModels/Session/Detail/SessionDetailPage.swift:64`: Session detail (the card's target, "3 × 0"; its edit form).
- `ScreenModels/Home/ResumeCard.swift:29`: Home's resume card ("Exercise 3 of 7", the segments' done-ness).

Example: last time Copenhagen Plank was 4 sets of 30 s. Live shows 0/4 timed sets; after logging all 4, Home's card and
Workout complete count 3 planned reps sets, so Workout complete says 4 of 3 logged (`setsLogged` > `setsPlanned`) and
the resume card and Session detail treat the sets as reps.

Passing `last` everywhere is not enough. "Last time" is when the workout ran. Opened later, from History, lastTimes()
would read this workout or a later one, and a deleted earlier session would change an old workout's plan.

### Fix (recommended): keep the plan with the change, when it is made

What Add planned is a fact of that workout, like the order. So it is stored, not worked out again:

- Migration **v20** (the lead's number: the Run tab holds v19; merge main before the gate so v19 is under it): `ALTER TABLE workout_change ADD COLUMN
  planned_sets INTEGER` and `planned_kind TEXT`, with CHECKs: NULL for a swap (`replaces IS NOT NULL`); for an add,
  `planned_sets` 1 or more (built: no upper cap, as no other set count has one) and `planned_kind` IN ('reps', 'seconds', 'meters'). Rows from before v19 stay NULL, and
  `LiveWorkout` falls back to today's `added(_:last:)` for them. `schema.sql`, `MigrationTests`, data.md.
- `Training/WorkoutChange.swift`: `planned: Plan?` (`sets: Int`, `kind: SetWork.Kind`, or the `Amount` with 0).
- `WorkoutStorage.addToWorkout(_:order:)` becomes `addToWorkout(_:planned:order:)`. `LiveWorkoutModel+Swap.addPicked`
  works the plan out with `PlannedExercise.added(exercise, last: last[id])`, which it already has, and writes it.
- `LiveWorkout+Changes.swift:32` uses `change.planned` when it is there. `last` then gives only the numbers to fill
  in, which only the live screen shows. The three other builders need nothing new.

Other ways, rejected:

- A query of last time *before* this workout's start, in each of the three readers: more reads, and the plan still moves
  if an earlier session is deleted.
- Planning from what was logged: wrong for a workout stopped halfway (2 of 4 would read 2 of 2).

### Failing Mac test first (`Tests/TrainingTests/LiveWorkoutChangeTests.swift`)

`anAddedExerciseIsPlannedTheSameWithOrWithoutLastTime`: a finished record that adds a timed exercise (a new `Exercise`
in the test's program, as `sled` is), its change carrying `planned: (4, seconds)`, with all 4 sets logged in seconds.

- Expect `LiveWorkout(..., last: [:])` to have 4 rows of kind seconds, all logged.
- Expect `WorkoutSummary(...)?.setsPlanned == setsLogged == 4`.

It fails today: `WorkoutChange` has no plan yet, so first it does not compile (the red step), then 3 rows of reps.
Store test in `WorkoutChangeStoreTests`: the plan is written with the add, read back, and NULL for a swap. The CHECKs
go in `WorkoutChangeTableTests`. Model test in `LiveWorkoutSwapTests`: Add with a last time of 4 timed sets writes
`(4, seconds)`, and `ResumeCard` then counts the exercise done only after 4 sets.

## 2. The keyboard rule

The rule (design/export/APEX README.md, Forms and editing › Keyboard):
- **(a) Keyboard bar:** the bar above the keys (previous, next, field name, Done) is the standard SwiftUI keyboard toolbar.
- **(b) Scrolling:** with a keyboard up, a sheet's scrolling area ends at the top of that bar, and anything below can be scrolled into view.
- **(c) 24 pt clear:** the tapped field sits at least 24 pt above the bar.
- **(d) Nothing hidden:** nothing stays under the keyboard.

What the code shows (read, not run):
- **Large sheet:** `SheetFrame` (Screens/DesignSystem/SheetFrame.swift:56-59) wraps a `.large` sheet's content in a
  `ScrollView`. SwiftUI's keyboard safe area makes that scroll area end at the keyboard, which meets (b).
- **Content sheet:** a `.content` sheet is NOT scrollable. It is fixed to its measured height (`fixedSize`, `.height`
  detent), so anything the keyboard covers cannot be reached.
- **Scrolling to the field:** no screen moves the focused field itself. The system scrolls a focused field just into
  view, which leaves about 0 pt, not 24 pt, so (c) is likely missed wherever the field would be covered.
- **Bar:** only Edit session has the bar (a).

| Where | Field | (a) bar | (b)/(d) | (c) 24 pt | Fix |
|---|---|---|---|---|---|
| Live Note sheet (`Workout/Live/NoteSheetView.swift`) | multi-line text, focused on open | none | `.content` sheet: no scroll. The sheet rides the keyboard only if the system lifts a `.height` detent (to check) | field above the chips (~86 pt under it), so met if the sheet rides | the bar: Done only (one field) |
| Set editor, 123 (`Workout/Live/SetEditorSheet.swift:110-135`) | weight (decimal pad), reps/seconds (number pad) | none: no prev/next between the two fields, and the number pad has no return key, so the keyboard can't be put away | `.content`; the scope and mode strip sits under the fields: it must stay above the keys | strip under the field (~stripGap + 44), met if the sheet rides | the bar: previous, next, Done |
| New exercise (`Exercises/NewExerciseSheet.swift`, `ExerciseFormFields.swift`) | name (focused on open), note | none | `.large`, scrolls: met | Note is last: likely under 24 pt | the bar; the shared 24 pt scroll (below) |
| Edit exercise (`Exercise/EditExerciseSheet.swift:12-15`) | name, note | none | **likely MISS**: `.content` and as tall as the whole form, so with Note focused the lower form, Note included, can't be scrolled into view if the sheet is taller than the space above the keys | miss | SheetFrame: a `.content` sheet scrolls when its content is taller than its room (below); the bar |
| Add link (`Exercise/ResourcesCard.swift:128-150`) | link (URL pad), then Title | none | the field opens in place on Exercise detail's scroll, not in a short sheet as the README has it; the page scrolls: (b) met | system scroll: ~0 pt | the bar; the 24 pt scroll. **Also against the README:** it opens on the keyboard (`.onAppear { typing = true }`), where the README says "opens without the keyboard"; and it is not a sheet. Follow the mock: list as followed, fix in the same PR or file it |
| Edit session (`Session/Detail/SessionEditForm.swift:73-82`, in `PushedPage`) | note, each card's RPE, sets, notes | **met**: ↑ ↓ Done (no field name) | pushed page scrolls: met | ↑/↓ moves focus and the system scrolls it just into view: ~0 pt | the 24 pt scroll; the field's name in the bar if the mock shows it (check) |
| Swap / Add picker search (`Workout/Live/ExercisePickerView.swift:21-23`) | search | none (Search key) | `.large`, scrolls; the pinned Do it next / Add to end sit on the safe area, so they ride above the keys: met | search is the first row, at the top: met | the bar only if the rule means every field (question below) |
| All exercises / History search (`HistorySearchField`, list screens) | search | none | the list scrolls: met | top of the list: met | as above |

Not built, so not listed: Set est. 1RM (decimal pad, short sheet) and Log a run. They get the same treatment when built.

### Shared fixes (one PR, DesignSystem only, so every sheet follows)

1. **`KeyboardBar`**, a view modifier in Screens/DesignSystem: `ToolbarItemGroup(placement: .keyboard)` with previous,
   next, the field's name and Done, driven by an ordered list of `FocusState` keys. `SessionEditForm` already has one;
   move it into the modifier and use it from Note, the set editor, both exercise forms and Add link.
2. **`SheetFrame` `.content` sheets that scroll**: wrap `padded` in a `ScrollView` with `.scrollBounceBehavior(.basedOnSize)`
   in both heights, keeping the measured height as the detent. With the keyboard up, the scroll area then ends at the
   bar, and a tall Edit exercise can be scrolled.
3. **24 pt clear**: a `ScrollViewReader`-based modifier: when a field gains focus (and after the keyboard frame
   changes), scroll so the field's bottom sits 24 pt above the bar. `Tokens.Spacing.keyboardClear = 24`, a new token
   the README states. One modifier for SheetFrame and PushedPage, not one per screen.

### To check on the simulator (only running can tell)

- Does a `.height` detent sheet (Note, set editor, Edit exercise) ride above the keyboard, or does the keyboard cover
  its bottom? This decides whether fix 2 is needed for the short sheets or only for Edit exercise.
- The exact gap the system leaves above the bar when it scrolls a focused field into view (Edit session, Add link, New
  exercise's Note), measured from a screenshot: is it 24 pt or more anywhere?
- Edit exercise with the Note focused on the iPhone 17: is the Note under the keyboard?
- The set editor's 123 mode: is the This set / Remaining sets strip above the number pad?
- The picker with the keyboard up and a row picked: Do it next / Add to end sit above the keys and the list ends above them.
- A ToolbarItemGroup(.keyboard) inside a sheet presented from a sheet-less screen shows (SwiftUI has dropped keyboard
  toolbars in sheets before).

### Questions (to the lead; defaults in brackets)

- Does the bar go on search fields too? [no: the Search key is their Done; the bar is for forms]
- Add link opening on the keyboard and drawn in place, where the README has a short sheet that opens without it: rebuild
  it to the mock now, or file it? [file it; this plan fixes only the keyboard]

## Lead's decisions (2026-12-03)

- Plan approved. Migration v20.
- No keyboard bar on search fields.
- Add link is not rebuilt to the mock here: NEEDS BEN in PR 2, with the demo's picture beside the app's.
- Two PRs: PR 1 the gap (with its red test first); PR 2 the three shared DesignSystem pieces, then each sheet, saying
  which pictures move.
- HOLD until the lead says go (CI takes one PR at a time).

## Review of PR 1 (second agent), taken

- A failed read of last time no longer adds the exercise (its plan would be kept for good): fixed, tested.
- The fallback for an add with no plan kept is tested.
- Not taken: holding `SetWork.Amount` in the plan instead of `PlanKind`: an amount has five cases and the columns
  hold three, so the plan's own kind keeps the other two out. No upper cap on `planned_sets` (above).

## Hand-off

- 2026-12-03, seg5v: plan written, nothing built. Approved; held. On go: PR 1 (section 1, v20, red test first), then
  PR 2 (section 2: three shared pieces, then each sheet; name the pictures that move).
- 2026-12-03 04:58, seg5v: PR 1 built (58a5835 + review fixes), Mac tests green; next push, PR, gate, then PR 2.
