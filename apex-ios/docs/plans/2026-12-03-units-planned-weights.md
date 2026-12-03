# U3 · planned weights in the Weight setting's unit (units plan, follow-up 11)

## Where I am

- **Branch:** `feat/ios-units-planned`, with main merged at 123c037c (#267). Building since the lead's go after the restart.
- **Written:**
  - **Rounding:** `Measures`' weight hunks from c831aa84, `Measures.plannedWeight`, `PlannedWeight.kilograms`, and `UnitsStorage.readMeasures`.
  - **Wiring:** SessionPlan, SessionPreview, WorkoutWeek, ProgressionText, ProgramProgression and LiftPlan take `measures`. WorkoutModel, CalendarModel and ProgramContentModel read it. `readUnits` is gone, read with the maxes instead.
  - **The picture's state:** `overview.progressionKilograms`.
  - **Mac tests**, and the docs: programs.md, workout-tab.md, calendar.md.
- **Held by the lead** (09:10, an urgent phone fix has the build slot): committed locally, not pushed. `make fast` passes everything except `everyDesignedStateHasAReferenceImage`, which waits for the new state's mock and reference.
- **Next, on go:**
  1. `make lint` and `make build`.
  2. `make mocks STATE=overview.progressionKilograms`.
  3. Shut the simulator down, `make snapshots-record`, then `retest` and `compare`.
  4. `make affected`, review, merge main, push, PR, gate.
- **Stated debt:** the five value types' inits take `measures` with a `.standard` default, so the many lb test constructions stay as they are. Every production caller passes it, and each is tested in kg.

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
- **The steps:** stay in `PlannedWeight` (Training), next to today's 5 lb, as `step(for: WeightUnit)`: 5 lb, 2.5 kg. The half-up rounding becomes one function there that both use.
- **Mac tests:**
  - `PlannedWeightTests` unchanged.
  - New `Measures` tests: 70% of 371.4 lb in kg reads 117.5 kg; a half step rounds up in kg; lb equals `PlannedWeight.pounds` for the existing table.

## Reading the setting

Each model reads it where it already reads the est. 1RMs, once per read and again on the storage bell, as Session detail does. A failed read is the screen's `.failed`. No model takes the units through `AppModel.swift`.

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

- Plan written and committed; nothing built. Waiting for the lead's go.
