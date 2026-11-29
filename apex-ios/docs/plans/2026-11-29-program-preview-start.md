# The program preview and Start · Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** A program's card in Programs opens its preview (the top card and Weeks), and Start program starts it: the run before it ends, Home shows the program, and it is still active after the app is killed.

**Architecture:** `Training` gains what a program's week is (its sessions, each on a weekday). `Store` gains migration `v2`: a run can end, the current run is the one not ended, and starting a run ends the one before it in the same change. `ScreenModels` gains `ProgramPreviewModel`; `HomeModel` owns Programs and what is pushed over Home, and reads Home's program through Programs' one read. A UI test runs on a database file of its own that it can empty at launch.

**Tech Stack:** SwiftUI, Observation, GRDB 7.12.0 behind `Store`, Swift Testing (Mac tests), XCTest (one picture, one new journey). No new package or framework.

**Spec:** `apex-ios/docs/roadmap.md` segment 1b; `docs/superpowers/handoff.md` (repo root), "Do now"; `design/export/APEX README.md`, "Lists, search, filters" › Program preview, Program overview, Program actions; `design/export/overview-decisions.md` turns 11 to 13; the reference build `design/export/app/preview.dc.html`. Rules: `apex-ios/AGENTS.md`.

## Scope: segment 1b is two pull requests

The hand-off note asked for a split if the plan showed more than one pull request. It does. The split follows the data: this plan is everything from choosing a program to being on it; the next is what the preview adds for reading.

- **This plan (1b):** what a program's week is; the preview's top card, Weeks and pinned Start; a Programs card opening its preview; what Start writes (`v2`); Home reading the run; the app coming back from the background; the database a UI test starts from; the journey that starts a program, kills the app and finds it active.
- **Next plan (1c), not written here:** the Weeks | Progression switch and Progression (main lifts in pounds from the est. 1RM, with the table that stores one; the lift sheets; the block sheets; the Accessories row); the built-in programs' main lifts and their weekly sets, reps and percentages; the pushed screen's large title; the motion (Programs' labels and cards rising in, bars growing, a card pressing in, the switch's slide), with its tokens and a way to keep pictures still.

Why these wait, each said once:

- **Main lifts and est. 1RMs** are shown only by Progression. A table is designed with the first screen that shows its data, so both arrive with that tab.
- **The large title** is one shared piece for every pushed screen and changes no data. The note asked for it with the preview "or say why not": the flow from choosing to starting is one pull request of work without it, and it belongs with the motion, which is also about how every pushed screen arrives. Until then the preview has the system's inline title, as Programs has.
- **The motion** needs new tokens and a way to keep pictures still. One motion is in this plan because its token exists: a week opens in place with `Tokens.Motion.smooth`.

## Global Constraints

- Every hard rule in `apex-ios/AGENTS.md` holds: tokens only (a measurement with no token is a named private constant citing its design source), no shadows, no accessibility work (an accessibility identifier only where a journey needs one), middots in copy and never em dashes, one primary type per file, `package` access between modules and `public` only for what the app or tests use, `os.Logger` (subsystem `com.cadre.apex`, category = module), `try?` only with a comment, Swift Testing for Mac tests.
- "Data" in `AGENTS.md`: no table or type takes its shape from the old app; every value goes into SQL through `Stored`; a merged migration is never edited (`v1` is merged); a change writes `updated_at = MAX(?, created_at)`; a failure is shown, never passed off as no data or as done.
- Only `Screens` imports SwiftUI or UIKit. Only `Store` and its tests import GRDB.
- No lint config, hook config, test tolerance or time limit changes. A journey may take 20 s, a picture test 2 s for each state.
- Only `apex-ios/` and `docs/superpowers/handoff.md` change. Nothing under `apex-rn/` or `workers/`: Ben's definitions there are read, never edited.
- Where a demo and `APEX README.md` differ, the README wins (issue 95's rule): section gap 24, label 8 above its card, card padding 14 × 16, 12 px text is 12/500, nested radius 6.
- Behaviour is proved on the Mac through the models. The picture proves appearance, the journey proves wiring.

## Defaults taken (each goes in the report under NEEDS BEN)

1. **A started program begins the day it is started.** `started_on` is today, and week 1 is that day and the six after it. Sessions stay on their weekdays, so every seven days hold each of them once whatever day the run begins. The design leaves this open ("when a started program begins").
2. **The alert's wording** (the design: "wording to come"). Title "End Pillars and start Summit?", message "Ending a program is final.", buttons "Start Summit" and "Cancel". The title and the button are the demo's stand-in; the message is the design's own rule for ending.
3. **A run that has passed its last week is still the run the app is on** until another program is started, which ends it as it would any other. Program complete is segment 7.
4. **After Start the app goes back to Home**, which shows the program. The program overview (segment 2) is where it will go.
5. **Home with a program shows the program's Programs card** (goal and level, the "Week 1 of 6" tag, the bars with progress), and tapping it opens Programs. Home's own cards for a program are segment 3; without this Home would say "No Active Program" over an active one, and nothing would lead back to Programs.
6. **The active program's card in Programs opens nothing.** It opens the overview, segment 2.
7. **A Start that fails is said in a system alert**, "Could not start Summit", with the store's reason. Not designed.
8. **A week's sessions carry no length.** The mock draws "70 min" on each. Ben's programs state no length, and Home's mock calls its figure an estimate ("about 55 min"), which needs the session's exercises. Left out until they exist.
9. **The preview lists a week Monday first**, as the day tiles are drawn. Ben's own week opens on Sunday; the order is the screen's, not the program's.
10. **Session names lose their em dashes:** "Upper Strength — Heavy Pull" is "Upper Strength · Heavy Pull", "Upper Power — Push/Explosive" is "Upper Power · Push/Explosive". Home's mock already writes the first that way.
11. **Home reads its program through Programs' model, not a protocol of its own.** The note asked for a storage protocol for Home. Home shows only what Programs already reads, so it reads through the `ProgramsModel` it owns: one read, `Loaded` as before, and the two screens cannot disagree. Home gets its own protocol with the first thing only Home needs (segment 3).
12. **A UI test never opens the real database file.** Under `-UITest` the app's database is `uitest.sqlite`, and `-FreshData` empties that file first. No flag can delete `apex.sqlite`.
13. **Two tokens added,** from the preview demo, as the README names neither: `lead` 15/600 (the top card's line, turn 16a) and `tile-lit` `#EDEEF01A` (a lit day tile). A day tile's radius is `nested` 6 and its letter `helper` 12/500, where the demo draws 8 and 12/600.
14. **`v2` ends the runs a `v1` database holds beyond its current one**, each on the day the run made after it began. No build has written a run on the phone; a simulator's database may hold several.
15. **Starting and ending a run store a day, with no moment or time zone of their own** (added after the review: the 1a note left "whether tapping Start is such a moment" to this segment). The app shows the day a program started or ended, never a time; the instant of the tap is the row's `created_at`. Task 2 has the reasoning. If Ben reads starting a program as "something he did", a later migration adds the columns.

## Review Focus

1. **Start tapped twice.** Expected: one run. Pinned in Task 4.
2. **The run the app is on is of a program this build does not have, and Start is tapped.** Expected: the alert still asks, naming "your current program"; nothing crashes. Pinned in Task 4.
3. **The write fails.** Expected: the failure is said, the preview stays, nothing looks started. Pinned in Task 4.
4. **The day changes while the preview is open.** Expected: the run starts on the day Start is tapped. Pinned in Task 4.
5. **A `v1` database with several runs.** Expected: after `v2` exactly one is current, the one `v1` called current. Pinned in Task 2.

---

### Task 0: The numbers before

- [x] **Step 1:** On the clean tree at `16838e3`, 2026-11-29, this worktree's first runs: `make fast` 18 s cold and 5 s warm (79 passing lines); `make build` 12 s; `make gate-tests` green, 9 tests, 12.0 s of test time (the journey 9.6 s, a picture class 1.0 s), wall 76 s of which boot 24 s and tests 43 s (a simulator that had never run).

### Task 1: What a program's week is

**Files:**
- Create: `Packages/ApexKit/Sources/Core/Weekday.swift`
- Modify: `Packages/ApexKit/Sources/Training/Program.swift`, `BuiltInPrograms.swift`; `Sources/TestSupport/SamplePrograms.swift`
- Test: `Tests/CoreTests/WeekdayTests.swift`, `Tests/TrainingTests/BuiltInProgramsTests.swift`, `Tests/TestSupportTests/SampleProgramsTests.swift`

**Interfaces:**
- Produces:
  ```swift
  // Core
  /// A day of the week. In the design's order: a week is drawn Monday to Sunday.
  public enum Weekday: Int, CaseIterable, Comparable, Sendable { case monday = 1, tuesday, wednesday, thursday, friday, saturday, sunday }
  // Training
  extension Program {
      /// One training session of the program's week. Every week of a program has the same sessions.
      public struct Session: Equatable, Sendable {
          public let name: String
          public let weekday: Weekday
          public init(_ name: String, on weekday: Weekday)
      }
  }
  // Program: `public let sessions: [Session]` replaces the stored `daysAWeek`.
  // public var trainingDays: Set<Weekday> { get }   public var daysAWeek: Int { trainingDays.count }
  // init(id:name:goal:level:line:blocks:sessions:)
  ```
- Ben's sessions, from `apex-rn/src/data/*.json` (`weekly_template`; Saturday is rest in all three):

  | Weekday | Functional Athlete | Pillars and Pillars Hypertrophy |
  |---|---|---|
  | Sunday | Athletic Power & Conditioning | Athletic Power & Conditioning |
  | Monday | Upper Strength · Heavy Pull | Upper Strength · Heavy Pull |
  | Tuesday | Run + Movement | Run + Hips |
  | Wednesday | Upper Power · Push/Explosive | Upper Power · Push/Explosive |
  | Thursday | Lower Strength & Development | Lower Strength & Development |
  | Friday | Athletic Lower & Agility | Athletic Lower & Agility |

- The samples: Summit, as `preview.dc.html` draws it: Monday "Lower · Squat", Tuesday "Upper · Bench", Thursday "Lower · Deadlift", Saturday "Upper · Press". Pillars, as `program.dc.html` draws it: Monday "Lower Strength · Squat", Tuesday "Upper Strength · Heavy Push", Thursday "Upper Strength · Heavy Pull", Friday "Run + Hips", Saturday "Full Body · Volume". The other four are drawn nowhere but as a count: "Session 1" to "Session N", Anchor and Engine on Monday, Tuesday, Thursday, Friday; Foundations and Rebuild on Monday, Wednesday, Friday.

- [x] **Step 1: Write the failing tests.**
  - `WeekdayTests.theWeekRunsMondayToSunday`: `Weekday.allCases.first == .monday`, `.last == .sunday`, `allCases == allCases.sorted()`, count 7.
  - `BuiltInProgramsTests.theirWeeksAreBensSessions`: each program's `sessions.map(\.name)` and `map(\.weekday)` equal the table, written Sunday first as Ben's week runs; `trainingDays` is every weekday but `.saturday`; `daysAWeek == 6`.
  - `BuiltInProgramsTests.everyCardFieldIsWrittenAndHasNoEmDash`: also every session name.
  - `SampleProgramsTests.theyAreTheMocksSixInItsOrder`: days a week still 5, 4, 4, 3, 3, 4; `summitsWeekIsThePreviewDemos`: the four names and weekdays above.
- [x] **Step 2:** `make fast` fails to compile.
- [x] **Step 3: Implement.** `Functional Athlete` and the two Pillars programs share their sessions but for Tuesday's: write the six once.
- [x] **Step 4:** `make fast`, `make lint`, `make build` pass.
- [x] **Step 5: Commit** `feat(ios): a program's week: its sessions and their weekdays`.

### Task 2: A run can end, and starting one ends the run before it

**Files:**
- Modify: `Sources/Store/Migrations.swift`, `Store+ProgramRuns.swift`; `Sources/Training/ProgramsStorage.swift`; `Tests/StoreTests/schema.sql`
- Test: `Tests/StoreTests/MigrationTests.swift`, `StoreTests.swift`

**Interfaces:**
- Produces:
  ```swift
  public protocol ProgramsStorage {
      /// The run the app is on: the one that has not ended. Nil when no program is active.
      func currentRun() throws -> ProgramRun?
      /// Starts a run of the program on `day`, which becomes the run the app is on. The run it was on until then
      /// ends that day. One change: both happen, or neither.
      func startRun(of programID: Program.ID, on day: Day) throws
  }
  ```
- `v2`, three statements in this order:
  ```sql
  ALTER TABLE program_run ADD COLUMN ended_on TEXT CHECK (ended_on IS NULL OR ended_on GLOB '<Stored.dayShape>');
  UPDATE program_run SET ended_on = (
      SELECT next.started_on FROM program_run AS next
      WHERE (next.created_at, next.id) > (program_run.created_at, program_run.id)
      ORDER BY next.created_at, next.id LIMIT 1);
  CREATE UNIQUE INDEX program_run_current ON program_run ((ended_on IS NULL)) WHERE ended_on IS NULL;
  ```
  `ended_on` is a day, as `started_on` is: the app shows the day a program ended ("Ended Aug 20"), never a time, and the day is the answer to "which day did this count for". Tapping Start needs no moment of its own: `created_at` is that instant, and `started_on` the day it counted for. The index is what makes "the run not ended" one run: two rows that have not ended are refused.
- `startRun` in one `queue.write`: `UPDATE program_run SET ended_on = ?, updated_at = MAX(?, created_at) WHERE ended_on IS NULL`, then the `INSERT`. `currentRun` selects `WHERE ended_on IS NULL`; its `ORDER BY` goes.

- [x] **Step 1: Write the failing tests.**
  - `MigrationTests.v2EndsEveryRunButTheOneV1CalledCurrent`: migrate `upTo: "v1"`; insert three runs with `created_at` an hour apart and `started_on` 2026-08-03, 2026-09-07, 2026-10-05, and a fourth made in the same millisecond as the third with a greater id and `started_on` 2026-10-12; migrate; the four `ended_on` are `2026-09-07`, `2026-10-05`, `2026-10-12`, `NULL`, and each `updated_at` is unchanged.
  - `v2LeavesAnEmptyDatabaseAndASingleRunAlone`: one run stays `NULL`.
  - `theTableRefusesABadDayOfEnding`, arguments `""`, `"Aug 3"`, `"2026-8-3"`, `"2026-08-03T00:00:00.000Z"`.
  - `twoRunsCannotBothBeCurrent`: a second insert with `ended_on` NULL throws; with a day it is taken.
  - `theSchemaIsTheCommittedOne` fails until `schema.sql` holds the new column and index.
  - `StoreTests.startingARunEndsTheOneBeforeItThatDay`: start `pillars` on 2026-08-03, then `summit` on 2026-08-20 with the clock an hour on; `currentRun()` is summit's; read with a plain query: the first row has `ended_on = '2026-08-20'` and `updated_at` the second instant, the second `ended_on` NULL.
  - `anEndedRunsChangeIsNeverBeforeItsMaking`: the clock set back an hour before the second start; the first row's `updated_at == created_at`.
  - `aRunMadeBeforeTheCurrentOneIsNeverCurrentAgain` replaces `theRunMadeLastIsTheCurrentOne` and `runsMadeInTheSameInstantGiveTheSameAnswerEveryTime`: three starts, two in the same instant; the current run is the third.
- [x] **Step 2:** `make fast` fails.
- [x] **Step 3: Implement.** `Store.startRun` becomes the protocol's; the doc comments on `currentRun` and in `Migrations.swift` say what is true now.
- [x] **Step 4:** `make fast`, `make lint` pass.
- [x] **Step 5: Commit** `feat(ios): a run ends, and the current run is the one that has not`.

### Task 3: Home reads its program, and the app comes back from the background

**Files:**
- Create: `Sources/ScreenModels/Home/HomeProgram.swift`
- Modify: `Sources/ScreenModels/Loaded.swift`, `AppModel.swift`, `Home/HomeModel.swift`, `Programs/ProgramCard.swift`, `Programs/ProgramsModel.swift`; `Sources/Screens/Home/HomeScreen.swift`, `RootScreen.swift`, `Programs/ProgramCardView.swift`; `Sources/TestSupport/DesignedState.swift`; `App/ApexApp.swift`; `scripts/test-map.txt`
- Test: `Tests/ScreenModelsTests/HomeModelTests.swift`, `ProgramsModelTests.swift`, `AppModelTests.swift` (new), `Tests/TestSupportTests/DesignedStateTests.swift`

**Interfaces:**
- Produces:
  ```swift
  extension Loaded { public func map<New>(_ transform: (Value) -> New) -> Loaded<New> }
  // ProgramCard: `public let isActive: Bool` (true for the card built with a run).
  // ProgramsModel: `public var activeCard: Loaded<ProgramCard?> { get }`  the first card with `isActive`, from `content`.
  /// What Home shows of the program the app is on.
  public nonisolated enum HomeProgram: Equatable, Sendable {
      /// The active program, as its card in Programs. Home's own cards for a program are segment 3.
      case active(ProgramCard)
      /// No program is active. The eyebrow names the program that last ended and its day; nil when none has.
      case none(eyebrow: String?)
  }
  // HomeModel:
  //   public let programs: ProgramsModel
  //   public var program: Loaded<HomeProgram> { get }      from programs.activeCard
  //   public init(programs: ProgramsModel, lastEnded: EndedProgram?, calendar: Calendar, path: [HomeDestination] = [])
  //   public func openPrograms()      replaces chooseProgram(): "Choose a program" and the active card both call it
  //   public func refresh()           programs.refresh()
  //   `noProgramEyebrow` becomes private: it is the eyebrow of `.none`.
  // AppModel: `init(selectedTab: = .home, home:)`; `programs` goes (it is `home.programs`); `public func refresh() { home.refresh() }`
  ```
- `HomeScreen` switches on `model.program`: `.failed` shows `StorageFailedView`; `.none` the `NoProgramCard`; `.active` a `Button` holding `ProgramCardView`, plain style, identifier `home.program`, calling `openPrograms()`. It calls `model.refresh()` when it appears. `RootScreen` reads `scenePhase` and calls `model.refresh()` when it becomes `.active`.

- [x] **Step 1: Write the failing tests.**
  - `ProgramsModelTests.theActiveCardIsTheOneUnderActive`: Pillars started → `activeCard == .loaded(card)` with `card.isActive`, name "Pillars"; no run → `.loaded(nil)`; every other card has `isActive == false`; a failing read → `.failed`.
  - `HomeModelTests`: `withNoRunHomeSaysNoProgram` (`.loaded(.none(eyebrow: "Pillars ended Aug 20"))`, and `eyebrow: nil` with no `lastEnded`; the three existing eyebrow tests read it there); `homeShowsTheActiveProgram` (`.loaded(.active(card))`, tag "Week 3 of 11"); `aReadThatFailsIsShownAsAFailureNeverAsNoProgram` (a storage whose read throws → `.failed`, not `.none`); `aRunOfAProgramThisBuildDoesNotHaveIsAFailure`; `refreshFollowsTheStoreAndTheDay` (a run started through the store shows after `refresh()`; today moving from Aug 9 to Aug 10 turns "Week 1 of 11" into "Week 2 of 11"); `openingProgramsPushesItOnce`.
  - `AppModelTests.comingBackRefreshesWhatHomeShows`: a run started through the store, then `app.refresh()` → `app.home.program` is `.active`.
  - `DesignedStateTests`: both existing states still hold, read through `home.programs` and `home.program`.
- [x] **Step 2:** `make fast` fails.
- [x] **Step 3: Implement.** The failing-storage conformer in `ProgramsModelTests` is used by `HomeModelTests` too: move it to a file of its own in `ScreenModelsTests` (`FailingStorage.swift`), with `startRun` that throws too.
- [x] **Step 4:** `make fast`, `make lint`, `make build` pass. `make affected` green on unchanged references.
- [x] **Step 5: Commit** `feat(ios): Home reads the program the app is on, and again when the app comes back`.

### Task 4: The preview's model, and Start

**Files:**
- Create: `Sources/ScreenModels/ProgramPreview/ProgramPreviewModel.swift`, `PreviewBlock.swift`, `DayTile.swift`, `StartQuestion.swift`; `Sources/ScreenModels/WeekdayNames.swift` (the names a weekday is shown by are the screens', so they are not in `Core`)
- Modify: `Sources/ScreenModels/Home/HomeDestination.swift`, `HomeModel.swift`; `Programs/ProgramsModel.swift`, `ProgramCard.swift`
- Test: `Tests/ScreenModelsTests/ProgramPreviewModelTests.swift`, `HomeModelTests.swift`, `ProgramsModelTests.swift`

**Interfaces:**
- Consumes: `Program.sessions`, `ProgramsStorage.startRun`, `ProgramCard.Block`.
- Produces:
  ```swift
  extension Weekday { var letter: String { get }; var short: String { get } }   // "M", "Mon": package, in ScreenModels
  public nonisolated struct DayTile: Equatable, Sendable { public let letter: String; public let isTrainingDay: Bool }
  public nonisolated struct PreviewBlock: Equatable, Identifiable, Sendable {
      public struct Week: Equatable, Identifiable, Sendable {
          public let number: Int                 // also its id
          public let title: String               // "Week 4"
          public let note: String                // "4 sessions", "Deload · 4 sessions", "1 session"
          public let sessions: [Session]
      }
      public struct Session: Equatable, Sendable { public let day: String; public let name: String }   // "Mon"
      public let name: String                    // "Base"; also its id
      public let note: String                    // "Weeks 1–4" (an en dash, as the mock), "Week 12"
      public let weeks: [Week]
  }
  public nonisolated struct StartQuestion: Equatable, Sendable {
      public let title, message, confirm: String
  }
  @Observable public final class ProgramPreviewModel {
      public let title: String                   // the program's name
      public let goal: String                    // the top card's eyebrow
      public let line: String
      public let bars: [ProgramCard.Block]       // every bar `.plain`
      public let days: [DayTile]                 // seven, Monday first
      public let stats: [Stat]                   // Weeks, Level
      public let blocks: [PreviewBlock]
      public private(set) var openWeeks: Set<Int>          // [1] at first
      public func toggle(week: Int)
      /// Set when Start must ask first: another program is active. The screen shows it as the system alert.
      public var question: StartQuestion?
      /// Set when a Start failed, read or write. The screen says it in an alert; nothing looks started.
      public var failure: StorageFailure?
      public let failureTitle: String            // "Could not start Summit"
      public func start()                        // "Start program"
      public func confirmStart()                 // the alert's "Start Summit"
      init(program: Program, catalog: [Program], storage: any ProgramsStorage, today: @escaping () -> Day,
           started: @escaping () -> Void)
  }
  // Identity is its equality: a destination holds the model of the screen it pushes.
  extension ProgramPreviewModel: Hashable   // nonisolated ==, hash(into:) by ObjectIdentifier
  // HomeDestination: `case preview(ProgramPreviewModel)`
  // ProgramsModel: public func preview(of id: Program.ID, started: @escaping () -> Void) -> ProgramPreviewModel?
  //   nil for the active program (it opens its overview, segment 2) and for an id the catalog does not have.
  // HomeModel: public func openPreview(of id: Program.ID)
  //   pushes `.preview`; when that preview starts its program: `path = []`, then `refresh()`.
  ```
- `start()`: reads `currentRun()`. No run: starts at once. A run: sets `question` and writes nothing. The question names the run's program by its name in `catalog`, or "your current program" for an id the catalog does not have; its texts are default 2's. `confirmStart()` and the direct start call `storage.startRun(of:on: today())`, then `started()`. An error from either sets `failure` (`String(describing:)`, logged as `ProgramsModel` logs). After one start has succeeded the model starts nothing more.
- `ProgramCard`'s bars are built once: `ProgramCard.Block.all(of: Program, done: Int?, current: Int?)` (static, internal) is what the card's `init` and the preview both call.

- [x] **Step 1: Write the failing tests** (`ProgramPreviewModelTests`, Summit from `Program.samples`, a real store in memory, a fixed today unless said):
  - `itSaysWhatTheProgramIs`: title "Summit", goal "Strength", line "Builds to a heavy single on each main lift.", stats `[Stat("12", "Weeks"), Stat("Advanced", "Level")]`.
  - `theBarsShowNoProgress`: blocks Base 4, Build 4, Peak 3, Test 1; every fill `.plain`; weeks 4 and 8 the only deloads.
  - `theTilesAreTheWeekMondayFirst`: letters `M T W T F S S`; lit: Monday, Tuesday, Thursday, Saturday.
  - `everyWeekIsListedUnderItsBlock`: block names Base, Build, Peak, Test; notes "Weeks 1–4", "Weeks 5–8", "Weeks 9–11", "Week 12"; week numbers 1 to 12 in order; week 4's note "Deload · 4 sessions", week 1's "4 sessions".
  - `aWeekListsItsSessionsMondayFirst`: Summit's are Mon "Lower · Squat", Tue "Upper · Bench", Thu "Lower · Deadlift", Sat "Upper · Press"; for `Program.builtIn[1]` (Pillars, written Sunday first) the days read Mon, Tue, Wed, Thu, Fri, Sun.
  - `aWeekOfOneSessionSaysSession`: a program with one session → "1 session".
  - `weekOneIsOpenAtFirstAndAWeekTogglesAlone`: `openWeeks == [1]`; `toggle(week: 3)` → `[1, 3]`; `toggle(week: 1)` → `[3]`.
  - `withNoProgramActiveStartStartsAtOnce`: `question == nil`, the store's current run is summit's on today, `started` was called once.
  - `withAnotherProgramActiveStartAsksFirst`: Pillars running → `question == StartQuestion(title: "End Pillars and start Summit?", message: "Ending a program is final.", confirm: "Start Summit")`; the current run is still Pillars'; `started` not called.
  - `confirmingEndsTheOtherProgramAndStartsThisOne`: after `confirmStart()` the current run is summit's and `started` was called once.
  - `startingTwiceMakesOneRun` (Review Focus 1): `start()` twice with no run active; then, read with the store, starting a third program asks to end Summit, and `started` was called once.
  - `aRunOfAProgramThisBuildDoesNotHaveIsStillAskedAbout` (Review Focus 2): a run of `"retired"` → title "End your current program and start Summit?".
  - `aStartThatFailsIsSaidAndNothingLooksStarted` (Review Focus 3): `FailingStorage` → after `start()`, `failure != nil`, `failureTitle == "Could not start Summit"`, `started` not called; and with a storage whose read works and whose write throws, the same after `confirmStart()`.
  - `theRunStartsOnTheDayStartIsTapped` (Review Focus 4): today moves from 2026-08-20 to 2026-08-21 after the model is made → the run's `startedOn` is 2026-08-21.
  - `ProgramsModelTests.aProgramThatIsNotActiveHasAPreview`: `preview(of: "summit")?.title == "Summit"`; `preview(of: "pillars")` is nil while Pillars runs; `preview(of: "nope")` is nil.
  - `HomeModelTests.openingAProgramPushesItsPreview`: `openPrograms()`, `openPreview(of: "summit")` → the path's last is `.preview` of a model titled "Summit"; opening the active program leaves the path as it was. `startingFromThePreviewGoesHomeToTheProgram`: on that preview `start()` → `path == []` and `program` is `.active` with tag "Week 1 of 12".
- [x] **Step 2:** `make fast` fails.
- [x] **Step 3: Implement.**
- [x] **Step 4:** `make fast`, `make lint` pass.
- [x] **Step 5: Commit** `feat(ios): the preview's model: a program's weeks, and Start`.

### Task 5: The preview screen, its designed state and its picture

**Files:**
- Create: `Sources/Screens/ProgramPreview/ProgramPreviewScreen.swift`, `PreviewTopCard.swift`, `PreviewBlockCard.swift`, `StartBar.swift`; `Sources/Screens/DesignSystem/DayTiles.swift`; `SnapshotTests/PreviewPictureTests.swift`; `design/mocks/preview.weeks.png` (`make mocks`); `SnapshotTests/__Snapshots__/PreviewPictureTests/state.preview-weeks.png` (recorded)
- Modify: `design/tokens.json` and the generated `Tokens.swift`; `design/states.json`; `Sources/Screens/DesignSystem/Card.swift`; `Sources/Screens/Home/HomeScreen.swift`; `Programs/ProgramsScreen.swift`; `Sources/TestSupport/DesignedState.swift`; `scripts/test-map.txt`
- Test: `Tests/TestSupportTests/DesignedStateTests.swift`

**Interfaces:**
- Consumes: `ProgramPreviewModel`, `HomeDestination.preview`, `HomeModel.openPreview(of:)`, `ProgramCard.isActive`.
- Produces: the designed state `preview.weeks` (`DesignedState.previewWeeks`): `Program.samples`, no run, Home's path `[.programs, .preview(Summit's)]`, today the mock's day.

Measurements, from `design/export/app/preview.dc.html` unless a token is named:
- Screen: inline title (the program's name); content starts `contentTop` under the bar; side padding `screenPadding`; the top card, then a block every `sectionGap`.
- Top card (`Card`): the goal as an `Eyebrow`; the line 6 under it in `lead`, `text`; `BlockBars` 16 under; `DayTiles` 14 under; `StatRow` 14 under, set out to the card's edges as on a Programs card.
- `DayTiles`: seven equal tiles 6 apart, 28 high, radius `nested`; the letter in `helper`; lit: fill `tileLit`, letter `text`; unlit: no fill, letter `textMuted`.
- A block: its name and its note as two `Eyebrow`s on one row, the note at the right, inset 2 from the card's edge, `sectionLabelGap` above the card. The card holds rows edge to edge, top to bottom (`Card` gains that form: side padding only), with a 1 pt `border` hairline between rows.
- A week's row: 44 high (`tapTarget`); the title in `cardName`, `text`; 8 to the note in `helper`, `textMuted`; 8 to a `chevron.down`, `textMuted`, turned half round when the week is open. The whole row toggles the week, inside `withAnimation(Tokens.Motion.smooth)`. Open, its sessions follow under a hairline: rows 44 high, the day in a 58 pt column (`helper`, `textMuted`), 10, the name (`cardName`, `text`).
- `StartBar`, in `safeAreaInset(edge: .bottom)`: "Start program" in the `.primary` style, `screenPadding` in from the sides, 16 above the tab bar; behind it the field fading in from clear over 190 pt (clear at the top, 92% at two fifths, solid at the foot), which lets no touch through to the page.
- The alerts are the system's: `.alert(question.title, …)` with the confirm button and Cancel, the message under; `.alert(failureTitle, …)` with the reason and OK.
- A Programs card that is not active is a `Button` (plain style, identifier `program.<id>`) calling `open(card.id)`; `ProgramsScreen` takes `open: (Program.ID) -> Void`, and `HomeScreen` passes `model.openPreview(of:)`.

- [x] **Step 1:** Tokens: add `lead` and `tile-lit` (default 13) to `design/tokens.json`; `make generate`. `design/states.json`: `{ "name": "preview.weeks", "page": "design/export/app/preview.dc.html" }`; `make mocks STATE=preview.weeks`; open the image.
- [x] **Step 2: Write the failing tests.** `DesignedStateTests.previewWeeksIsTheMocksSummit`: Home's path ends in `.preview` of a model titled "Summit" with `openWeeks == [1]`, twelve weeks, and no run in its store (`home.program == .loaded(.none(eyebrow: nil))`). Add the case, `PreviewPictureTests` (one test: `SnapshotHost.assertStates(ofScreen: "preview")`), and the `test-map.txt` rows: `ScreenModels/ProgramPreview/` and `Screens/ProgramPreview/` run `StartProgramJourneyTests PreviewPictureTests`; the Home rows add `PreviewPictureTests StartProgramJourneyTests`; the Programs rows add them too.
- [x] **Step 3: Build the screen.**
- [x] **Step 4:** `make fast`, `make lint`, `make build`. On a freshly booted simulator: `make snapshots-record ONLY=ApexSnapshotTests/PreviewPictureTests`, `make retest ONLY=ApexSnapshotTests/PreviewPictureTests`, `make compare STATE=preview.weeks`. Open `build/compare/preview.weeks.png` and fix what differs from the mock for a reason other than the defaults (no switch, no large title, no lengths). The other pictures pass on unchanged references.
- [x] **Step 5:** By hand on the simulator (`make run`): Programs, a preview scrolled to its foot, a week opened and closed, Start, Home with the program, a second program's alert. Screenshot each (`xcrun simctl io "<simulator>" screenshot`), open them, list the paths for the pull request.
- [x] **Step 6: Commit** `feat(ios): the program preview: the top card, Weeks and Start` (the body names the new reference image).

### Task 6: The database a UI test starts from

**Files:**
- Modify: `Sources/Core/Launch/LaunchOptions.swift`; `Sources/Store/Store.swift`; `App/ApexApp.swift`; `UITests/AppJourneyTests.swift`
- Test: `Tests/CoreTests/LaunchOptionsTests.swift`, `Tests/StoreTests/StoreTests.swift`

**Interfaces:**
- Produces:
  ```swift
  // LaunchOptions
  /// `-FreshData`, with `-UITest` only: the app starts on an empty database. Alone it does nothing.
  public private(set) var startsFresh = false
  // Store
  /// Removes the database at `url` and the files SQLite keeps beside it. Nothing to remove is not an error.
  public static func remove(at url: URL) throws
  ```
- `ApexApp.realApp(options:)`: the file is `uitest.sqlite` under `-UITest` and `apex.sqlite` otherwise, both in Application Support; `Store.remove(at:)` is called only on `uitest.sqlite`, when `startsFresh`. A removal that fails is a launch failure, shown like any other.

- [x] **Step 1: Write the failing tests.**
  - `LaunchOptionsTests`: `freshDataIsReadUnderAUITest` (`["-UITest", "-FreshData"]` → true); `freshDataAloneDoesNothing` (`["-FreshData"]` → false); `aReleaseBuildIgnoresFreshData`.
  - `StoreTests.aRemovedDatabaseStartsEmpty`: a file store with a run; let it go; `Store.remove(at:)`; open again → no run, and the folder holds no file whose name starts with the database's. `removingWhatIsNotThereIsNotAnError`.
- [x] **Step 2:** `make fast` fails.
- [x] **Step 3: Implement.** `AppJourneyTests` launches with `["-FreshData"]`: it expects no program, and the simulator keeps its database from run to run.
- [x] **Step 4:** `make fast`, `make lint`, `make build`; `make retest ONLY=ApexUITests/AppJourneyTests` after a build (`make affected`).
- [x] **Step 5: Commit** `feat(ios): a UI test runs on a database of its own, emptied when it asks`.

### Task 7: The journey that starts a program

**Files:**
- Create: `UITests/StartProgramJourneyTests.swift`
- Modify: `scripts/test-map.txt` (if Task 5 left the class unnamed anywhere)

- [x] **Step 1: Write the journey** `testAProgramIsStartedSurvivesAKillAndAnotherAsksFirst`, one flow, two launches. Every wait is `appears`/`disappears`; "Could not read your data" seen at any step fails it with what could not be read.
  1. `launchApp(["-FreshData"])`: "No Active Program".
  2. "Choose a program" → `program.pillars-hypertrophy` → the bar "Pillars Hypertrophy", and "Week 1" on the page.
  3. "Start program": no alert; Home shows "Week 1 of 6" and "No Active Program" is gone.
  4. `app.terminate()`, `launchApp()` with no flag: "Week 1 of 6" is there.
  5. `home.program` → the bar "Programs" → `program.pillars` → "Start program": the alert "End Pillars Hypertrophy and start Pillars?" → "Start Pillars": Home shows "Week 1 of 11".
- [x] **Step 2:** `make affected` green. Then `make steady ONLY=ApexUITests/StartProgramJourneyTests`: ten in a row, each under 20 s. Note the ten times. If it is over the limit, step 5 becomes a journey of its own launch only if no faster wait fixes it; the limit does not move.
- [x] **Step 3:** `make steady ONLY=ApexUITests/AppJourneyTests RUNS=3`: still green beside a database that now holds runs between launches.
- [x] **Step 4: Commit** `test(ios): the journey starts a program, kills the app and finds it active`.

### Task 8: Docs, evidence, review, merge

- [x] **Step 1:** `AGENTS.md`: the map (`Weekday`, `ProgramPreview/`, the new journey); "Data" (the current run is the one not ended, held by an index; a day a run ended is a date); "Launch flags" (`-FreshData`, and the file a UI test opens); "Where tests go" (a journey that writes starts with `-FreshData`; the two journeys' times; the picture count). `CLAUDE.md`, "Where we are". `docs/roadmap.md`: 1b ticked as this plan, a row 1c for the next.
- [x] **Step 2:** `make ci-checks` green, after a commit (it starts with the drift check). `make unused` is part of it: a symbol only the Mac tests use reads as unused.
- [x] **Step 3:** A Release build once (`xcodebuild build -configuration Release … CODE_SIGNING_ALLOWED=NO`): `-FreshData` and the test file are Debug only by `LaunchOptions`, and the build shows nothing else leans on Debug.
- [x] **Step 4:** One `ios-verifier` agent for the evidence (`make build`, `make fast`, `make gate-tests`); one fresh reviewer agent on the branch against this plan, the hand-off note's "Do now" and `AGENTS.md`. Fix what they find.
- [x] **Step 5:** Push, open the pull request (the images opened, the ten steady times, anything not verified, the defaults). `make -C apex-ios gate` on the pushed head; `checks` green from CI. Both green on the head commit: merge with a merge commit, delete the branch on the remote.
- [x] **Step 6:** Rewrite `docs/superpowers/handoff.md` before the merge, so it rides with the code. Report to the lead with `herdr agent prompt lead`.
