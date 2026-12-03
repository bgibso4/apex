# U3 · planned weights in the Weight setting's unit (units plan, follow-up 11)

## Where I am

- **Branch:** `feat/ios-units-planned`. Main is merged at 123c037c.
- **Done:**
  - Built.
  - The new state's mock and reference (0688da39). The kg compare opened: `build/compare/overview.progressionKilograms.png`.
  - The second agent's review, and its fixes.
- **The record run's stray:** it also rewrote `overview.accessories` with no sheet. The sheet did not present in time, and the retest drew it right. The committed reference was put back, and the lead was told.
- **Next:**
  1. `make fast`, lint, unused.
  2. Commit, then `make affected`.
  3. Merge main if it moved, push, open the PR, gate once, merge, `make device`.

## What changes

| Screen | Where (main, 6ef896bb) | In kg |
|---|---|---|
| Workout tab plan, Session preview (Calendar, Program preview, overview) | `ScreenModels/Session/SessionPlan.swift:87`, built at `Workout/WorkoutWeek.swift:43`, `Session/SessionPreview.swift:30` | "4 × 8 · 117.5 kg" |
| Progression tab | `ScreenModels/Program/ProgressionText.swift:43-45` (`span`), `:57-59` (`thisWeek`); `ProgramProgression.swift:47-48` | "5×5 · 117.5 kg → 3×2 · 155 kg" |
| Lift sheet | `ScreenModels/Program/LiftPlan.swift:65` (est. 1RM), `:86` | "from your est. 1RM 154 kg" |
| Block sheet | `BlockPlan.swift:58` | nothing: percentages only |
| Planned distance | `SessionPlan.swift:121` | nothing: meters stay meters (issue 262 3) |

`ProgressionText.pounds(_:)` is deleted. Its callers take `measures.weightWithUnit` of the rounded plan weight, and the est. 1RM takes `measures.wholeWeightWithUnit`, as everywhere else.

## The rounding (NEEDS BEN 1 of the units plan)

A plan's weight rounds in the shown unit: 5 lb, or 2.5 kg. Unrounded, 260 lb is 117.9 kg, a weight no one loads.

- **`Measures` (ScreenModels):** gains `pounds(ofWeight:)` and `weightValue(_:)`, copied word for word from `feat/ios-units-exercise` (c831aa84) so the merge with U1 (#278) is identical text. That includes `shown(_:)` becoming `weightValue(_:)` at its three callers. Only the weight hunks are copied: main's #271 has since dropped the distance functions' `periphery:ignore` lines, which c831aa84 still carries, so those stay as main has them (rev1's merge, not U3's).
- **`Measures.plannedWeight(percent:of:) -> Double`:** the pounds of the rounded weight. It works through `weightValue` of the unrounded weight, rounds to the unit's step with `PlannedWeight`'s half-up rule, and comes back through `pounds(ofWeight:)`. 117.5 kg is 259.04 lb. In pounds the result is exactly today's `PlannedWeight.pounds`, so no picture in lb changes.
- **The steps:** stay in `PlannedWeight` (Training). `pounds(percent:of:)` keeps its 5 lb arithmetic exactly as it was, with its one-division guard on an exact half. `kilograms(_:)` rounds to 2.5 kg, a half going up. The half-up rule is written twice, so that nothing in pounds can move (stated debt, from the review).
- **Mac tests:**
  - `PlannedWeightTests` keeps its pound cases and gains the 2.5 kg one.
  - New `Measures` tests: 70% of 371.4 lb in kg reads 117.5 kg; a half step rounds up in kg; lb equals `PlannedWeight.pounds` for the existing table.

## Reading the setting

Each model reads it where it already reads the est. 1RMs, through `UnitsStorage.readMeasures`. A failed read gives the standard units, logged, as the Accessories sheet has done since #273. It is never `.failed`, and a Mac test covers it. No model takes the units through `AppModel.swift`.

| Model | Today | Gains |
|---|---|---|
| `WorkoutModel` | `programs.estimatedMaxes()` | `Measures` beside the maxes, passed to `WorkoutWeek` and `SessionPlan` |
| `CalendarModel` | `storage.readEstimatedMaxes` | `& UnitsStorage` on its storage, passed to `SessionPreview` |
| `ProgramContentModel` (overview, preview, Lift sheet) | `storage.readEstimatedMaxes` | `& UnitsStorage`; `ProgramProgression`, `LiftPlan` and `SessionPreview` take `measures` |

The app's storage (`AppStorage`) already includes `UnitsStorage`. Test fakes that do not get `units()` from `FailingStorage` or `StoredUnits`.

## Pictures

- Existing `workout.today`, `session.preview`, `overview.progression`, `overview.lift` and `preview.*` stay byte for byte in lb. A changed one is a bug.
- New: `overview.progressionKilograms`, its mock the lb demo page (the units plan's NEEDS BEN 5). The words are checked by a Mac test.
- References are recorded on a shut-down simulator (`make snapshots-record`); only the new one should be written.

## Journey

None, or the shortest step one: a planned weight is words, proven by the Mac tests and the new picture. If a journey already reads a planned weight, it reads lb and is unchanged.

## Not in U3, for the lead

- **The live workout's filled-in weight** (`Training/LiveWorkout.swift:331`) also uses `PlannedWeight.pounds`. Once U3 is in, a kg user sees "117.5 kg" planned and a set filled with 117.9 kg.
  - That file is the live workout's (U2, rev1; seg5v is in it now).
  - Once `Measures.plannedWeight` exists, the fix is to pass the plan's pounds into `LiveWorkout`. It goes in U2 or a follow-up, not here.
- **Calendar's `swipeFromADate` trim** (journey-times audit): not in U3, which touches no Calendar journey.

## NEEDS BEN

The units plan's 1 (2.5 kg), with nothing new. Picked as the plainest:
- The Lift sheet's est. 1RM reads in whole kg ("154 kg"), as issue 262 2.
- Kg's half step rounds up, as lb's does.

## Hand-off

- **The review** (second agent, code only) found nothing serious. Fixed:
  - kg tests for a session's preview from Weeks, with a run and without;
  - exact strings in the Calendar and overview kg tests;
  - a test that a failed units read leaves Progression in lb;
  - `span` no longer defaults its `measures`;
  - one argument per line in three wrapped calls;
  - a comment;
  - this file.
- **Kept, as stated debt:**
  - The live workout's fill (`LiveWorkout.swift:331`) is U2's, and already passed to rev1.
  - `PlannedWeight`'s half-up rule is written twice, so pounds cannot move.
  - The value types' inits default `measures` to `.standard`, for the lb tests. Every production caller passes it.

- Plan written and committed; nothing built. Waiting for the lead's go.
- 11:00: main merged (#287, U2). One conflict in `Measures.swift`: U2's and U3's additions sat side by side, and the copied hunks merged clean. Build, `make fast` and `make affected` are green (43 passed, 287.8 s; mac before the run: CPU 78% idle, load 6.47 · calm). Next: push, PR, gate once. A gate failing only on the live-workout kill journey's time goes to the lead (perf1).
