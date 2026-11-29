# The preview's Progression · Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A program's preview gains the Weeks | Progression switch, and Progression: each main lift's plan in pounds from its est. 1RM (in percentages when it has none), the Accessories row, the Blocks rows, a lift's sheet and a block's sheet.

**Architecture:** `Training` gains what a program's main lifts are (a lift, and its work in every week), what a block states about its accessories and RPE cap, and how a planned weight is rounded. `Store` gains migration `v3`, the table of est. 1RMs keyed by the lift, read through `ProgramsStorage`. `ScreenModels` gains the Progression's values and the two sheets' values, all text made on the Mac; `ProgramPreviewModel` holds the tab, the Progression as `Loaded`, and the open sheet. `Screens` gains the switch, the step line, the section label and the app's first sheet component in the design system, and the Progression views.

**Tech Stack:** SwiftUI, Observation, GRDB 7.12.0 behind `Store`, Swift Testing (Mac tests), XCTest (three pictures, one journey extended). No new package or framework.

**Spec:** `apex-ios/docs/roadmap.md` segment 1c; `docs/superpowers/handoff.md` (repo root), "Do now"; `design/export/APEX README.md`, "Lists, search, filters" › Program preview and Program overview, "Actions" › Sheets, Program screens motion; `design/export/overview-decisions.md` turns 2 to 8 and 11 to 13; the reference build `design/export/app/preview.dc.html`. Rules: `apex-ios/AGENTS.md`. The lead's brief of 2026-11-29: an est. 1RM is Ben's data and lives in the database, keyed by the lift; none of his numbers is written into code; a main lift with no est. 1RM shows percentages with no pounds; how the first numbers get in is not built here (issue 111 has the question).

## Scope: segment 1c is two pull requests

The hand-off note asked for a split if the plan showed more than one pull request. It does, along the line the note drew.

- **This plan (1c):** the switch and its slide; Progression (Main lifts, Accessories, Blocks); the lift sheet and the block sheet, on the app's first sheet component; the built-in programs' main lifts and block facts; est. 1RMs in the database (`v3`); how a planned weight is rounded.
- **Next plan (1d), not written here:** the pushed screen's large title that pulling down brings in (one shared piece for Programs and the preview); Programs' labels and cards rising in, a card pressing in, the week bars growing; the motion tokens those need and a way to keep pictures still.

Why they wait: neither reads or writes data, both are about how every pushed screen arrives, and the way to keep pictures still under SwiftUI's own animations is a change to how every picture is taken, which deserves a review of its own. The switch's slide is here because it belongs to the switch, as the week's opening came with the week in 1b; it runs only on a tap, so no picture meets it.

## Global Constraints

- Every hard rule in `apex-ios/AGENTS.md` holds: tokens only (a measurement with no token is a named private constant citing its design source), no shadows, no accessibility work (an identifier only where a journey needs one), middots in copy and never em dashes, one primary type per file, `package` access between modules and `public` only for what the app or tests use, `os.Logger`, `try?` only with a comment, Swift Testing for Mac tests.
- "Data" in `AGENTS.md`: no table or type takes its shape from the old app (its JSON is read for the facts of Ben's programs, never for a shape); every value goes into SQL through `Stored`; a merged migration is never edited (`v1`, `v2`); a change writes `updated_at = MAX(?, created_at)`; a failure is shown, never passed off as no data.
- None of Ben's est. 1RMs is written into code: not in `Training`, not in a migration, not in a fixture of his own programs. The designed states use the demo's sample numbers (368, 255, 425, 160) on the demo's sample program.
- Only `Screens` imports SwiftUI or UIKit. Only `Store` and its tests import GRDB.
- No lint config, hook config, test tolerance or time limit changes. A journey may take 20 s, a picture test 2 s for each state.
- Only `apex-ios/` and `docs/superpowers/handoff.md` change. Nothing under `apex-rn/`.
- Where a demo and `APEX README.md` differ, the README wins: section gap 24, label 8 above its card, card padding 14 × 16, 12 px text is 12/500.
- Behaviour is proved on the Mac through the models. Pictures prove appearance, the journey proves wiring.

## Defaults taken (each goes in the report under NEEDS BEN)

1. **Est. 1RMs are a table, `estimated_max`: one row per lift, in pounds.** A UUID, the lift's id, `pounds`, `created_at`, `updated_at`. One current value per lift, changed in place; the history of an est. 1RM comes from logged sets (segments 6 and 12). The app has no way to write one yet, so every lift in the real app shows percentages until issue 111 is answered.
2. **A lift's id is its name in lowercase with hyphens** (`back-squat`), as a program's is. It is what the database keeps.
3. **A planned weight is rounded to the nearest 5 lb, a half going up** (297.5 is 300). The design states no rule; every number in the demo agrees with this one.
4. **A main lift with no est. 1RM** reads in percentages: the row "4×8 · 75% → 3×3 · 90%", the sheet's weight column the percentage, the sheet's line "In Pillars · no est. 1RM yet". The note "From your est. 1RM" shows when at least one lift has one.
5. **The row's line joins what the two ends share:** "5×5 · 260 lb → 3×2 · 340 lb" as drawn, and "4×8 · 250 → 265 lb" where the first and last week have the same sets and reps (Pillars Hypertrophy). The first and last are working weeks: a deload or a test week is never an end.
6. **A block whose lifts differ** (Pillars Hypertrophy: each lift its own percentages) shows the sets and reps alone on the block sheet, "4×8". Each lift's own sheet has its percentages.
7. **A test week** (the demo's "Heavy single" in Summit's last block) is in the model because the demo draws it. None of Ben's programs has one.
8. **What Ben's programs state for a block,** written by the agent from his definitions: RPE cap 8 for Hypertrophy and Strength (his accessory target is "7-8"), none for Realization; accessories "3×8–15" (his are three sets each, one of four, at 8 to 15 reps); the count of accessories 15, 17 and 18. The weekly RPE a main lift aims at and the session a lift is on are not held: nothing shows them yet.
9. **The Accessories row opens nothing,** as in the demo (its sheet for a program not started is to design).
10. **Spacing and type follow the design system where the demo differs:** 24 between sections where the demo draws 14 and 18; a sheet's card padded 16 where the demo draws 14; the line under a sheet's title is `helper` 12/500 where the demo draws 13/400 (overview turn 5 notes it as off the scale).
11. **Two colour tokens added from the demo,** which the README does not name: `text-dim` `#5C5F68` (the percentage beside a weight: "dim grey") and `segment-lit` `#EDEEF01F` (the switch's selected segment).
12. **The motion token `month-flip` is renamed `side-slide`:** the README gives the same slide (28 pt, 260 ms, the same curve) to the month flip, the workout's tabs, a day's card and this switch. Nothing used the old name.
13. **A read of the est. 1RMs that fails** puts "Could not read your data" in Progression's place. Weeks and Start stay: they do not come from that read.
14. **The block sheet is as tall as its content,** as the demo draws it, and the lift sheet is the large sheet.

## Review Focus

1. **An est. 1RM that would break the arithmetic** (zero, negative, infinite, absurdly large). Expected: the table refuses it. Pinned in Task 2.
2. **The read of est. 1RMs fails.** Expected: Progression shows the failure, never percentages passed off as "no est. 1RM". Pinned in Task 4.
3. **A program with no main lifts or no accessories** (four of the demo's sample programs). Expected: the section is absent, nothing crashes. Pinned in Task 3.
4. **A lift whose weeks are all the same weight.** Expected: a flat step line, no division by zero. Pinned in Task 3.
5. **A weight on a half step** (425 lb at 70% is 297.5). Expected: 300, on every machine: the arithmetic must not go through 0.7. Pinned in Task 1.

---

### Task 0: The numbers before

- [x] **Step 1:** On the clean tree at `1734d33`, 2026-11-29: `make fast` 19 s the first time and 5 s warm (126 passing lines); `make build` 12 s; `make gate-tests` 11 tests: 33.4 s of test time on this checkout's first run, with the start journey at 20.2 s, over its limit (a simulator that had never run); 29.0 s on the second; 23.2 s on the third (the journeys 12.7 s and 7.7 s, a picture class 0.9 s).

### Task 1: What a program's main lifts are, and how a weight is rounded

**Files:**
- Create: `Packages/ApexKit/Sources/Training/Lift.swift`, `Training/BuiltInLifts.swift`, `Training/MainLift.swift`, `Training/PlannedWeight.swift`
- Modify: `Training/Program.swift`, `Training/BuiltInPrograms.swift`, `TestSupport/SamplePrograms.swift`
- Test: `Tests/TrainingTests/PlannedWeightTests.swift`, `Tests/TrainingTests/BuiltInProgramsTests.swift`, `Tests/TestSupportTests/SampleProgramsTests.swift`

**Interfaces (produces):**

```swift
public struct Lift: Identifiable, Hashable, Sendable { public let id: String; public let name: String }
extension Lift { package static let backSquat, benchPress, inclineBenchPress, barbellRow, overheadPress, zercherSquat, romanianDeadlift }

extension Program {
    public struct MainLift: Equatable, Sendable {
        public enum Work: Equatable, Sendable {
            case sets(Int, reps: Int, percent: Double)   // percent of the lift's est. 1RM, 72.5 for 72.5%
            case test                                     // a heavy single, worked up to: no planned weight
        }
        public let lift: Lift
        public let weeks: [Work]                          // one per week of the program
    }
}
// Program.Block gains: public let rpeCap: Int?; public let accessories: String?
//   init(_ name:, weeks:, deloadLast: = false, rpeCap: Int? = nil, accessories: String? = nil)
// Program gains: public let mainLifts: [MainLift]; public let accessoryCount: Int  (both default empty / 0 in init)

public enum PlannedWeight {
    public static func pounds(percent: Double, of max: Double) -> Int
}
```

- [x] **Step 1: Failing tests.** `PlannedWeightTests`: `(70, 368) → 260`, `(72.5, 368) → 265`, `(60, 368) → 220`, `(70, 425) → 300`, `(92.5, 255) → 235`, `(70, 160) → 110` (the demo's numbers). `BuiltInProgramsTests`: every built-in program's main lifts have one work per week; the six lifts of each by name (Bench Press in Functional Athlete, Incline Bench Press in the two Pillars); Functional Athlete's Back Squat is 4×8 at 75, 77, 79, 81, then 3×8 at 65, 4×5 at 80, 83, 85, 87, 3×5 at 70, 3×3 at 90; Pillars Hypertrophy's Back Squat is 4×8 at 79, 81, 83, 84, 83, 84 and its Barbell Row at 74, 76, 78, 80, 78, 80; accessory counts 15, 17, 18; Hypertrophy and Strength cap RPE at 8 and Realization has none; a lift shared by two programs has one id. `SampleProgramsTests`: Summit has four main lifts of twelve weeks, the last a test.
- [x] **Step 2:** `make fast` fails to compile on the missing types.
- [x] **Step 3: Implement.** `PlannedWeight.pounds` computes `percent * max / 500` (so 70% of 425 is 59.5 steps, exactly), rounds half up, times 5. Ben's programs from `apex-rn/src/data/*.json` (facts only): Pillars Hypertrophy's per-lift percentages are Back Squat 79/81/83/84/83/84, Incline Bench Press 77/79/81/83/81/83, Barbell Row 74/76/78/80/78/80, Overhead Press and Romanian Deadlift 75/77/79/81/79/81, Zercher Squat 77/79/81/83/81/83. Summit (the demo): Back Squat, Bench Press, Deadlift (`Lift(id: "deadlift", …)` in `TestSupport`), Overhead Press, each 5×5 at 70, 72.5, 75, 3×5 at 60, 4×4 at 77.5, 80, 82.5, 3×3 at 65, 3×2 at 87.5, 90, 92.5, then a test; 8 accessories; blocks Base (cap 8, "3×10–12"), Build (cap 9, "3×8"), Peak (cap 9, "2 sets"), Test (none).
- [x] **Step 4:** `make fast` passes.
- [x] **Step 5:** Commit: `feat(ios): a program's main lifts, and a planned weight to the nearest 5 lb`.

### Task 2: Est. 1RMs in the database

**Files:**
- Create: `Sources/Store/Store+EstimatedMaxes.swift`
- Modify: `Sources/Store/Migrations.swift`, `Sources/Training/ProgramsStorage.swift`, `Tests/StoreTests/schema.sql`, `Tests/ScreenModelsTests/FailingStorage.swift`
- Test: `Tests/StoreTests/MigrationTests.swift`, `Tests/StoreTests/StoreTests.swift`

**Interfaces (produces):**

```swift
// ProgramsStorage gains:
/// The est. 1RM of every lift that has one, in pounds, by the lift's id.
func estimatedMaxes() throws -> [Lift.ID: Double]

extension Store {
    /// States a lift's est. 1RM, in pounds: the lift's one row is made, or changed.
    public func setEstimatedMax(_ pounds: Double, for liftID: Lift.ID) throws
}
```

`v3`:

```sql
CREATE TABLE estimated_max (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '<Stored.idShape>'),
    lift_id TEXT NOT NULL UNIQUE CHECK (lift_id <> ''),
    pounds REAL NOT NULL CHECK (pounds > 0 AND pounds < 10000),
    created_at TEXT NOT NULL CHECK (created_at GLOB '<Stored.instantShape>'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '<Stored.instantShape>'),
    CHECK (updated_at >= created_at)
) STRICT
```

- [x] **Step 1: Failing tests.** `MigrationTests`: a `v2` database with a run migrates to `v3` with the run untouched and an empty `estimated_max`; the schema is the committed one; the table refuses a bad id, an empty `lift_id`, a second row for one lift, `pounds` of 0, -5, 10000 and `9e999`, and a bad moment. `StoreTests`: no row reads as an empty dictionary; a max set reads back; setting it again changes the one row, keeps `created_at`, moves `updated_at`, and with a clock set back writes `updated_at = created_at`; two lifts read back as two.
- [x] **Step 2:** `make fast` fails.
- [x] **Step 3: Implement.** `setEstimatedMax` is one statement: `INSERT … ON CONFLICT (lift_id) DO UPDATE SET pounds = excluded.pounds, updated_at = MAX(excluded.updated_at, created_at)`. `schema.sql` holds exactly what `sqlite_master` gives after the three migrations. `FailingStorage.estimatedMaxes()` throws when `failsReads`.
- [x] **Step 4:** `make fast` passes.
- [x] **Step 5:** Commit: `feat(ios): est. 1RMs in the database, keyed by the lift (migration v3)`.

### Task 3: What Progression says

**Files:**
- Create: `Sources/ScreenModels/ProgramPreview/PreviewProgression.swift`, `ProgressionText.swift`, `LiftPlan.swift`, `BlockPlan.swift`
- Modify: `Sources/ScreenModels/Stat.swift` (its comment: a value with its label, on a card's stats and a sheet's rows)
- Test: `Tests/ScreenModelsTests/PreviewProgressionTests.swift`, `LiftPlanTests.swift`, `BlockPlanTests.swift`

**Interfaces (produces):**

```swift
public nonisolated struct PreviewProgression: Equatable, Sendable {
    public struct LiftRow: Equatable, Identifiable, Sendable {
        public let id: Lift.ID; public let name: String; public let line: String
        /// One per week: how high the week's weight sits between the lowest (0) and the highest (1). Nil for a week with none.
        public let steps: [Double?]
    }
    public struct AccessoriesRow: Equatable, Sendable { public let title: String; public let line: String }
    public let note: String?                 // "From your est. 1RM"
    public let lifts: [LiftRow]
    public let accessories: AccessoriesRow?
    init(of program: Program, maxes: [Lift.ID: Double])
}

public nonisolated struct LiftPlan: Equatable, Identifiable, Sendable {
    public struct Block: Equatable, Identifiable, Sendable { id: Int; name: String; note: String; rows: [Row] }
    public struct Row: Equatable, Identifiable, Sendable {
        id: Int (the week); week: String; scheme: String; isDeload: Bool; percent: String?; value: String
    }
    public let id: Lift.ID; public let title: String; public let line: String; public let blocks: [Block]
    init(of lift: MainLift, in program: Program, max: Double?)
}

public nonisolated struct BlockPlan: Equatable, Identifiable, Sendable {
    public let id: Int; public let title: String; public let line: String; public let rows: [Stat]
    init(ofBlock index: Int, in program: Program)
}
```

- [x] **Step 1: Failing tests,** on Summit with the demo's maxes (368, 255, 425, 160) unless said:
  - Rows: "5×5 · 260 lb → 3×2 · 340 lb", "5×5 · 180 lb → 3×2 · 235 lb", "5×5 · 300 lb → 3×2 · 395 lb", "5×5 · 110 lb → 3×2 · 150 lb"; note "From your est. 1RM"; Back Squat's steps have 12 entries, the last nil, the lowest (week 4, 220 lb) 0 and the highest (week 11) 1.
  - No maxes: "5×5 · 70% → 3×2 · 92.5%", note nil, steps from the percentages. One max of four: that lift in pounds, the others in percentages, the note shown.
  - Pillars Hypertrophy (built in), Back Squat at 300 lb: "4×8 · 235 → 250 lb"; with no max "4×8 · 79 → 84%".
  - A lift of one work every week: every step 0.5. A program with no main lifts and no accessories (the sample Anchor): `lifts == []`, `accessories == nil`.
  - Accessories: "8 accessories", "Base 3×10–12 · step up when easy"; one accessory reads "1 accessory".
  - `LiftPlan` for Back Squat: title "Back Squat", line "In Summit · from your est. 1RM 368 lb"; blocks Base "5×5 · 70 → 75%", Build "4×4 · 77.5 → 82.5%", Peak "3×2 · 87.5 → 92.5%", Test "A heavy single"; week 2 is ("Week 2", "5×5", not deload, "72.5%", "265 lb"); week 4 is 3×5, deload, "60%", "220 lb"; week 12 is ("Week 12", "Heavy single", nil, "Test"). With no max: line "In Summit · no est. 1RM yet", week 2's percent nil and value "72.5%". A max of 367.6 reads "368 lb".
  - `BlockPlan` for Summit's Base: title "Base", line "Block 1 of 4", rows Weeks "1–4", Main lifts "5×5 · 70 → 75%", RPE cap "8", Accessories "3×10–12, step up when easy", Deload "Week 4, no step-ups". Test: Weeks "12", Main lifts "A heavy single", the other three "None". Pillars Hypertrophy's block: Main lifts "4×8", Deload "None". A block whose lifts share neither percentages nor sets and reps: "By lift".
- [x] **Step 2:** `make fast` fails.
- [x] **Step 3: Implement.** `ProgressionText` (internal) is the one place the wording lives: a work's scheme ("5×5", "Heavy single"), a percentage ("72.5%", "70%"; `en_US`), pounds ("260 lb"), and the span between a first and a last work, which states what the two share once. A span's ends are the working weeks (not a deload, not a test); a block with none reads "A heavy single" when it tests, and takes its deload weeks otherwise. A block's weeks are written once: `PreviewBlock` gains `range: String` ("1–4", or "12" for one week), its `note` is made from it, and `BlockPlan` takes the same text.
- [x] **Step 4:** `make fast` passes.
- [x] **Step 5:** Commit: `feat(ios): what the preview's Progression says, in pounds or in percentages`.

### Task 4: The preview's model holds the tab, the Progression and a sheet

**Files:**
- Create: `Sources/ScreenModels/ProgramPreview/PreviewTab.swift`, `PreviewSheet.swift`
- Modify: `Sources/ScreenModels/ProgramPreview/ProgramPreviewModel.swift`
- Test: `Tests/ScreenModelsTests/ProgramPreviewModelTests.swift`

**Interfaces (produces):**

```swift
public nonisolated enum PreviewTab: CaseIterable, Comparable, Sendable { case weeks, progression; public var title: String }
public nonisolated enum PreviewSheet: Equatable, Identifiable, Sendable { case lift(LiftPlan), block(BlockPlan); public var id: String }

// ProgramPreviewModel gains:
public var tab: PreviewTab                                   // .weeks when the preview opens
public private(set) var progression: Loaded<PreviewProgression>   // read once, when the model is made
public var sheet: PreviewSheet?
public func open(lift id: Lift.ID)
public func open(block id: PreviewBlock.ID)
```

- [x] **Step 1: Failing tests.** A new preview is on Weeks with no sheet. With maxes in the store, `progression` is `.loaded` in pounds; with none, in percentages. With `FailingStorage(failsReads: true)`, `progression` is `.failed`, and `open(lift:)` opens nothing; `blocks` are still there. `open(lift: "back-squat")` sets `.lift` with that lift's plan in the same unit as the row; an id that is no lift's opens nothing. `open(block: 0)` sets `.block`; an index past the last opens nothing. Start still works after a failed read of the maxes.
- [x] **Step 2:** `make fast` fails.
- [x] **Step 3: Implement.** The model keeps the maxes it read, so a row and its sheet can never disagree. A failed read is logged as the model's other failures are.
- [x] **Step 4:** `make fast` passes.
- [x] **Step 5:** Commit: `feat(ios): the preview's model holds its tab, its Progression and the open sheet`.

### Task 5: The switch and Progression on the screen

**Files:**
- Create: `Sources/Screens/DesignSystem/SegmentSwitch.swift`, `SectionLabel.swift`, `StepLine.swift`, `SideSlide.swift`; `Sources/Screens/ProgramPreview/PreviewProgressionView.swift`, `PreviewRow.swift`
- Modify: `design/tokens.json` (`text-dim`, `segment-lit`, `month-flip` → `side-slide`), `Sources/Screens/ProgramPreview/ProgramPreviewScreen.swift`, `PreviewBlockCard.swift` and `Programs/ProgramsScreen.swift` (both take `SectionLabel`), `Sources/TestSupport/Fixtures.swift`, `DesignedState.swift`, `design/states.json`, `scripts/test-map.txt` if a path needs a row
- Test: `Tests/TestSupportTests/DesignedStateTests.swift`; the picture `preview.progression`

**Decisions:**
- `SegmentSwitch<Value: Hashable>(options: [(title: String, value: Value)], selection: Binding<Value>)`: a capsule track of `tonal-fill`, 3 pt inside, segments 30 pt tall, `value` 13/600, the selected one on `segment-lit` in `text`, the others in `text-secondary`. Each segment is a button.
- `SectionLabel(_ text: String, note: String? = nil)`: the eyebrow, its note at the right, 2 pt in from the card's edge. It replaces the three hand-made copies.
- `StepLine(steps: [Double?])`: a `Shape`, 96 × 26, the line between 3 pt from the top (1) and 3 pt from the foot (0), a step per week across the whole width, stroked 1.5 pt in `text-secondary`; a nil week draws nothing.
- `SideSlide(from: HorizontalEdge)`: a `Transition`. Arriving content comes 28 pt from its edge and fades in with `Tokens.Motion.sideSlide`; leaving content is gone at once. The screen picks the edge from the order of the tabs: the side moved toward.
- A Progression row is 56 pt tall: the name `card-name`, its line `helper` in `text-muted` with tabular numerals, then the step line or a chevron. Lift and block rows are buttons; the Accessories row is not.
- Screen order: top card, switch (8 pt under the card, as a label sits over its card), then the tab's content at the section gap.
- `ProgramsModel.samples(run:maxes:today:)` writes the maxes into the state's own store. `DesignedState.previewProgression = "preview.progression"`: Summit's preview on Progression with the demo's four maxes. `states.json`: `"clicks": ["Progression"]`.

- [x] **Step 1:** `make generate` after the token change; a failing `DesignedStateTests` case: the state's preview is on Progression and its first row reads "5×5 · 260 lb → 3×2 · 340 lb".
- [x] **Step 2:** Build the views. `make build`, `make fast`, `make lint`.
- [x] **Step 3:** `make mocks STATE=preview.progression`, `make snapshots-record ONLY=ApexSnapshotTests/PreviewPictureTests` on a fresh boot, `make retest`, `make compare STATE=preview.progression`: open the image. `preview.weeks` gains the switch: its reference changes, named in the commit.
- [x] **Step 4:** Commit: `feat(ios): the Weeks | Progression switch and the Progression tab`.

### Task 6: The sheets

**Files:**
- Create: `Sources/Screens/DesignSystem/SheetFrame.swift`; `Sources/Screens/ProgramPreview/LiftSheet.swift`, `BlockSheet.swift`
- Modify: `ProgramPreviewScreen.swift`, `DesignedState.swift`, `design/states.json`, `SnapshotTests/SnapshotHost.swift` only if a presented sheet is not in the picture
- Test: `DesignedStateTests`; the pictures `preview.lift` and `preview.block`

**Decisions:**
- `SheetFrame(title:line:height:content:)` is the app's sheet (README, "Sheets"): the system sheet with its grabber and its dim, a 44 pt glass close button at the top left (the system's glass, so the transparency setting applies), the title centred in `screen-title`, the line under it in `helper`, `text-secondary`. `height` is `.large` (the content scrolls) or `.content` (the sheet is as tall as what it holds, measured).
- `LiftSheet`: a `SectionLabel` (block, scheme) over a card per block; a row per week 44 pt tall: the week in `value` (64 pt column), the scheme in `helper` `text-muted` with "Deload" beside it in `metric-label`, the percentage in `helper` `text-dim`, the weight in `value`, right-aligned, tabular.
- `BlockSheet`: "The plan" over one card; a row per fact, the label in `helper` `text-secondary`, the value in `value`.
- `DesignedState.previewLift = "preview.lift"` (clicks "Progression", "Back Squat") and `previewBlock = "preview.block"` (clicks "Progression", "Base": check which element the renderer clicks, and name the row's own text if "Base" matches the bars first).
- If the picture host cannot see a presented sheet (it draws the root controller's view), it draws the window instead, for every state, and the existing references must still match unchanged. If they do not, stop and say so: how every picture is taken is not changed to fit one screen.

- [x] **Step 1:** Failing `DesignedStateTests` cases for the two states (the sheet each holds).
- [x] **Step 2:** Build. `make build`, `make fast`, `make lint`.
- [x] **Step 3:** Mocks, record, retest, `make compare` for both: open the images.
- [x] **Step 4:** Commit: `feat(ios): the lift sheet and the block sheet, on the app's first sheet`.

### Task 7: The journey reads Progression before it starts

**Files:** Modify `UITests/StartProgramJourneyTests.swift`

- [x] **Step 1:** In the first launch, before Start: tap "Progression"; "4×8 · 79 → 84%" appears (the real database holds no est. 1RM, so Back Squat reads in percentages: the read is wired); tap "Back Squat"; "Week 6" appears on the sheet; close it; then Start as before.
- [x] **Step 2:** `make affected`, then `make steady ONLY=ApexUITests/StartProgramJourneyTests`: ten in a row, each under 20 s. The times go in the pull request.
- [x] **Step 3:** A screenshot of the real app's Progression with no est. 1RM, and of its lift sheet, by the temporary line the hand-off note describes; open both; remove the line.
- [x] **Step 4:** Commit: `test(ios): the journey reads a program's Progression and a lift's sheet before Start`.

### Task 8: Docs, evidence, review, merge

- [x] **Step 1:** `AGENTS.md`: the map (`Training`, the journeys), "Data" (the est. 1RM table's rule: one row per lift, pounds), "When the mock doesn't cover it" (a worker lists the gap with the default taken under NEEDS BEN in its report; the lead files the issue), "Where tests go" (the journey's new time). `CLAUDE.md`, "Where we are". `docs/roadmap.md`: 1c ticked, 1d added. `design/README.md` if the token note needs the two new names.
- [x] **Step 2:** `make ci-checks` green. One `ios-verifier` agent for the evidence (`make build`, `make fast`, `make lint`, `make gate-tests`), one fresh reviewer agent with the Review Focus.
- [x] **Step 3:** Push, open the pull request, `make gate`; `checks` and `mac-gate` green on the head commit.
- [x] **Step 4:** Rewrite `docs/superpowers/handoff.md` (with the lead's three stale things fixed), merge, delete the branch on the remote, report to the lead.

## What changed against this plan while it was built

- **The week opens on Sunday** (the lead, 2026-11-29, with Ben's answer on issue 111): `Program.weekStart`, a commit of its own between Tasks 6 and 7. The preview's pictures were recorded once, after it.
- **`MainLift` is a type of its own,** not `Program.MainLift`: lint allows one level of nesting.
- **The slide is a view modifier** (`slidesIn(from:on:)`, a phase animator), not a `Transition`: a removed view stays in the layout while a transition runs.
- **The switch sits 12 pt under the top card** (`card-gap`), not 8: the demo draws 4 + 8.
- **The three mocks are captured by hand** and are not in `design/states.json`: the renderer clicks only switches outside the phone.
- **The picture host draws the window.** The four references that existed matched unchanged.
- **The Progression steps are in `AppJourneyTests`,** the shorter journey, not `StartProgramJourneyTests`.
- **After the review:** a lift's id takes only lowercase letters, digits and hyphens (`v3`, before it merged); the journey closes the sheet by a tap near the edge of its close button; the test map runs `AppJourneyTests` for a change to the preview; a picture whose window was not drawn whole fails.
