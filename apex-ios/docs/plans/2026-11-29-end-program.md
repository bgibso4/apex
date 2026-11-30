# End program · Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** The overview's ••• gains End program: Apple's confirmation dialog, the run's last day written, and Home's "No Active Program" naming what ended, read from the database.

**Architecture:** Ending is one write on the table that is already there (`program_run.ended_on`), behind `ProgramsStorage`. A second read gives the run that ended last, and `ProgramsModel`'s one read carries it to Home, so `HomeModel.lastEnded` is no longer handed in. `ProgramOverviewModel` asks, writes and reports; `HomeModel.refresh()` already takes an overview off the path when its run is no longer the app's, and that is what leaves the overview for Home.

**Tech Stack:** SwiftUI (`confirmationDialog`, `alert`, `phaseAnimator`), Observation, GRDB inside `Store`, Swift Testing (Mac tests), XCTest (one new journey). No new package, framework or migration.

**Spec:** `docs/superpowers/handoff.md` (repo root), "Do now" › 2b; `apex-ios/docs/roadmap.md` row 2b; `design/export/APEX README.md`, Program actions and Program screens motion; `design/export/overview-decisions.md` turns 14 and 15; `design/export/motion-decisions.md` turn 5 (p1, p3); `design/export/home-decisions.md` 13d. Rules: `apex-ios/AGENTS.md` ("Data", "A program's two screens", "Where tests go").

## Global Constraints

- Every hard rule in `apex-ios/AGENTS.md` holds: tokens only, no shadows, no accessibility work (an identifier only where a journey needs one), middots in copy and never em dashes, one primary type per file, `package` access between modules, `os.Logger`, `try?` only with a comment, Swift Testing for Mac tests.
- Only `Sources/Store/` writes SQL or imports GRDB; every value goes into SQL through `Stored` or `Day.iso`; a change writes `updated_at = MAX(?, created_at)`.
- A failure is shown, never passed off as no data: a read holds `Loaded`, and a write that fails is said on the screen.
- Storage is never faked: models are tested on `Store(.inMemory)`; `FailingStorage` only for a read or write that fails.
- The dialog's copy is the README's, character for character: title "End program?", message "You’re in week 3 of 11. Your workouts stay in History." (typographic apostrophe), a red "End Program", "Cancel". The menu item is "End program".
- Apple's own dialog, menu and alert, never drawn ones.
- No lint config, hook config, test tolerance or time limit changes. A journey may take 20 s.
- Not built, each waiting on Ben's mock or a later segment: the Program summary End lands on (segment 15), the ended program's card at Home's foot (segment 15), choosing a start date, entering an est. 1RM, a program scheduled but not begun, the Accessories sheet, the failure screen. Issue 113 is not touched. 2c and 2d are not started.
- Only `apex-ios/` and `docs/superpowers/handoff.md` change.
- `home.noProgram`'s reference picture must match unchanged: the state now reads what ended from its own store.

## Decisions (data, the worker's by `AGENTS.md`, "Data")

1. **No migration.** `ended_on` has been there since `v2`.
2. **A run never ends before its first day.** Both statements that end a run write `ended_on = MAX(?, started_on)`: a phone whose date went back (the date line, a clock set back) ends the run on its first day. The day End was tapped is the run's last day, so a run started and ended on one day has both dates equal. It is held by the write, in the one SQL fragment both statements share, and not by a `CHECK`: a check on an existing table is a rebuild of the table, and the store is the only writer. The first second writer of `ended_on` (bringing the old records over, segment 11) is when the check earns its rebuild. The read of 2b does not read `started_on` beside `ended_on`, so a row an earlier build wrote the other way round cannot reach a screen.
3. **Ending with no run to end changes nothing and is not an error.** The write is the same whoever asks twice.
4. **The run that ended last** is by `ended_on`, then `created_at`, then `id`, newest first. A clock is not an order; this only names a program on Home, which "Data" allows.

## Defaults taken (each goes in the report under NEEDS BEN)

1. **End lands on Home, with "No Active Program".** The design lands on the Program summary of the part done (18b), which is segment 15. The overview is left as any screen is left: it goes, and Home is under it.
2. **Home's foot has no ended program's card** (19a). It is the summary's card and opens the summary: segment 15.
3. **Outside the run's weeks the dialog's message is "Your workouts stay in History." alone.** A run before its first day or past its last week has no week to name. Neither state can be reached in the real app today except by a date that moved.
4. **The menu's End program is drawn as the demo draws it,** in the menu's own colour, not red. Red is the dialog's button.
5. **A write that fails is said in the system's alert,** "Could not end Pillars" with the reason, as a Start that fails is. The run stays the app's.
6. **Home names what ended only when this build has that program.** A last ended run of a program this build lacks leaves the line out and is logged: it is a line of context, and a failure there would take Home away for a program Ben is no longer on.
7. **The dialog is Apple's, as iOS 27 draws it:** a bubble growing out of •••, with the title, the message and the red End Program, and no Cancel button; a tap outside cancels. The demo draws a sheet rising from the bottom with Cancel under the red button (17a).
8. **Home's top card fades in (240 ms) whenever the program's state changes,** as the README says, and that is also when a program is started. After End the change happens as the overview leaves, so the fade plays under the pop.
9. **"Your workouts stay in History"** is said before the app has a History or a workout: it is the mock's sentence.

## Review Focus

1. **End tapped on another day than the overview was opened.** Expected: the run ends on the day of the tap. Task 3.
2. **The write fails.** Expected: the alert says so, the overview stays, Home still shows the program. Task 3.
3. **End with Programs pushed over the overview, or after a read that fails.** Expected: Home's path is empty either way, and Home says what the read found. Task 3.
4. **A phone whose date went back ends a run "before" it started.** Expected: the run ends on its first day. Task 1.
5. **The same program started again after it ended.** Expected: week 1, and the earlier run still ended. Tasks 1 and 3.

---

### Task 0: The numbers before

- [x] `make setup`; `make fast` once and `make gate-tests` three times on main's code (f8c7ce8), `uptime` beside each. Record under "What changed against this plan while it was built".

### Task 1: The store ends a run and reads the one that ended last

**Files:** create `Sources/Training/EndedRun.swift`; modify `Sources/Training/ProgramsStorage.swift`, `Sources/Store/Store+ProgramRuns.swift`, `Tests/ScreenModelsTests/FailingStorage.swift`; tests in `Tests/StoreTests/StoreTests.swift`.

**Produces:**
- `public struct EndedRun: Equatable, Sendable { public let programID: Program.ID; public let endedOn: Day; public init(programID:endedOn:) }`.
- `ProgramsStorage.endRun(on day: Day) throws` and `ProgramsStorage.lastEndedRun() throws -> EndedRun?`.
- `Store` implements both. `startRun` and `endRun` end a run through one private function, so decision 2 has one home.
- `FailingStorage` forwards both: `endRun` fails with `failsWrites`, `lastEndedRun` with `failsReads`.

- [x] Tests first (`StoreTests`): `endingTheRunLeavesNoneCurrent` (ended_on is the day, `updated_at` the clock's second instant, `currentRun()` nil); `theRunThatEndedLastIsRead` (`EndedRun("pillars", 2026-08-20)`); `aNewStoreHasNoEndedRun`; `aRunTheAppIsOnHasNotEnded` (started, not ended: nil); `theRunThatEndedLastIsByItsLastDayThenByItsMaking` (three runs written so that insertion order, `created_at` order and `ended_on` order all differ, and two share an `ended_on`: fails with the `ORDER BY` deleted and with either tie-break dropped); `aRunNeverEndsBeforeItsFirstDay` for `endRun` and for `startRun` (Review Focus 4); `endingWithNoRunChangesNothing`; `aProgramCanBeStartedAgainAfterItEnded` (the index allows it; Review Focus 5); `anEndedDayThatIsNotADayIsReported` (`StoreError.notADay`).
- [x] Run `make fast`: the new tests fail to compile, which is the red.
- [x] Implement. `make fast` green. Break decision 2 and decision 4 once each on purpose and see the named test fail.
- [x] Commit.

### Task 2: Home reads what ended from storage

**Files:** modify `Sources/ScreenModels/Programs/ProgramsModel.swift`, `Sources/ScreenModels/Home/HomeModel.swift`, `Sources/ScreenModels/Home/EndedProgram.swift`, `Sources/TestSupport/Fixtures.swift`, `Sources/TestSupport/DesignedState.swift`, `App/ApexApp.swift`; tests in `ProgramsModelTests`, `HomeModelTests`, `AppModelTests`, `DesignedStateTests`.

**Produces:**
- `EndedProgram { name: String; endedOn: Day }`, internal to `ScreenModels`.
- `ProgramsModel.lastEnded: EndedProgram?` (internal, `private(set)`): from the same `refresh()`, read only when no run is current; nil when none has ended, when the read failed, and for a program this build lacks (logged).
- `HomeModel.init(programs:path:)`: `lastEnded` and `calendar` go. The eyebrow is `"\(name) ended \(endedOn.monthAndDay)"`.
- `ProgramsModel.samples(run:endedOn:maxes:today:)`: the fixture store ends the run when `endedOn` is given. `home.noProgram` is Pillars from 2026-08-03 ended on 2026-08-20.

- [x] Tests first: `HomeModelTests.withNoRunHomeSaysNoProgramAndWhichEnded` on the store (start, end, "Pillars ended Aug 20"); `thereIsNoEyebrowWhenNoProgramHasEnded`; `aLastEndedRunOfAProgramThisBuildLacksLeavesTheLineOut`; `aReadOfWhatEndedThatFailsIsAFailure` (`FailingStorage` that fails only `lastEndedRun`: add `failsEndedRead`); `whileAProgramIsActiveNothingIsSaidOfWhatEnded` is implied by the type, so no test. `theDayAProgramEndedIsTheCalendarsNotGMTs` goes: the day is stored as the day it was, and `Day`'s own tests hold a day still across zones.
- [x] Implement; `make fast`; `make build`. Commit.

### Task 3: The overview ends its program

**Files:** create `Sources/ScreenModels/ProgramOverview/EndQuestion.swift`; modify `ProgramOverviewModel.swift`, `Programs/ProgramsModel.swift` (`overview(browse:ended:)`), `Home/HomeModel.swift`; tests in `ProgramOverviewModelTests`, `HomeModelTests`, new `EndQuestionTests`.

**Produces:**
- `EndQuestion: Equatable, Sendable { title, message, confirm }`, `init(_ progress: RunProgress)`.
- `ProgramOverviewModel`: `public var endQuestion: EndQuestion?`, `public var failure: StorageFailure?`, `public let failureTitle: String` ("Could not end Pillars"), `public func askToEnd()`, `public func confirmEnd()`. `init` gains `ended: @escaping () -> Void`, called once the run has been ended.
- `HomeModel.openOverview()` passes `ended: { [weak self] in self?.refresh() }`.

- [x] Tests first. `EndQuestionTests`: week 3 of 11 gives the README's three strings; the day before the run and the day after it give the message of default 3. `ProgramOverviewModelTests`: `askToEnd` holds the question and writes nothing; `confirmEnd` ends the run on today's day when today has moved since the overview was made (Review Focus 1), clears the question and calls `ended` once; with `failsWrites` the failure is held, `ended` is not called and the run is still current (Review Focus 2). `HomeModelTests`: End from the overview empties the path and Home reads `.none(eyebrow: "Pillars ended Aug 20")`; the same with Programs pushed over the overview; with reads failing after the end the path is empty and Home shows the failure (Review Focus 3); starting Pillars again from Programs gives "Week 1 of 11" (Review Focus 5).
- [x] Implement; `make fast`. Break "the day of the tap" and "ended is not called when the write fails" once each and see the tests fail. Commit.

### Task 4: The screen, and Home's fade

**Files:** create `Sources/Screens/DesignSystem/FadeIn.swift`, `Sources/Screens/DesignSystem/FailureAlert.swift`, `Sources/ScreenModels/Home/HomeTopCard.swift`; modify `Screens/ProgramOverview/ProgramOverviewScreen.swift`, `Screens/ProgramPreview/ProgramPreviewScreen.swift`, `Screens/Home/HomeScreen.swift`, `ScreenModels/Home/HomeModel.swift`; tests in `HomeModelTests`.

**Produces:**
- `HomeTopCard: Hashable { case noProgram, program(Program.ID), failed }` and `HomeModel.topCard`: which card is on top. It changes when the program's state does, never with the day.
- `View.fadesIn(on trigger: some Equatable)`: clear at once, then in with `Tokens.Motion.contentSwap` (APEX README, Program screens motion, p3). A phase animator, as `slidesIn` is: what it replaces is gone at once.
- `View.failureAlert(_ title: String, failure: Binding<StorageFailure?>)`: the preview's own alert, moved, now with two users.
- The menu: End program, a divider, Browse programs. `.confirmationDialog` with `titleVisibility: .visible`, the red button `role: .destructive`.

- [x] Tests first: `topCard` is `.noProgram` with no run, `.program("pillars")` with one, the same on another day, `.noProgram` after End, `.failed` on a failed read.
- [x] Implement. `make build`, `make lint`, `make fast`.
- [x] Look at it: a scratch UI test (never committed) that starts Pillars, opens the menu, opens the dialog and ends, with a screenshot at each. Open each image. Then `make affected`: every picture matches unchanged.
- [x] Commit.

### Task 5: The journey

**Files:** create `UITests/EndProgramJourneyTests.swift`; modify `scripts/test-map.txt`.

- [x] `EndProgramJourneyTests.testAProgramIsEndedHomeSaysSoAndItStaysEndedAfterAKill`: `launchApp(["-FreshData"])`; "No Active Program", and no text beginning "Pillars ended"; Choose a program, `program.pillars`, Start program; `home.program`; the overview "Pillars"; More, "End program"; the dialog's message "You’re in week 1 of 11. Your workouts stay in History."; "End Program"; Home: "No Active Program" and a text beginning "Pillars ended "; the overview's bar gone; `terminate()`, `launchApp()`; both still there.
- [x] `test-map.txt`: the class on every row that names `ProgramOverviewJourneyTests`.
- [x] `make steady ONLY=ApexUITests/EndProgramJourneyTests`: ten in a row, the times recorded below and in the pull request. A launch that stalls on a quiet Mac, not the first after a build: read the result bundle (hand-off note) and report, never re-run past it.
- [x] Commit.

### Task 6: Docs, evidence, review, merge

- [x] `AGENTS.md`: the map (the journeys), "Data" (how a run ends, and the run that ended last), "Where tests go" (four journeys), "Keeping it fast" (the numbers). `CLAUDE.md` "Where we are". The roadmap's row 2b ticked. This plan's last section.
- [x] One `ios-verifier` for the evidence (`make build`, `make fast`, `make lint`, `make gate-tests`, `make ci-checks`), one fresh reviewer agent; take what holds.
- [x] Push, open the pull request, `make gate`, CI `checks`; merge on both green on the head commit; delete the branch; rewrite the hand-off note; report to the lead.

## What changed against this plan while it was built

**The numbers before** (Task 0), Ben's Mac, 2026-11-29, main's code at f8c7ce8 in this worktree, nothing else running. `make fast`: passed, 21.0 s wall, the first in this checkout so it built everything (`uptime` 2.3 before). `make gate-tests` three times, 13 passed each: 54.0 s of test time (the first run of a new simulator: build 16 s, boot 27 s; `uptime` 3.1 before), then 43.0 s and 42.3 s (`uptime` 230 and 93 before, the runs' own load). In the third: the start journey 13.4 s, the overview's and the first journey 9.7 s each, the two four-state picture classes 3.7 s each.

- **The dialog sits on the menu's button, not on the page.** iOS 27 draws a confirmation dialog on an iPhone as a bubble pointing at the view it is attached to. On the page its arrow pointed at the top card; on the toolbar's `Menu` it grows out of •••. It draws no Cancel, so none is declared: the system's own dismissal (a tap outside) is the cancel. Default 7 says what Ben should see.
- **The run-ending tests are in `EndedRunTests.swift`, and Home's end-program tests in `HomeEndProgramTests.swift`.** The plan put them in `StoreTests` and `HomeModelTests`, which SwiftLint's 250-line type body then refused. Each new file repeats two or three small private helpers.
- **One test was wrong before any code was:** `endingWithNoRunChangesNothing` gave its clock three instants for four writes. Every write reads the clock, one that changes no row included. The test changed; the code did not.
- **The top card's fade has a model value of its own,** `HomeModel.topCard` (`HomeTopCard`), as the plan said, and the alert of a failed write became `failureAlert` with the preview's Start as its second user.
- **Tests were written before the code of each task, and first run with it.** A new function's test cannot fail before the function exists except by not compiling, and that was the red seen each time. Afterwards nine rules were broken on purpose, one at a time, and the Mac tests failed each time: the clamp to the run's first day (two tests); the `ORDER BY` of the run that ended last, then each of its two tie-breaks; a swallowed failure of the read of what ended; the end written on the day the overview was shown; `ended` called after a write that failed; the question asked on the day the overview was shown; what ended read while a program is active.
- **The journey passed on its first run, and ten in a row:** 12.0, 11.9, 12.0, 12.0, 12.0, 12.0, 12.1, 11.9, 12.0, 12.0 s (`uptime` 2.3 before, 2.8 after). No launch stalled.

**The evidence** (the `ios-verifier` agent, at 938a3b3, before the review's changes; `uptime` 2.5 to 5.2 before each run): `make build` succeeded; `make fast` 293 passing lines; `make lint` clean; `make gate-tests` three times, 14 passed each, 54.8, 54.7 and 54.8 s of test time (the start journey 13.5 s, the end journey 12.7 to 12.8 s, the first journey 9.7 s, the overview's 9.6 s, the preview's pictures 3.7 s; no journey moved by more than 0.1 s between runs); `make ci-checks` green in 77 s, Periphery included ("No unused code detected"). After the review's changes: `make fast` 293 passing lines (one test added, one removed), and the gate's own run on the head commit, which the pull request carries.

**The review** (a fresh agent, reading only). Nothing Critical. One Important, taken:

- **Nothing showed that the alert of an end that fails appears after the dialog.** The dialog is on the toolbar's menu and the alert on the page, and the failure is set from the dialog's own button, while the bubble closes. Proved by a scratch run, never committed, with the store's `endRun` made to throw: the alert "Could not end Pillars" came up with the reason, OK closed it, the overview stayed, a second try said it again, and Home still showed the program. Seen with the app's animations off, as every journey runs, and once more with them left on. One screenshot was opened.

Also taken: the Cancel button the system never draws is no longer declared, and the comment beside the dialog says what happens; `AGENTS.md` now names the one exception to "a run of a program this build lacks is a failure" (the run that ended last), says what the fade is keyed by and that a paused Home needs a case there, and gives the gate's time with 14 tests; a test for "what ended is read only while no program is active", which fails when the read is made always; `whatEndedIsStillNamedOnALaterDay` removed, since nothing it asserts reads the day; the journeys' `failure(in:_:)`, copied a third time, is one function in `UITests/Support/Failure.swift`. Not taken:

- **`lastEnded = nil` at the top of `ProgramsModel.refresh()` has no visible effect:** success overwrites it and a failure hides the line. It keeps the value true to its comment after a read that failed.
- **The catch block of a write that failed is in two models** (`ProgramOverviewModel.confirmEnd`, `ProgramPreviewModel.attempt`): five lines each. A third write that can fail (Pause, 2c) is when it becomes one function.
- **`EndedRunTests.aRunCanEndTheDayItStarted` passes with or without the clamp.** It pins another rule, that a run's first day may be its last, which a later `CHECK` written as `>` would break.
- **`HomeEndProgramTests.anEndThatFailsLeavesTheOverviewUp` would still pass if `ended` were called after a failed write** (the read finds the run again). It pins what the person sees; the overview model's own test pins the call.
- **`aProgramThatEndedStartsAgainFromWeekOne` ends and restarts on one day,** so its last line cannot tell a re-ended row from the first; the store's test with two days can.
- **`day`, `home`, `overview(on:)` and `activeTag` are repeated across three Home test files,** the price of the lint limit above.
- **`HomeTopCard` is not the smallest thing that works today** (the active card's id would do): it is there because a paused Home needs a case of its own.

Declined by the reviewer, for the phone: whether the 240 ms fade is seen under the pop, and whether a fast double tap on the menu's End program can land on the red End Program that appears in the same place.
