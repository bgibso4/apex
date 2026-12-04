# A protocol's steps, opened in place

Planning only, 2026-12-03. Written against `main` at `d68182d9`. Nothing built.

The gap: the live workout's Warm-up and Post-workout rows say "8 exercises" or "Pick 3 to 5", but a tap opens
nothing. `TrainingProtocol` holds a name, minutes and a detail line, and no steps
(`Screens/Workout/Live/ProtocolCardView.swift:5-6`; hand-off, segment 2e).

## Decisions (lead, 2026-12-03)

- **Storage is option (a):** the steps are code in `Training`, beside `BuiltInProtocols`. No new table, no migration.
- **The four defaults stand as NEEDS BEN:**
  - doses in his own wording;
  - notes not shown;
  - "Pick 3 to 5" is not a choice and no step is ticked;
  - an open row closes when the app is killed.
- **The pull request says which of his old steps had notes** that are not shown.

## 1. What the design draws

- **APEX README, "Warm-up and Post-workout tabs" (owner 2026-11-23):** "Tapping the row opens its steps in place
  (number, movement, dose); no chevron. A protocol with a single step has nothing to open. Ticking is optional and
  never blocks Continue or Finish workout."
- **The demo** (`Workout Session Demo.dc.html` ~l.776-795, and `app/live.dc.html`, the page `live.*` states use): each
  protocol is `{ name, meta, steps: [[movement, dose]] }`. A tap on the name half (`r.ex`) opens or closes that row
  (`pOpen[k]`, several can be open at once). `many = steps.length > 1` gates it. The round tick (`r.tog`) is a
  separate 44pt target and ticks the **whole protocol**.
- **An open step row:** under the row, `padding: 0 10 10 0`. Each step has a 1px `#1A1D22` hairline above, 7px
  vertical padding and baseline alignment, gap 10. It shows the number (14 wide, 11/700 `#7C7E86`, tabular), the
  movement (flex, 13/600 `#C9CAD0`) and the dose on the right (12/600 `#8F9098`, tabular). There is **no tick on a
  step**, no notes and no chevron (removed in turn 10, workout-decisions l.301/306).
- **"Pick 3 to 5" has no choice behaviour.** It is only the row's meta line, and the demo lists all the steps
  (Leg Swing, World's Greatest Stretch, Inchworm, Band Pull-Apart, Scap Push-up). Nothing is picked or stored.
- **What is saved for a workout:** only the protocol tick, as now. Whether a row is open is view state and is not
  stored (demo state `pOpen`, not part of the record). The old app stored the same: `session_protocols.completed`
  per protocol, never per step.
- **Motion:** opening is m6 "Expand in place: Smooth (350ms)", locked (motion-decisions l.40, l.197). The tick is
  unchanged (fill 180 ms, check pop 320 ms).
- **Session detail's Protocols card** (`SessionProtocolsCard`; session-decisions l.56/67, demo `PN`): Pre-workout
  and Post-workout groups, a name with a moss check or an empty ring, and an "N of M" count. It has **no steps and
  nothing to open. Nothing changes there.**

## 2. Where protocols come from today

- `Training/TrainingProtocol.swift`: `name`, `minutes?`, `detail?`. There are no steps.
- `Training/BuiltInProtocols.swift`: Ben's six warm-ups as static lets (`jumpRope`, `fullAnkle` "8 exercises",
  `shortAnkle` "5 exercises", `dynamicWarmUp` "Pick 3 to 5", `agilityDrills` "Pick 3 to 4", `ankleAndMobility`
  "14 exercises") and four finishers (`finisher(_:)`, single line, no steps).
- These are used by `PillarsSessions.swift` and `FunctionalAthleteSessions.swift` through `Program.Session.warmUp` /
  `.postWorkout`. data.md says "A program's sessions are code, as the program is". The demo's sample is
  `TestSupport/SamplePrograms.swift:238-246` (`demoWarmUp`, `demoPostWorkout`).
- In the store, only ticks: `workout_protocol` (migration v6: `workout_id`, `part`, `name`, `ticked_at`,
  `ticked_zone`, unique on `(workout_id, part, name)`). `ProtocolTick(part, name)` is read through `WorkoutRecord.ticked`,
  written by `WorkoutStorage.tick/untick`, and removed by Discard and Delete. No table holds protocol content.
- Old app: `apex-rn/src/data/*.json` `program.warmup_protocols.<key>` `{name, duration_min, notes?, steps: [{name,
  prescription, notes?, progression?}]}`. The steps agree across all three files (checked: full_ankle 8,
  abbreviated_ankle 5, dynamic_warmup 10, agility_drills 7, full_ankle_plus_mobility 14, jump_rope 1). They have no
  post-workout protocols with steps.

## 3. What must be stored

- **Content:** each protocol's ordered steps, a movement and a dose ("Plantar Fascia Roll", "30 sec/foot"). This is
  program definition, the same kind of thing as a session's exercises, so it is static.
- **Per workout:** nothing new. The design ticks a whole protocol (already in `workout_protocol`), has no step ticks
  and no picks, and does not keep the open state.

## 4. Storage options (a new table needs the lead's or Ben's OK)

- **(a) Steps are code in `Training`, and the existing `workout_protocol` holds the ticks.** This adds
  `TrainingProtocol.steps`, written from his definitions the way the finishers were. It needs no migration and no
  table. Pro: it follows data.md ("sessions are code"; "tables are designed with the first screen that stores the
  data"), costs nothing in the store, and the content changes in a pull request. Con: changing a step is a code
  change (true of every exercise today).
- **(b) A new `protocol_step` table seeded by a migration.** Con: content would live in two places (the sessions
  name protocols in code). A merged migration is never edited, so every wording fix becomes a new migration. Rows
  that are not Ben's data would end up in a backup. Pro: none today.
- **(c) A new `workout_protocol_step` table for step ticks or picks** (`workout_id`, `part`, `protocol`, `step`
  name, `ticked_at/zone`, `created_at/updated_at`, unique per step, removed with the workout). Build it only if
  Ben wants each step ticked, or "Pick 3 to 5" picks recorded. The design draws neither. Con: a new storage
  decision and a second tick inside a row that already has one.
- **(d) Picks in `workout_protocol` as a new column.** Con: changes a merged table for behaviour nobody designed.
- **Recommendation: (a).** Keep the steps as static program content in `Training`. Leave per-workout state as the
  existing whole-protocol tick, with no new table and no migration.

## 5. The plan, for (a)

Read first: `docs/areas/workout-tab.md`, `docs/areas/pushed-screens-and-motion.md` (it grows open, m6),
`docs/areas/data.md` (only to confirm no store change).

**Tests first (Swift Testing, `make fast`):**
1. `Tests/TrainingTests/BuiltInProtocolsTests.swift` (new):
   - Each of Ben's warm-ups has its definition's step count (8, 5, 10, 7, 14, 1).
   - A detail that says "N exercises" agrees with `steps.count`, so the line can never drift from its list.
   - A finisher has no steps.
   - Spot-check first and last step of `fullAnkle` (name and dose).
2. `Tests/ScreenModelsTests/LiveWorkoutProtocolStepsTests.swift` (new, through `LiveWorkoutModel` on
   `Store(.inMemory)`, using `LiveFixture`):
   - A row carries its steps numbered from 1, with movement and dose.
   - A protocol with several steps opens and closes on `toggleSteps`.
   - A single-step protocol (Jump Rope) never opens, and its row says it cannot.
   - Two rows can be open at once.
   - Opening does not tick, and ticking does not open or close.
   - The open state is not in the store: a model rebuilt from the same store has every row closed.
   - Warm-up and Post-workout rows of the same name open separately (keyed by `ProtocolTick`).

**Code:**
- `Training/TrainingProtocol.swift`: add `public struct Step: Equatable, Sendable { name, dose }` nested, and
  `public let steps: [Step]` (init default `[]`). Doc comment: "a protocol with one step has nothing to open".
- `Training/BuiltInProtocols.swift`: add the steps to the six warm-ups, from `apex-rn/src/data/*.json`
  (`name` → movement, `prescription` → dose, in his words: "30 sec/foot", "2×10 reps/side"). Drop the step
  `notes` and `progression`, which the design does not draw. Check them by script against the JSON in the PR, as
  was done for the finishers, and paste the script's output. Rename nothing.
- `TestSupport/SamplePrograms.swift`: give `demoWarmUp` and `demoPostWorkout` the demo's steps exactly (Jump Rope
  1, Ankle Protocol 5, Dynamic Warm-up 5, Hip Mobility 2, Dead Hang 1).
- `ScreenModels/Workout/Live/ProtocolRow.swift`: add `steps: [ProtocolStep]` (number, movement, dose; a new file
  `ProtocolStep.swift`), `canOpen` (`steps.count > 1`) and `isOpen`.
- `ScreenModels/Workout/Live/LiveWorkoutModel.swift`: add `public internal(set) var openProtocols:
  Set<ProtocolTick>`; `protocols(of:)` fills `steps`, `canOpen` and `isOpen`; add
  `toggleSteps(of name: String, in part: WorkoutPart)`, which does nothing when it cannot open. The part →
  `ProtocolPart` mapping is now written twice, in `tick` and `protocols(of:)`. Make it one private helper rather
  than a third copy.
- `Screens/Workout/Live/ProtocolCardView.swift`: the name half is a button (`toggle` closure) only when `canOpen`.
  The tick stays its own target. Under the row, the steps use the demo's metrics as named private constants that
  cite the demo (`stepPadding 7`, `numberWidth 14`, gap 10), with tokens for colour and type. It opens with the
  m6 smooth expand from the motion area file. Remove the "not held yet" line from the doc comment.
  `LiveWorkoutView.swift:227` passes `model.toggleSteps`.
- No change to `Store`, `Migrations.swift`, `schema.sql`, Session detail or `SessionPlan`.

**Designed state and picture:**
- `design/states.json`: add `"live.warmUpSteps"`, with page `design/export/app/live.dc.html` and `taps: ["Ankle
  Protocol"]`. It sits beside `live.warmUp`, named as `live.setEditor` and `live.timeEditor` are, for what it has
  open. Then `make mocks` and check that the tap opened the 5 steps.
- `TestSupport/DesignedState.swift`: add `case liveWarmUpSteps = "live.warmUpSteps"` and add it to the live group at
  l.133. `DesignedState+Live.swift`: `case .liveWarmUpSteps: live.toggleSteps(of: "Ankle Protocol", in: .warmUp)`.
- `SnapshotTests/LivePictureTests` needs no change, since this is a new state on an existing screen. Then
  `make snapshots-record`, `make retest ONLY=ApexSnapshotTests/LivePictureTests`, and
  `make compare STATE=live.warmUpSteps`. The `live.warmUp` reference must not change (rows are closed by default).
  If it does change, name it in the commit.

**Area files:**
- `docs/areas/workout-tab.md`: one bullet. A protocol's steps are program content (`TrainingProtocol.steps`), and
  a tap on a row with more than one step opens them in place (number, movement, dose). Several can be open, and an
  open row is not stored, so a kill closes it. The tick is still the whole protocol's.
- `docs/areas/data.md` l.10 ("A program's sessions are code"): add that each warm-up holds its steps, from his
  definitions and checked by script, and that nothing of a step is stored.

**Defaults taken (NEEDS BEN):**
1. Each step shows his definition's dose words ("30 sec/foot"), not the demo's prose ("30 sec a foot").
2. Step notes ("Lower body days", "Lacrosse ball or golf ball…") and a protocol's own note ("Pick 3-5 exercises
   based on the day's focus") are not shown, because the design draws none. That matters most for the Dynamic
   Warmup, whose 10 steps are split between lower and upper days only in the notes.
3. "Pick 3 to 5" is not a choice. Nothing is picked or ticked per step (option (c) would add that).
4. An open row closes after a kill.

## Where I am

- 2026-12-04 01:55, built (docs1): option (a) as planned. Steps compared with the three JSON files by script, all
  the same. `live.warmUpSteps` recorded; `live.warmUp` unchanged; compare opened (matches the mock but for the
  row height, 64 against 56, and the sample's 4 min, both from before). To stay under the type-length limit, the
  model's protocol code is now `LiveWorkoutModel+Protocols.swift`, and Session detail's fixture helpers moved to
  `DesignedState+Live.swift`. Not written: a test that a warm-up and a post-workout row of the same name open
  apart, since no session has one (the key holds the part). Next: affected, unused, review, PR, gate.
