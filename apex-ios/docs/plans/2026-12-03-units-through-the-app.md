# Units through the app (follow-up 11 of the 2026-12-02 export)

**Where this stands (rev1, 2026-12-03):** U1 (#278), U2 (#287), U3 (docs1, #293), U4 (#295), U5a (#301, the
planned-weight fill) and U5b (#309, the kilograms columns) merged; U5c is on `feat/ios-units-sweep`. U5 is three PRs (agreed with the lead): U5a; U5b, the kilograms columns (`v22`; main's `v21` is #312's setting table), the set
editor and Edit session's field; U5c, the Set est. 1RM sheet (its `estimated_max.kilograms` is in `v22` already), the
progression step (NEEDS BEN 3), the source-scanning Mac test and the last sweep, with the AGENTS.md clause dropped.
seg13e's Edit sets also adds a migration: whichever merges second takes the next number (a one-line change). Sources: `docs/decisions/2026-12-02-design-export/changes.md`
(follow-ups 7 and 11, the README's **Units** rule), issue 262 (the defaults taken), PR 260 (the foundation: `Measures`,
`Units`, `UnitsStorage`), PR 268 (Settings). File:line is `main` at f2e7ae34, paths under `Packages/ApexKit/Sources/`
unless they start with `apex-ios/`.

## The rule and what is already done

README "Units": "Every number that carries a unit goes through them; no screen hard-codes a unit. Mocks and demos use lb
and mi." AGENTS.md's hard rule says the same and names this follow-up.

Already through `Measures` and the setting: Session detail's read page (`SessionDetailModel.swift:72`, picture
`session.readKilograms`), Settings itself. On `feat/ios-accessories-sheet` (#273, not merged): the Accessories sheet.
Everything else ends at `Measures.standard` (pounds) or writes "lb" itself.

## Two facts that shape the whole plan

1. **In pounds, no picture changes.** `Measures.standard` is lb and mi, and every helper below already prints what
   `Measures` prints in pounds (`ExerciseCard.pounds` is `Measures.standard.weight`). So each PR's existing references
   stay byte for byte, and the PR proves kilograms with one new designed state per screen group (as `session.readKilograms`
   did): `make snapshots-record` writes only the new reference. A changed existing reference is a bug in that PR.
2. **Each model reads the setting the way Session detail does**: `Measures(try storage.units())` at read time, from the
   storage the model already holds (`AppStorage` includes `UnitsStorage`), re-read when the storage bell rings
   (`storageChanged()` → stale → read again on appear). A failed read of the setting is the screen's `.failed`, as for
   Session detail. No model takes the units through `AppModel.swift` (the Run tab changes that file).

## Every place, by screen (D display, I input)

### The shared helpers (each removed in the last PR that uses it)

| Helper | file:line | Today | Becomes |
|---|---|---|---|
| `ExerciseCard.pounds(_:)` | `ScreenModels/Workout/Live/ExerciseCard.swift:136-138` | `Measures.standard.weight` | callers pass their `measures`; deleted in U5 |
| `PersonalRecord.gainText` | `ScreenModels/PersonalRecord+Value.swift:26` | `Measures.standard.gain` | takes `measures`; U1 |
| `LiftTile.whole(_:)` | `ScreenModels/Progress/LiftTile.swift:42` | `Int(pounds.rounded())` | `Measures.wholeWeight` (new, the number of `wholeWeightWithUnit`); U1 |
| `TrendSeries.pounds(_:)` | `ScreenModels/Charts/TrendSeries+Pick.swift:92` | whole pounds | `measures`; U1 |
| `ProgressionText.pounds(_:)` | `ScreenModels/Program/ProgressionText.swift:37` | `"\(value) lb"` | `measures.weightWithUnit` of the rounded plan weight; U3 |

### U1 · Exercise detail, All exercises, Progress

| Screen | file:line | Quantity | kg reads |
|---|---|---|---|
| Progress · lift tiles | `ScreenModels/Progress/LiftTile.swift:33,42`; `Screens/Progress/LiftTileView.swift:43` `Text("lb")` | est. 1RM | "143" + "kg" (whole kg, issue 262 2) |
| Progress · Recent PRs | `ScreenModels/Progress/RecentRecord.swift:30-31` `value(in: .standard)` | est. 1RM, weight | "143 kg", "72.5 kg" |
| Exercise detail · est. 1RM card | `ScreenModels/Exercise/ExerciseDetailPage.swift:81,84,93`; `Screens/Exercise/GraphReadout.swift:49` `Text("lb")` | est. 1RM | "Now 145", "Best 143 · Nov 8", unit "kg" |
| Exercise detail · graph readout | `ScreenModels/Charts/TrendSeries+Pick.swift:70,72,78,80,85,87` | est. 1RM | "From 138 → 145" |
| Exercise detail · chart axis | `Screens/Charts/TrendChart.swift:70`; scale steps `ScreenModels/Charts/TrendSeries.swift:57-59,124-129` (pounds) | axis | labels in kg; the steps chosen on kg values (see NEEDS BEN 4) |
| Exercise detail · top set | `ScreenModels/Exercise/ExerciseSession.swift:56` | weight | "Top set 152 × 3" |
| Exercise detail · Weight card (accessory) | `ScreenModels/Charts/WeightSeries.swift:189,209,246`, grid 232-240 | weight, change | "61.2", "+1.1 kg" |
| Sessions list and page | `ScreenModels/Exercise/ExerciseSession.swift:71-72,102` | weight, est. 1RM | "4 × 8 · 122.5 kg", "143" |
| Rep records card and page | `ScreenModels/Exercise/RepRecords.swift:25,27`; `Screens/Exercise/RepRecordRow.swift:25` `Text(" lb")`; `Screens/Exercise/RepRecordsScreen.swift:89` `Text("lb")` | weight, gain | "122.5 kg", "+9.1" |
| All exercises, Archived, Swap/Add picker | `ScreenModels/Exercises/ExerciseFigures.swift:35` (unit "lb") | best weight | "122.5" "kg" |
| | `ExerciseFigures.swift:41` ("m") | best distance | unchanged: meters stay meters (issue 262 3) |

Pictures: existing `progress.*`, `exercise.main`, `exercise.accessory`, `exercises.*` unchanged in lb. New states:
`exercise.kilograms` (est. 1RM card, axis, rep records, sessions), `progress.kilograms`. Not in U1: the Set est. 1RM sheet
(U5; #267 changes `SetMaxSheet.swift`).

### U2 · the live workout, Workout complete, the lock screen

| Screen | file:line | Quantity | kg reads |
|---|---|---|---|
| Live cards · Last line | `ScreenModels/Workout/Live/ExerciseCard.swift:130` `"… lb × …"` | weight | "Last 72.6 kg × 8" |
| Live cards · set rows, heading | `ExerciseCard.swift:171` ("Lb"), `:183` | weight | heading "Kg" (`measures.weightHeading`), "72.6" |
| Live cards · meters | `ExerciseCard.swift:144,176,182` | distance | unchanged (meters stay) |
| Progression prompt | `ScreenModels/Workout/Live/ProgressionLine.swift:16,24` | weight offered | "Go to 77.1 kg?" (NEEDS BEN 1: rounding of an offer) |
| Set editor · captions and wheel labels | `Screens/Workout/Live/SetEditorSheet.swift:63` ("lb"), `:65`; `ScreenModels/Workout/Live/SetEditor.swift:119` ("meters") | weight shown | "kg"; the wheel itself is U5 |
| Workout complete | `ScreenModels/Workout/Complete/WorkoutComplete.swift:56-57,63`, caller `LiveWorkoutModel.swift:325` passes nothing | PR value, gain | "143 kg", "+2" |
| Lock screen, Dynamic Island, rest-over notice | `ScreenModels/Workout/Presence/WorkoutGlance.swift:94-95` ("lb"), `:108` ("m"); `RestOverNotice.swift:16` | weight | "111 kg × 8", big "111" |
| Lock-screen fixture | `TestSupport/SampleGlance.swift:38-39` ("245 lb × 8") | fixture | unchanged; add a kg glance only if the card's picture is wanted in kg (not planned) |

`LiveWorkoutModel` reads the units once when the workout opens and on the bell (a change in Settings mid-workout shows
on the next appear). The Live Activity gets the words already in the shown unit (`WorkoutGlance` builds them), so the
widget extension (`apex-ios/Widgets/ApexWidgets.swift`, no literals) does not change.

Pictures: `live.*` unchanged in lb. New: `live.kilograms` (cards, Last line, prompt) and `live.completeKilograms`.
`live.rpe` is issue 256's picture: U2 does not touch its card's layout, and its gate rule (issue 256) applies.

### U3 · planned weights: Workout tab, Session preview, Progression, Lift sheet

| Screen | file:line | Quantity | kg reads |
|---|---|---|---|
| Workout tab plan, Session preview | `ScreenModels/Session/SessionPlan.swift:87` (`ProgressionText.pounds(PlannedWeight.pounds(...))`), built at `Workout/WorkoutWeek.swift:43`, `Session/SessionPreview.swift:30` | planned weight | "4 × 8 · 117.5 kg" |
| | `SessionPlan.swift:121` (" m") | planned distance | unchanged |
| Progression tab (overview, preview) | `ScreenModels/Program/ProgressionText.swift:43` (unit " lb" in `span`), `:59` (`thisWeek`); called at `ProgramProgression.swift:47-48` | planned weight | "5×5 · 117.5 kg → 3×2 · 155 kg" |
| Lift sheet | `ScreenModels/Program/LiftPlan.swift:65` ("from your est. 1RM …"), `:86` | est. 1RM, planned weight | "from your est. 1RM 154 kg" |
| Block sheet | `ScreenModels/Program/BlockPlan.swift:58` | percentages only | nothing to do |

The rounding is the work here: `Training/PlannedWeight.swift:6,10-13` rounds a plan's weight to 5 lb and returns pounds.
Shown in kg as-is, 260 lb is "117.9 kg", a weight no one loads. Default (NEEDS BEN 1): `PlannedWeight` rounds in the
shown unit, 5 lb or 2.5 kg, and returns pounds of that rounded weight (117.5 kg = 259.04 lb), so every reader keeps
pounds. One function, Mac-tested in both units.

Pictures: `workout.today`, `session.preview`, `overview.progression`, `overview.lift`, `preview.*` unchanged in lb.
New: `overview.progressionKilograms`. U3 goes after #273 (it changes `ProgramContentModel.swift`, which builds the Lift
sheet).

### U4 · Program summary

| Place | file:line | Quantity | kg reads |
|---|---|---|---|
| Main lifts | `ScreenModels/Summary/ProgramSummary.swift:87-88` ("+"/"−" change), `:91` ("245 → 295") | weight, change | "111 → 134", "+22.5" |
| Est. 1RM records | `ScreenModels/Summary/RunRecords.swift:72-74` (`rise`, whole pounds), `:73` (" lb") | est. 1RM, change | "152 kg", "+9" (`wholeGain`, already "+<1" safe) |
| Rep records | `RunRecords.swift:91` | weight | "122.5" |

Pictures: `summary.*` unchanged in lb; new `summary.kilograms`. **U4 waits for perf1's Program review PR 1**: it changes
`ProgramSummary.swift` and `LiftChange` (adds `amount`), and its "Stronger" frame writes "275 → 335" with " lb" from
those numbers. Ask perf1 to build the review's weights through `Measures` from the start (its own frames are then done),
and U4 converts the summary on top of perf1's merge.

### U5 · inputs (what is typed in kg, and how it is stored)

| Input | file:line | Today | In kg |
|---|---|---|---|
| Live set editor · weight wheel | `ScreenModels/Workout/Live/SetEditor.swift:65-67,129-133` (step 2.5, up to 1000); `Screens/Workout/Live/SetEditorSheet.swift:61-66` | lb | step 1.25 kg (NEEDS BEN 2), up to 450 |
| Live set editor · typed weight | `SetEditor.swift:191-194` (`Double(text)`, under 10,000), `:210` pre-fill; `SetEditorSheet.swift:120-122` caption | lb | typed kg, pre-filled in kg |
| Edit session · load field | `ScreenModels/Session/Detail/SetField.swift:13,24-28`; `SessionDetailPage.swift:70` (`.standard`, so "lb"); `Screens/Session/Detail/SessionEditField.swift:41-47` | lb | kg, from the page's `measures` (today's `.standard` goes) |
| Set est. 1RM sheet | `ScreenModels/Exercise/SetMaxModel.swift:22,24,28-31`; `ExerciseDetailModel+SetMax.swift:20`; `Screens/Exercise/SetMaxSheet.swift:43-51` (`Text("lb")`) | lb | kg, "From your sets it's 143 kg." |
| Progression step | `ScreenModels/Exercises/ExerciseDraft.swift:14-15,26,36` ("2.5 lb", "5 lb", "10 lb"); `Screens/Exercises/ExerciseFormFields.swift:46` | 2.5 / 5 / 10 lb, `CHECK IN (2.5, 5, 10, 15)` | NEEDS BEN 3 |
| Meters (set editor, Edit session) | `SetEditor.swift:144-148,182-188,201-203`; `SetField.swift:16,31` | m | unchanged |

**What is stored when a weight is typed in kg.** Issue 262, 4 is open; its recommendation is "store what was typed
with its unit". Default taken here, so readers keep working in pounds: `workout_set.pounds` stays the one number every
reader uses (converted, `kg × 2.20462262`), and a new nullable `workout_set.kilograms REAL` holds the number as typed
when it was typed in kg. Shown in kg, a set reads `kilograms` when present, so a typed 100 kg reads back "100", never
"99.9". The same for `estimated_max` (a new `kilograms` column). Typed in lb, nothing new is stored. One migration
(`Store/Migrations+Kilograms.swift`), registered in `Store/Migrations.swift`, its test, and `SetValues` gains
`kilograms: Double?`. The store's rules: `docs/areas/data.md`.

Wheel offsets and steps in kg: the wheel's values are kg values (0, 1.25, 2.5, …), converted on write.

U5 goes last: after #271 (its migration registers in `Store/Migrations.swift`, and the Run tab changes that file and
`Training/AppStorage.swift`) and after #267 (`SetMaxSheet.swift`). Pictures: `live.setEditor`, `session.edit`,
`exercise.setMax`, `exercise.edit` unchanged in lb; new `live.setEditorKilograms`, `session.editKilograms`.
`ExerciseCard.pounds` is deleted here (its last callers).

### Not in this plan

- **Distance and pace:** no built screen shows a run's distance or a pace; the Run tab (#271, design1) shows them through
  `Measures` itself. Carry and sled meters stay meters (issue 262 3). `Measures`' distance and pace functions are
  design1's: no units PR edits them while #271 is open.
- Home, Calendar, History: no weights (`WorkoutSummary+Lines.swift`, `EveningCard.swift:30`, `CalendarDayCard.swift:40`,
  `HistoryRow.swift:27-28` show counts only).
- Lab (`Screens/Lab/HapticsExhibit.swift:21`, `LabSetRows.swift:18-20`, `ChartsExhibit.swift:44`): Debug only, sample
  text; left in lb.
- " m" in `SummaryStat.swift:25` and `SessionDraft.swift:76` is minutes.

## The pull requests, and what they must not collide with

| PR | Screens | Waits for | Shares files with |
|---|---|---|---|
| U1 | Exercise detail, All exercises, Progress | nothing | #267 only in `DesignedState.swift` (a case each: a trivial merge) |
| U2 | live workout, Workout complete, lock screen | nothing | none open |
| U3 | Workout tab plan, Session preview, Progression, Lift sheet; `PlannedWeight` | #273 | none once #273 is in |
| U4 | Program summary | perf1's review PR 1 | perf1 (`ProgramSummary.swift`, `LiftChange`) |
| U5 | every input, the kilograms columns | #271, #267, U1 and U2 (their screens) | #271 (`Migrations.swift`, `AppStorage.swift`) |

U1 and U2 can run in parallel (no file in common). None touches the Settings screen's files (`ScreenModels/Settings/`,
`Screens/Settings/`, `docs/areas/settings.md`), `AppModel.swift`, `RootScreen.swift`, `ChartTile.swift` or `Measures`'
distance section. Each PR updates its area file (`exercise-detail.md`, `progress.md`, `all-exercises.md`,
`workout-tab.md`, `programs.md`, `program-summary.md`, `session-detail.md`, `data.md`) and, in U5, drops the AGENTS.md
hard rule's last clause ("the screens built before it still do until follow-up 7 …"), which is core text: one sentence,
in place.

Each PR: Mac tests for every converted line in both units (`Measures` given, as `AccessoriesPlanTests` does), the
model's failing-read test still giving `.failed`, its kilograms state in `design/states.json` on the lb demo page (as
`session.readKilograms`: the mock shows the layout, the picture the kg words), `make compare` opened, `make gate`.

## NEEDS BEN (defaults taken)

1. **A planned or offered weight in kg rounds to 2.5 kg** (5 lb in pounds), so the plan and the prompt name a weight a
   bar can hold. The plan's pounds are the rounded kg's.
2. **The set editor's kg wheel steps 1.25 kg** (the half of 2.5 kg, as 2.5 lb is half of 5 lb).
3. **Progression step in kg:** the segment reads "1.25 kg / 2.5 kg / 5 kg" and stores 2.5 / 5 / 10 lb (the nearest),
   keeping the column's check. Alternative: store the step in its unit (a migration of the `CHECK`).
4. **A chart's axis in kg** picks its steps on kg values (the same list, 5…200), so its lines fall on round kilograms.
5. **A kilograms state's mock is the lb demo page** (the demos use lb and mi), as for `session.readKilograms`: the
   compare checks the layout, the words are checked by the state's Mac test.
6. **Typed kg is stored beside the pounds** (`kilograms`), issue 262 4's recommendation made concrete; readers stay in
   pounds.

## Log

- 2026-12-03: plan written from a survey of `main` at f2e7ae34 (every literal, helper, input and store). Nothing built.
- 2026-12-03: U1 built: `Measures.wholeWeight`, `weightValue`, `pounds(ofWeight:)`; `ProgressHistory.measures` read with
  History; Exercise detail, Progress and All exercises (and the live picker's rows) through it; `exercise.kilograms`,
  `progress.kilograms`; `ExerciseUnitsTests`. Set est. 1RM's line stays in pounds (U5).
- 2026-12-03: U1 review (second agent): nothing blocking. Fixed: a test that a change in Settings shows on each screen
  when next shown; one name for the shown weight (`Measures.weightValue`); the readout's `whole(_:)`; comments wrapped.
  Stated debt: in kg a change under about 0.11 lb reads "+0 kg" (Weight card, a rep record's gain; never in 2.5 lb
  steps). Until U2, in kg the Swap/Add picker's best is in kg while the live cards are in lb, and a failed read of the
  setting blocks opening the picker. Until U5, Set est. 1RM's sheet is in pounds beside Exercise detail's kg (NEEDS BEN
  at hand-over).
- 2026-12-03: U1's gate failed on `live.rpe` alone (issue 256), #278 waits for Ben. U2 built on `feat/ios-units-live`,
  stacked on U1: `LiveWorkoutModel.measures` (read on open and every read), cards, prompt, Workout complete, the
  glance; `live.kilograms`, `live.completeKilograms`; `LiveUnitsTests`. Scope narrowed with the lead: the set
  editor's "lb" caption and wheel labels move to U5 with the wheel (a kg caption over pound values would be wrong).
- 2026-12-03: #282 raised the picture limit to delta E 2.5 (issue 256, Ben's A). U1 (#278) merged as 2dff37ec after
  the one allowed re-run (the first run's two journeys slowed inside another checkout's index build). U2 takes main.
  Ben on issue 262, 4: a weight typed in kg is kept exactly in its own column, so U5 is unblocked; it adds a Mac test
  that fails on a unit written outside `Measures` in Screens and ScreenModels, and a last sweep.
- 2026-12-03: U5c built on `feat/ios-units-sweep`: `UnitsOnlyThroughMeasuresTests` (a unit in a string literal of
  `Screens` or `ScreenModels` outside `ScreenModels/Units/` fails; shown failing on a planted "100 kg"); Set est.
  1RM's sheet and Start's ask in the setting, a number typed in kg kept as typed (`StatedMax.kilograms`,
  `setEstimatedMax(_:kilograms:for:)`, a number kept as it opened kept whole through `Measures.holding`); the
  progression step written in the setting (NEEDS BEN 3, default: the 2.5, 5 and 10 lb steps written as what they
  add, "1.1 kg · 2.3 kg · 4.5 kg"); the Lab's literals through `Measures`; `ExerciseCard.pounds` gone; the AGENTS.md
  clause dropped. Left as a follow-up: PRs, Workout complete's records, rep records and Exercise detail write a
  kg-typed set from its pounds to one decimal ("101.3" for 101.25); their histories carry pounds only.
