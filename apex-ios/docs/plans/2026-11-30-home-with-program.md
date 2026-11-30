# Home with a program · Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** With a program active, Home shows its own cards: the line under the wordmark that says where the run is, the Today card (a workout day, a rest day, the paused card, or Up next once the run is past its last week), This week, and the Program card. Every day on it comes from the run, never from the program's own weekdays.

**Architecture:** `ProgramsModel` already makes the one read of the run; it now keeps that run on the day of the read (`RunProgress`), and `HomeModel` makes Home's cards from it as plain values (`HomeRun`). The days come from one new function in `ProgramRun`, the run's sessions with the day each lands on, so a pause or a changed week moves Home exactly as it moves the overview. The four cards with a button are one value and one view (`ActionCard`); the rest day, the week strip and the Program card's columns are a view each. A tab's page (large title that scrolls away, small one in the bar) is one design-system piece, `TabPage`, with Home its first user.

**Tech Stack:** SwiftUI, Observation, Swift Testing (Mac tests), XCTest (two new pictures, one journey extended), headless Chrome for `make mocks`. No migration, no new package, framework or import, no network call.

**Spec:** `docs/superpowers/handoff.md` (repo root), "Do now"; `apex-ios/docs/roadmap.md` row 3; `design/export/home-decisions.md` (the Locked table; turns 13b, 13f, 20, 26, 30, 32b, 35a, 36b, 37c); `design/export/APEX README.md` (Large titles, Program actions, Program screens motion, Week circles); the reference build `design/export/app/home.dc.html`, and for the two cards it does not draw, `design/export/Home Explorations.dc.html` (32b the rest day, 13f Up next). Ben's judgements: `design/README.md`, "Decided by Ben" and "Decided on the phone". Rules: `apex-ios/AGENTS.md`.

## Scope: one pull request

Home's cards share one model value and one read, and none is of use alone. Branch `feat/ios-home-with-program`. The last task (the bar when Home is scrolled) stands on nothing else and is the one to split off if it fights.

**Built:** the subheader; Today as a workout day, a rest day, paused, and Up next; This week; the Program card; Home's Resume; the cards' arrival; the small wordmark in the bar.

**Not built, and why:**

| Not there | Why |
|---|---|
| Recovery card | Whoop's figures have no data until segment 16, and the design has no no-data form: the Home Demo draws the card with numbers in every state. The card is left out and the gap filed. No number is faked, no network call added |
| Check-in card, Resume, Evening, Program complete's celebration card | Segment 7: each needs session or run records |
| "6 exercises · about 55 min" under the session's name | No program holds a session's exercises (2e, segment 4) or its length (issue 111, item 7) |
| Starting a workout | Segment 5. Start Workout and Preview session both open the Workout tab, as the demo wires them; that tab is empty until segment 4 |
| A done day (moss) and a missed day (dashed) on This week; the Program card's moss, its part-filled columns and its Adherence · PRs · Sessions row | Nothing records a session until segment 5. The same rule as the overview (`AGENTS.md`, "A program's two screens": what is behind a run is grey by the calendar) |
| A tap on This week or one of its days | Opens Calendar (turn 35a): segment 10 |
| This week and the ended program's card with no program active | "Week shows logged only" (segment 5); the ended card opens the summary (segment 15) |
| Log a workout without a program; Settings | Not designed |
| Start date, est. 1RM entry, a program scheduled but not begun, the Accessories sheet, the failure screen | Ben's mocks to come. Issue 113 is left as it is |

`PushedPage`, `SheetFrame` and the confirmations are not touched. `BlockBars` changes by one move: its private `color(of:)` becomes `WeekBar.Fill.color` in a file of its own, so the Program card's columns draw a week in the same colour the overview's bars do.

## Decisions

1. **A run's sessions with their days: `ProgramRun.sessions(of:)`.** Every session of every week, in order, each with the day the run puts it on or none while a pause leaves it undated. It reads the one list of weeks (`weeks(of:)`), so Home follows pauses and chosen week starts with no arithmetic of its own. Home never reads `Program.sessions`' weekdays.
2. **Today is what the run plans on today's date.** Sessions dated today: a workout day. None, the run not paused and not past its last week: a rest day. Paused: the paused card. Past its last week: Up next.
3. **This week is seven calendar days**, from the latest day on or before today that is the weekday the run's week is listed from (`ProgramRun.week(of:)`'s first: the day last chosen, or the program's until one is). A day is ringed when the run dates a session on it, in whichever of the run's weeks. After a changed week start the week in progress can be longer than seven days, and after a resume a week can last several: the strip is the calendar's week, as Calendar's record will be (README, Week circles: "Home's card is a snapshot of Calendar"), and the rings are the run's.
4. **`ProgramsModel` keeps the run on the day of its read** (`activeProgress: RunProgress?`, in place of its private pair of program and run), so Home's cards and the Programs card are of one day.
5. **Home's Resume is the overview's write**: `ProgramsStorage.resumeRun(on:)` on the day of the tap, then Home reads again. A write that fails is held and said in `failureAlert`, and nothing else changes.
6. **One card with a button.** A workout day, paused, Up next and No Active Program are the same card in the demo (eyebrow, title 20/800, line 13/600, a primary, a secondary under it). One value, `ActionCard`, one view, `ActionCardView`; `NoProgramCard` becomes it.
7. **`HomeTopCard` gains `paused` and `upNext`**, so the top card fades in when a run is paused, resumed or finishes (README, Program screens motion). A workout day turning into a rest day overnight is the same card: the value does not change with the day.
8. **Home's cards rise in on arrival** (turn 30, Locked: 12 pt, 420 ms, 55 ms apart) through `risesIn(order:)`: the header, Today, This week, Program. Once a launch, and in place from the start under `-UITest`. The Program card's columns are in place from the start (Ben, 2026-11-30: bars grow only on a program's own screen).
9. **A tab's page is `TabPage`** (`Screens/DesignSystem/`): the large title in the scroll view, the small one at the bar's centre once the large one has gone under it, the bar's soft edge. README, Large titles: "Every tab has the same layout", so it is built for every tab with the first that needs it. The fade is the Home demo's arithmetic (`stdOp`), in `Core.TabTitleReveal`.

## Defaults taken (each goes in the report under NEEDS BEN)

1. **Recovery is left out** until it has data (above).
2. **Start Workout and Preview session open the Workout tab**, which is empty today.
3. **The today card has no line under the session's name.**
4. **A planned day is ringed whether it is behind or ahead**: nothing says done or missed yet. Today is ringed in blue whether or not a session is planned on it (32b draws a rest day's today ringed).
5. **This week opens on the day the overview's tiles do** (Sunday for his programs, the day he chose after Change schedule).
6. **The Program card is drawn by the calendar**: a week behind is a full column in the overview's grey, the week the run is in a full blue one (the paused grey while paused), a week ahead an empty track. No stats row. A block's name sits under its columns by the true-to-scale rule (no 30 px least width).
7. **The rest day is 32b on today's type scale**: the title is `readout` 24/800 (32b draws 26/800, a size the scale does not have), the eyebrow 11 pt, the footnote 12/500. The footnote names the next session in full ("Tomorrow · Upper Strength · Heavy Pull"; 32b shortens it to "Heavy Pull", which no program's data can do), and reads "Sat, Aug 22 · …" when the next session is not tomorrow; with no session left it and its hairline are left out.
8. **Up next stands alone in Today's place** once the run is past its last week (13f's second card; the celebration card above it is segment 7), and the subheader reads "Pillars · Complete" as 13f draws it. Its title is the card's 20/800 (13f draws 18/800, before the today card's grammar was fixed).
9. **Two sessions on one day** are one today card, the names joined by a comma, as Change schedule's Your week joins them. No program has such a day.
10. **Before the run's first day** (a phone whose date went back; a scheduled program waits for Ben's mock) Home shows the rest day with the first session as its footnote, and the subheader is the program's name alone.
11. **Home's Resume asks nothing**, as the overview's.
12. **Two colours from the demos** the README does not name: the rest day's border (`border-quiet`, #1A1C21) and a planned day's ring (`ring-planned`, #3A3D45). Today's ring is filled with `accent-tint` (10%, the README's tint) where the demo draws 14%. A day's number is 13/600 throughout (the demo draws today's 13/700).
13. **The rest day and Up next have no picture**: the Home Demo has no switch for either, so neither is a designed state. Both have Mac tests, and screenshots in the report.

## Global Constraints

- Every hard rule in `apex-ios/AGENTS.md` holds: tokens only (a measurement with no token is a named private constant citing its design source), no shadows, no accessibility work (an identifier only where a journey needs one), middots in copy and never em dashes, one primary type per file, `package` access between modules, `os.Logger`, `try?` only with a comment, Swift Testing for Mac tests.
- A fact about a run belongs in `ProgramRun` and `RunProgress`, never in a view. A screen model never names `Store`.
- A failure is shown, never passed off as no data; a write that fails is said with `failureAlert` and nothing else changes. Storage is never faked: models are tested on `Store(.inMemory)`, `FailingStorage` only for a write that fails.
- The copy is the demos': "Today · Thursday, Aug 20", "Start Workout", "Preview session", "Rest day", "Nothing planned today", "Tomorrow", "Paused", "Since Thu, Aug 20", "Next: …", "Resume program", "Log a workout without a program", "Up next", "Pick your next program", "Your history and PRs carry over.", "Choose next program", "This week", "Program", "Week 3 of 11", "Paused · Week 3 of 11".
- No lint config, hook config, test tolerance or time limit changes. A journey may take 20 s, a picture test 2 s for each state.
- Only `apex-ios/` and `docs/superpowers/handoff.md` change.
- `home.noProgram`'s reference picture, and every other screen's, must match unchanged.
- Until pull request 128 is merged in from `main`: `pgrep -x xcodebuild` before a simulator run, and wait if one is going. Long runs under `caffeinate -is`.

## Review Focus

1. **A paused run on a later day**: Home must stay on the paused card with no ring after the pause, never a rest day worked out as if the pause ended today. Test in Task 3 (`aPausedRunShowsThePausedCardOnALaterDay`).
2. **A changed week start**: the strip opens on the chosen weekday and the rings sit on the run's dates, not on the program's weekdays. Test in Task 3 (`afterAChangedWeekTheStripFollowsTheRun`).
3. **A run started mid-week** (issue 113, left open): the strip still opens on the program's day and rings the days the run dates. Test in Task 3 (`aRunStartedMidWeekIsRingedOnItsOwnDays`).
4. **The run's last days and after**: a rest day with no session left has no footnote; the day after the last week Home shows Up next, not a rest day for ever. Tests in Task 3 (`theLastRestDayHasNoFootnote`, `pastItsLastWeekHomeShowsUpNext`).
5. **A Resume that fails, and a read that fails after one**: the failure is held with its title, the paused card stays; a failed read still shows `.failed`, never "No Active Program". Tests in Task 3 (`aResumeThatFailsIsHeldAndNothingChanges`) and the existing `HomeModelTests` failing-read test, which must pass unchanged.

---

## Tasks

### Task 1: The paused mock

**Files:** Modify `design/states.json`; create `design/mocks/home.paused.png`.

- [x] Add `{ "name": "home.paused", "page": "design/export/app/home.dc.html", "clicks": ["Paused"] }` after `home.noProgram`. `make mocks STATE=home.paused`, open the image, `git add` it, render three more times and check `git status` shows it unchanged each time.
- [x] Commit.

### Task 2: A run's sessions with their days (`Training`, `ScreenModels/Program`)

**Files:** Modify `Sources/Training/ProgramRun.swift`, `Sources/ScreenModels/Program/RunProgress.swift`; tests in `Tests/TrainingTests/ProgramRunTests.swift` (or a new `RunSessionsTests.swift` if the struct is near SwiftLint's 250 lines), `Tests/ScreenModelsTests/RunProgressTests.swift`.

**Produces:**
- `public func sessions(of program: Program) -> [ScheduledSession]` on `ProgramRun`: every week's sessions in order. `leftOff(of:)` reads it.
- `package var isFinished: Bool` on `RunProgress`: past the run's last week (`week == nil` on or after the first day). `fill(ofWeek:)` reads it.

- [x] Tests first: a run of sample-like Pillars from Monday 2026-08-03 lists 55 sessions, the first on 2026-08-03 and the last on 2026-10-17; paused on 2026-08-20 and not resumed, every session from that day on has no day and the ones before keep theirs; with Wednesday chosen on 2026-08-20, week 4's first session is dated 2026-08-26, the day week 4 opens (the run's own arithmetic, read through the new function). `isFinished` is false in week 3, false before the first day, true on the day after the run's last, false for a run paused in its last week on any later day.
- [x] Implement, `make fast`, commit.

### Task 3: Home's cards as values (`ScreenModels`)

**Files:**
- Create `Sources/ScreenModels/Home/ActionCard.swift`, `RestDayCard.swift`, `TodayCard.swift`, `WeekStripDay.swift`, `HomeRun.swift`.
- Modify `Home/HomeProgram.swift`, `Home/HomeTopCard.swift`, `Home/HomeModel.swift`, `Programs/ProgramsModel.swift`, `AppModel.swift`, `DayNames.swift`.
- Tests: create `Tests/ScreenModelsTests/HomeRunTests.swift`, `HomeResumeTests.swift`; modify `HomeModelTests.swift`, `HomeTopCardTests.swift`, `AppModelTests.swift`, `PausedProgramTests.swift` where they compare `.active(card)`.

**Interfaces (all `public nonisolated`, `Equatable`, `Sendable` values unless said):**

```swift
struct ActionCard { let eyebrow: String?; let title: String; let line: String?; let primary: String; let secondary: String? }
extension ActionCard { static func noProgram(eyebrow: String?) -> Self }   // "No Active Program", the line, the two buttons

struct RestDayCard {
    struct Next: Equatable, Sendable { let label: String; let name: String }   // "Tomorrow" / "Sat, Aug 22"
    let eyebrow: String          // "Wednesday, Aug 19"
    let title = "Rest day"; let line = "Nothing planned today"
    let next: Next?
}

enum TodayCard { case workout(ActionCard), rest(RestDayCard), paused(ActionCard), upNext(ActionCard) }

struct WeekStripDay {
    enum Mark: Sendable { case today, planned, none }
    let letter: String           // "T"
    let number: String           // "20"
    let mark: Mark
}

struct HomeRun {
    let programID: Program.ID
    let subheader: String        // "Pillars · Week 3 of 11 · Hypertrophy"
    let today: TodayCard
    let week: [WeekStripDay]     // seven
    let card: ProgramCard        // the Program card: its tag and its blocks
    init(card: ProgramCard, progress: RunProgress)   // package
}

enum HomeProgram { case active(HomeRun); case none(eyebrow: String?) }
enum HomeTopCard { case noProgram, program(Program.ID), paused(Program.ID), upNext(Program.ID), failed }
```

`HomeModel` gains `public func primary(of: TodayCard)` and `secondary(of: TodayCard)` (after the review: the plan first gave it `resume()` and `openWorkout()`, wired in the view), `public var failure: StorageFailure?`, `public private(set) var failureTitle: String`, and `var showWorkout: () -> Void` (package, set by `AppModel.init` to select the Workout tab). `ProgramsModel` gains `var activeProgress: RunProgress?` (set by the read, replacing the private `active` pair) and `func resume() -> (title: String, failure: StorageFailure)?`. `Day` gains `weekdayNameMonthAndDay` ("Thursday, Aug 20") and `dayOfMonth` ("20").

**Wording:** the subheader joins with " · ": the program's name; "Week N of M" while the run is in a week; then "Paused" while paused, else "Complete" past the last week, else the block's name unless the program has one block. The workout card: eyebrow "Today · " + `weekdayNameMonthAndDay`, title the sessions' names joined by ", ", no line, "Start Workout", "Preview session". The paused card is `PausedCard(progress)`'s eyebrow, title, line and button, with "Log a workout without a program" under it. Up next: the copy above, no secondary. The rest day's `next` is the first session dated after today: "Tomorrow" when that is the next day, else `weekdayMonthAndDay`.

- [x] **Tests first** (`HomeRunTests`, on `ProgramsModel.samples`-like stores built in the test with `Store(.inMemory)` and `Program.samples`, today Thursday 2026-08-20, Pillars from Monday 2026-08-03 unless said):
  - `aWorkoutDayNamesTodaysSession`: `today == .workout(ActionCard(eyebrow: "Today · Thursday, Aug 20", title: "Upper Strength · Heavy Pull", line: nil, primary: "Start Workout", secondary: "Preview session"))`; subheader "Pillars · Week 3 of 11 · Hypertrophy".
  - `theWeekIsTheCalendarsFromTheProgramsDay`: letters `S M T W T F S`, numbers 16…22, marks `none, planned, planned, none, today, planned, planned`.
  - `aRestDaySaysWhatComesTomorrow`: on Wednesday 2026-08-19, `.rest` with eyebrow "Wednesday, Aug 19" and `next == Next(label: "Tomorrow", name: "Upper Strength · Heavy Pull")`; the strip's 19 is `today`. On Sunday 2026-08-16 the label is "Tomorrow" for Monday's; with a program whose next session is two days on, "Fri, Aug 21".
  - `aPausedRunShowsThePausedCardOnALaterDay`: paused 2026-08-20, read on 2026-08-27: `.paused(ActionCard(eyebrow: "Paused", title: "Since Thu, Aug 20", line: "Next: Upper Strength · Heavy Pull", primary: "Resume program", secondary: "Log a workout without a program"))`, subheader "Pillars · Week 3 of 11 · Paused", every mark of the strip `none` but today's, and the card's tag "Paused · Week 3 of 11". Read on the 20th itself: 17 and 18 `planned`, 21 and 22 `none`.
  - `afterAChangedWeekTheStripFollowsTheRun`: Wednesday chosen on 2026-08-20, read on Thursday 2026-08-27: the strip opens on Wednesday the 26th, and its marks are the days `run.sessions(of:)` dates in those seven, compared against that function, with at least one differing from the program's own weekdays (asserted).
  - `aRunStartedMidWeekIsRingedOnItsOwnDays`: started Wednesday 2026-08-05, read that day: the strip opens Sunday the 2nd, nothing before the 5th is `planned`.
  - `theLastRestDayHasNoFootnote`: on the run's last day when it holds no session (2026-10-18), `.rest` with `next == nil`. `pastItsLastWeekHomeShowsUpNext`: on 2026-10-19, `.upNext(ActionCard(eyebrow: "Up next", title: "Pick your next program", line: "Your history and PRs carry over.", primary: "Choose next program", secondary: nil))`, subheader "Pillars · Complete".
  - `beforeItsFirstDayHomeRestsUntilTheFirstSession`: read on 2026-08-01: `.rest`, `next == Next(label: "Mon, Aug 3", …)`, subheader "Pillars".
  - `aOneBlockProgramNamesNoBlock`: Rebuild's subheader is "Rebuild · Week 1 of 4".
- [x] **Tests first** (`HomeTopCardTests`, `HomeResumeTests`, `AppModelTests`): the top card is `.paused("pillars")` while paused, `.upNext("pillars")` past the last week, `.program("pillars")` on a workout day and on a rest day alike. `resume()` on a paused Home leaves `program`'s today card `.workout` or `.rest` and `topCard == .program`; `aResumeThatFailsIsHeldAndNothingChanges` (`FailingStorage`): `failure != nil`, `failureTitle == "Could not resume Pillars"`, the card still `.paused`. `openWorkout()` on `AppModel(home:)`'s home sets `selectedTab == .workout`. The Up next card's button is Home's `openPrograms()` (asserted by path).
- [x] Implement; fix the existing tests that build `.active(card)`. `make fast`, commit.

### Task 4: Tokens

**Files:** Modify `design/tokens.json`, `design/README.md` (the list of values taken from the demos); `make generate`.

- [x] `color.border-quiet` `#1A1C21` (Home Explorations 32b, the rest day's border), `color.ring-planned` `#3A3D45` (home.dc.html, `futBd`), `size.wordmark-small` 17 (README, Large titles: "then 17px centered on the gear's row"). `make generate`; the generated file is committed with them.

### Task 5: Home's cards as views (`Screens`)

**Files:**
- Create `Screens/DesignSystem/ActionCardView.swift` (from `Screens/Home/NoProgramCard.swift`, which goes), `Screens/DesignSystem/WeekBarColor.swift`, `Screens/DesignSystem/BlockColumns.swift`, `Screens/Home/RestDayCardView.swift`, `Screens/Home/ThisWeekCard.swift`, `Screens/Home/HomeProgramCard.swift`.
- Modify `Screens/DesignSystem/BlockBars.swift` (reads `fill.color`; nothing else), `Screens/Home/HomeScreen.swift`.

**Interfaces:**
- `ActionCardView(card: ActionCard, primary: () -> Void, secondary: () -> Void = {})`: the gaps are `NoProgramCard`'s (6, 4, 16, 6, and the secondary 8 into the foot); with no secondary the card ends at its own padding.
- `extension WeekBar.Fill { var color: Color }` (the five cases `BlockBars` has today).
- `BlockColumns(blocks: [ProgramCard.Block])`: a column per week, 44 pt tall (a deload 22), 4 apart, blocks 8 apart, radius 3, on the bottom line; a hairline 8 under each block's columns as wide as the block, its name 6 under that (home.dc.html, option 24a). Widths and the names' places from `Core.BarGroups`. A program of one block shows no name; five or more blocks' names in a row below is not built (no program has five: say so in the file).
- `RestDayCardView(card: RestDayCard)`: flat `card-base`, a 1 pt `border-quiet` edge, padding 22 by 16, centred; eyebrow, title (`readout`) 8 under, line (`value`, `text-secondary`) 6 under, a hairline in `border-quiet` 16 under and 12 above the footnote (`helper`; the label `text-muted`, the name `text-secondary`).
- `ThisWeekCard(days: [WeekStripDay])`: eyebrow "This week"; 12 under it seven columns 4 apart: the letter (11/700, `text-muted`; today's `text`), 6 under it a 32 pt circle with the number (`value`): today a 2 pt `accent` ring over `accent-tint`, number `text`; planned a 1.5 pt `ring-planned` ring, number `text-secondary`; none bare, number `text-muted`. The card's foot is 16 (2 more than a card's padding).
- `HomeProgramCard(card: ProgramCard)`: "Program" eyebrow, the tag at its right as plain text (`metric-label` 11/600, `text-muted`), 14 under it `BlockColumns`. A card's own padding (14 by 16, where the demo draws 16 all round: issue 95's default).
- `HomeScreen`: header (wordmark, and 2 under it the subheader in `value`, `text-secondary`), then Today (`fadesIn(on: model.topCard)`), This week, Program (a `cardPress` button with the identifier `home.program`, opening the overview), each `risesIn(order:)` 0 to 3; `.failureAlert(model.failureTitle, failure: $model.failure)`. One identifier, `home.today`, on the Today card: Home's Resume program is found by its words, which nothing else on Home has.

- [x] Build each view, `make build`, `make lint`. Run `make run STATE=home.noProgram` is unchanged by eye; pictures come in Task 7. Commit.

### Task 6: A tab's page, and the small wordmark (`Core`, `Screens/DesignSystem`)

**Files:** Create `Sources/Core/TabTitleReveal.swift`, `Tests/CoreTests/TabTitleRevealTests.swift`, `Screens/DesignSystem/TabPage.swift`; modify `Screens/DesignSystem/Wordmark.swift` (a size: the large one by default, `Tokens.Size.wordmarkSmall` in the bar), `Screens/Home/HomeScreen.swift`.

**Interfaces:**
- `public struct TabTitleReveal { public let small: Double; public init(scrolled: Double, titleHeight: Double) }`: `small` is `(scrolled - titleHeight + 8) / 16` held between 0 and 1 (home.dc.html, `stdOp`, where `full` is the wordmark row's 52).
- `TabPage<Large: View, Small: View, Content: View>(large:small:content:)`: a scroll view holding `large` then `content` with the card gap between and the screen's side padding; `small` at the bar's `.principal` with that opacity; `.scrollEdgeEffectStyle(.soft, for: .top)`; the large title's height measured with `onGeometryChange`.

- [x] Tests first: at rest `small == 0`; scrolled 44 of a 52 row, 0; 52, 0.5; 60 and beyond, 1; pulled down (negative), 0.
- [x] Implement; Home uses it. `home.noProgram`'s picture must still match (`make affected`). If the bar's glass or the soft edge changes that picture at rest, stop and report rather than record it again.
- [x] Commit.

### Task 7: The designed states and their pictures

**Files:** Modify `Sources/TestSupport/DesignedState.swift`, `Tests/TestSupportTests/DesignedStateTests.swift`; new references under `SnapshotTests/__Snapshots__/HomePictureTests/`.

- [x] `homeWorkoutDay = "home.workoutDay"` (Pillars from 2026-08-03, read on the mock's Thursday) and `homePaused = "home.paused"` (paused that day). Tests: each state's `home.program` is `.active` with the today card of Task 3's first and fourth tests.
- [x] `xcrun simctl shutdown` this checkout's simulator, `make snapshots-record ONLY=ApexSnapshotTests/HomePictureTests`, `make retest` the class, `make compare STATE=home.workoutDay` and `STATE=home.paused` and `STATE=home.noProgram`, and open all three. Commit, naming the two new references.
- [x] The two states with no mock: a scratch `DesignedState` case each (never committed), `make run STATE=`, a screenshot, opened; the images go in the report.

### Task 8: The journeys

**Files:** Modify `UITests/StartProgramJourneyTests.swift`, `UITests/PauseProgramJourneyTests.swift`; `AGENTS.md`, "Where tests go".

No new journey and no new launch. What a journey can hold on any day of the week (a Saturday is a rest day in Ben's programs, so nothing here asserts a session's name or Start Workout):

- [x] `StartProgramJourneyTests`, after Start and again after the kill: Home shows `home.today`, "This week" and a subheader that begins "Pillars · Week 1 of 11".
- [x] `PauseProgramJourneyTests`: after the kill, Home shows the paused card ("Since …" and `home.resume`); the journey's last resume is Home's button, and Home then shows `home.today` without `home.resume`. The menu's Resume program, which that step walked, is proved by `ProgramOverviewPauseTests` (both ways of resuming end in one function); say so in the journey's comment.
- [x] `make steady ONLY=ApexUITests/PauseProgramJourneyTests` and the same for the start journey: ten in a row each, the times in the pull request. Neither may be slower than before by more than a second; if the pause journey is, its first resume and second pause move to the Mac (the hand-off note's order).
- [x] Commit.

### Task 9: The docs

- [x] `AGENTS.md`: the map (Home's files, `TabPage`, `BlockColumns`, `ActionCardView`), "A program's two screens" (Home lists a run's days from `ProgramRun.sessions(of:)`), "Pushed screens and motion" (`HomeTopCard`'s cases; Home's arrival), "Where tests go" (the journeys' new steps and times). `CLAUDE.md`, "Where we are". `docs/roadmap.md`: tick 3. `design/README.md`: the tokens.
- [x] `docs/superpowers/handoff.md`, rewritten: where things stand, what segment 4 should know, the numbers, what was not verified.

### Task 10: Verify, review, merge

- [ ] `make lint`, `make fast`, `make build`, `make affected`, `make unused`; one `ios-verifier` agent for the evidence; one fresh reviewer agent with the Review Focus above.
- [ ] Push, open the pull request (NEEDS BEN, VERIFY ON DEVICE, the images opened, what was not verified), `make gate`, CI `checks`. Merge when both are green on the head commit and the review has passed; delete the branch.
- [ ] On the merged code: `make compare` for every Home state, the images copied to a folder that outlives the worktree. Report to the lead.

## What did not go as planned

- **The bar kept a row for the system's large title** once `TabPage` put the small wordmark at its centre: every Home picture started 52 pt lower. The plan said to stop and report if the picture at rest changed; the cause was the title's display mode, not the glass or the soft edge, and setting the bar inline put the three pictures back byte for byte, so it was fixed and not reported as a blocker.
- **The journeys carry no identifier for Home's Resume.** The plan gave the paused card's button `home.resume`; "Resume program" is the only such text on Home, so the journey finds it by its words.
- **The Program card keeps a card's own padding** (14 by 16), not the demo's 16 all round: issue 95's default for every card.
- **The pause journey lost a step it had.** After the kill it resumes on Home and no longer opens the overview, so the overview's card button is not walked; its first resume became the menu's so that the menu stays walked.
- **From the review** (the hand-off note has the list): Home arrives as one `Arrives`; `TabPage` reads the page again at rest and keeps room under its last card; the Today card's buttons are the model's; four rows of the test map.
- **Not taken from the review:** the two places a run's write is worded and caught; the strip re-windowing on the day of a Change schedule (default 5, with Ben).
