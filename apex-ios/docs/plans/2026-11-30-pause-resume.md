# Pause and resume · Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** The overview's ••• gains Pause program: Apple's confirmation dialog, a pause written to a new table, the overview open on the paused card with nothing dated past the pause, and Resume program (on the card and in the menu) moving the rest of the run by whole weeks.

**Architecture:** A pause is a row of what Ben did (`program_pause`: the run, the day he paused, the day he resumed), never of what follows from it. `ProgramRun` carries its pauses, read with it in one read, and its date functions work the shift out: a base schedule from the day the run started, then each pause moving what was planned on or after it by whole weeks. An open pause leaves those days unknown, so the date functions answer `nil` and every screen value that shows a date has a wording for "not dated yet". The overview's model asks, writes and reports as End program does, and `HomeModel.refresh()` stays the one place a run is read and handed to an open overview.

**Tech Stack:** SwiftUI (`confirmationDialog`, `Menu`, a `Transition`), Observation, GRDB inside `Store` (migration `v4`), Swift Testing (Mac tests), XCTest (one new picture, one new journey), headless Chrome for `make mocks`. No new package or framework.

**Spec:** `docs/superpowers/handoff.md` (repo root), "Do now" › 2c; `apex-ios/docs/roadmap.md` row 2c; `design/export/APEX README.md`, Program actions and Program screens motion; `design/export/overview-decisions.md` turns 16 to 19; `design/export/motion-decisions.md` turn 5 (p2); the reference build `design/export/app/program.dc.html`. Rules: `apex-ios/AGENTS.md` ("Data", "A program's two screens", "Pushed screens and motion", "Where tests go").

## Scope: two pull requests

| Part | What | Why it is its own pull request |
|---|---|---|
| **A · the mock renderer** (Task 1), branch `feat/ios-mock-drawn-tap` | `make mocks` can tap a control that shows no text, named by what it draws (`•••`); the state `overview.paused` and its mock | A change to a script and its tests, which CI runs only on a branch that changed the renderer. 2d needs it too (the Change schedule sheet is behind the same button). It proves itself on the real demo: the paused mock |
| **B · the feature** (Tasks 2 to 8), branch `feat/ios-pause-resume`, on top of A | Everything else | The migration, the arithmetic, the screen |

Not built, each waiting on Ben's mock or a later segment: Home's paused card and "Log a workout without a program" under it (segment 3), choosing a start date, entering an est. 1RM, a program scheduled but not begun, the Accessories sheet, the failure screen. Issue 113 is not touched (below: what each answer would change). 2d is not started.

## Decisions (data, the worker's by `AGENTS.md`, "Data")

1. **The table, migration `v4`.** `program_pause`: `id` (a UUID), `run_id REFERENCES program_run (id)`, `paused_on` and `resumed_on` as dates (`resumed_on` is NULL while the pause is open), `created_at`, `updated_at`. Dates, not moments, for the reason a run's first and last day are: the app shows the day ("Since Thu, Aug 20"), and the stored day is the one answer to "which day did this count for". `CHECK (resumed_on IS NULL OR resumed_on >= paused_on)` is in the table from the start (a new table: no rebuild). Two indexes: `program_pause_run` on `run_id` (a column that points at another record has one), and `program_pause_open`, unique on `run_id` where `resumed_on IS NULL`, which refuses a second open pause on one run.
2. **A pause never begins before its run's first day, nor before that run's last resume; a resume never comes before its pause.** Held by the writes, as `ended_on` is (`MAX(?, …)` on text days): a phone whose date went back never has a write refused. The last also has its `CHECK`.
3. **Pausing a paused run, pausing with no run, and resuming a run that is not paused change nothing and are not errors.** The write is the same whoever asks twice.
4. **A run ended while paused keeps its open pause open.** He paused and then ended; he never resumed, and the row says so. `endRun` and `startRun` do not touch `program_pause`. Nothing reads an ended run's pauses today; adherence (segment 15) counts no day from `paused_on` to `ended_on`.
5. **`currentRun()` reads the run and its pauses in one read**, the pauses by `paused_on`, then `created_at`, then `id`. `ProgramRun` gains `pauses: [ProgramPause]`; a run is told from another by its program and its first day (`isSameRun(as:)`), since its pauses change under an open overview.
6. **The arithmetic** (turn 19, locked: "you pick up at the session you left off, on its own weekday, the next time that weekday comes round; days before it are free; nothing is skipped because of a pause; later weeks move by whole weeks; no restart"). A base schedule first: week `n` opens `7 × (n − 1)` days after the run's first day, each session on its weekday inside those seven days. Then each resumed pause, in order of `paused_on`, on the schedule the pauses before it left:
   - The session left off is the first one planned on or after `paused_on`. Its day is `d`.
   - It comes back `k` whole weeks later, `k` the smallest whole number that puts `d + 7k` on or after `resumed_on` (0 when he resumed on or before `d`).
   - Every session planned on or after `paused_on` moves `7k` days, and so does the opening of every week that had not yet opened on `paused_on` (opens after it). A week that had opened stays opened, and lasts until the next one opens: the paused week is the long one.
   - With no session left to plan (past the last one, or a program with none) nothing moves.
   An open pause, applied last: every session planned on or after `paused_on` has no day, and neither has the opening of a week after it. While paused nothing progresses: a day after `paused_on` is in the week the pause began in.
   With session records (segment 5) "left off" becomes "the first not done", and no row changes.

## What each answer to issue 113 would change in the pause arithmetic

Nothing in the shift itself: it moves days by whole weeks on top of whatever base schedule it is given, so a week keeps the weekday it opens on under every answer. What changes is the base (the first step of decision 6), and so which week is the long one:

| Answer | The base schedule | What a pause then looks like |
|---|---|---|
| (a) A program can only start on its week's first day | As today, with Start refusing other days | As built. Turn 19's diagram ("week 5 on Sunday") holds literally |
| (b) Start any day, week 1 is the rest of that week | Week 1 is cut short at the program's week start and later weeks open on it | A pause in week 1 stretches a short week. The shift is the same code; `weeks(of:)`'s first step is what changes |
| (c) Weeks run from the start day (today) | As today | A run started on a Wednesday resumes into weeks that open on Wednesdays, which is not the diagram's Sunday |

## Global Constraints

- Every hard rule in `apex-ios/AGENTS.md` holds: tokens only (a measurement with no token is a named private constant citing its design source), no shadows, no accessibility work (an identifier only where a journey needs one), middots in copy and never em dashes except the mock's own "—" for a date not known, one primary type per file, `package` access between modules, `os.Logger`, `try?` only with a comment, Swift Testing for Mac tests.
- Only `Sources/Store/` writes SQL or imports GRDB; every value goes into SQL through `Stored` or `Day.iso`; a change writes `updated_at = MAX(?, created_at)`; the table is `STRICT`.
- A merged migration is never edited: the reviewer reads `v4`'s SQL before the merge.
- A failure is shown, never passed off as no data; a write that fails is said with `failureAlert` and nothing else changes.
- Storage is never faked: models are tested on `Store(.inMemory)`; `FailingStorage` only for a read or write that fails.
- The copy is the README's, character for character: "Pause program?", "Pause Program", "Paused", "Since Thu, Aug 20", "Next: Upper Strength · Heavy Pull", "Resume program", "Dated when you resume", "—". The menu items are "Pause program" and "Resume program".
- Apple's own dialog and menu, never drawn ones.
- A fact about a run belongs in `ProgramRun` and `RunProgress`, never in a view.
- No lint config, hook config, test tolerance or time limit changes. A journey may take 20 s, a picture test 2 s for each state.
- Only `apex-ios/` and `docs/superpowers/handoff.md` change.
- Every existing reference picture must match unchanged.

## Defaults taken (each goes in the report under NEEDS BEN)

1. **The dialog has no message.** The README names a title and one button. The demo draws "Your schedule stops and picks up where you left off. Later dates move by the time paused.", whose second sentence is turn 16's proposal, replaced in turn 19 (whole weeks).
2. **The dialog is iOS 27's bubble at •••**, with no Cancel (a tap outside cancels), as End program's is. The demo draws a sheet from the bottom with Cancel.
3. **While paused, every date past the pause reads "—" or is left out**, not only this week's sessions and Ends: a week ahead has "—" where its first day stood, its sessions "—" for their day, a block ahead reads "Weeks 6–9" as in a preview (not "Starts Sep 7"), and a block's sheet gives its weeks without dates. The demo leaves those dates as they were, and a pause moves every one of them.
4. **"Dated when you resume" shows only while a session of the week is undated.** A week whose sessions are all behind the pause has nothing to date.
5. **Resuming on the left-off session's own weekday puts it on that day**, not a week later ("the next time that weekday comes round" is read as on or after the day he resumes).
6. **The left-off session is the first planned on or after the day he paused**, that day's session included: nothing records a session as done until segment 5. Paused after training that day, the card still names it as next.
7. **A week that has opened stays opened and lasts until the next one opens.** Paused on the day a week opens, he is in that week with every session undated; paused after a week's last session, that week runs on until the next one's new first day.
8. **Home shows the pause on the card it has**: the tag reads "Paused · Week 3 of 11" (the README's wording for the program card) and the bar is grey. Home's paused card is segment 3, and `HomeTopCard` gains its paused case there.
9. **Pause program is offered whenever the run is not paused**, as End program is, outside the run's weeks too. Paused past its last session a run's card has no "Next:" line.
10. **A write that fails** is said in the system's alert: "Could not pause Pillars", "Could not resume Pillars".
11. **The paused week's bar** is the done grey at 55%, the demo's (`bar-paused`, a new colour token from the demo).
12. **Type from the scale:** "Since Thu, Aug 20" is `screen-title` (17/700, the demo's size).
13. **The motion** is the README's: the card's height opens and closes with `smooth` (350 ms); its content fades in after 120 ms over 300 ms, and out over 200 ms (three new motion tokens from the demo). The bar, Ends and the week's list change at once.
14. **End program on a paused run** asks and ends as on any run ("You’re in week 3 of 11…": the week the pause began in).

## Review Focus

1. **Paused for days that are not whole weeks, then resumed** (paused Thu Aug 20, back Tue Aug 25). Expected: Thu 27, Fri 28, Sat 29; week 4 opens Aug 31; Ends Oct 25; Mon 17 and Tue 18 unmoved. Task 3.
2. **Paused and resumed on the same day, or before the next session's day.** Expected: nothing moves. Task 3.
3. **A second pause after a first.** Expected: worked out on the schedule the first left; no session ever moves earlier, none is skipped, each stays on its weekday. Task 3.
4. **The phone's date goes back between a pause and a resume, or between a resume and the next pause.** Expected: no write refused, no day out of order in the table. Task 2.
5. **The day changes, or the app is killed, while paused.** Expected: still paused, still "Week 3", the same "Since". Tasks 5, 6 and 8.

---

### Task 0: The numbers before

- [x] `make setup`; `make fast` once and `make gate-tests` three times on main's code (f1f4521), `uptime` beside each. Record under "What changed against this plan while it was built".

### Task 1 (pull request A): `make mocks` taps a control that shows no text

**Files:** modify `scripts/mock-frame.html`, `scripts/tests/mocks.bats`, `scripts/tests/fixtures/mock/` (the fixture page and its `states.json`), `design/README.md` ("Reaching a state"), `AGENTS.md` ("Designed states", one clause), `design/states.json`; create `design/mocks/overview.paused.png`.

**Produces:**
- A tap name that is a drawing: `"•••"` lands on the one control in the screen that shows no text and draws three dots (an `svg` whose children are exactly three `circle`s), marked as answering a tap like any other. `mock-frame.html` holds the table (`DRAWN`: name → what the `svg` must be); the click goes to the element around the drawing. Missing and ambiguous report as for a text.
- The state `{ "name": "overview.paused", "page": "design/export/app/program.dc.html", "taps": ["•••", "Pause program", "Pause Program"] }`.

- [x] Tests first (`mocks.bats`, fixture states): a tap on `•••` reaches a state a text tap cannot; three dots that are not marked as answering a tap fail as `missing-tap`; two such controls fail as `ambiguous-tap`; a text tap still does not land on a drawing. Run `make test-scripts`: red.
- [x] Implement. `make test-scripts` green.
- [x] `make mocks STATE=overview.paused`; open the image (the paused card, the grey bar, Ends "—", "Dated when you resume"); render it three more times, `git status` clean after each. `make mocks` for every state: no other image changes.
- [x] `make fast` (still green with a state that has no Swift case yet), `make ci-checks`.
- [x] Commit, push, pull request A, `make gate`, a fresh reviewer, merge on both green.

### Task 2: The table and the store

**Files:** modify `Sources/Store/Migrations.swift`, `Sources/Store/Store+ProgramRuns.swift`, `Sources/Training/ProgramRun.swift`, `Sources/Training/ProgramsStorage.swift`, `Tests/StoreTests/schema.sql`, `Tests/StoreTests/MigrationTests.swift` (the applied list), `Tests/ScreenModelsTests/FailingStorage.swift`; create `Sources/Training/ProgramPause.swift`, `Sources/Store/Store+ProgramPauses.swift`, `Tests/StoreTests/ProgramPauseTableTests.swift`, `Tests/StoreTests/ProgramPauseTests.swift`.

**Produces:**
- `public struct ProgramPause: Equatable, Sendable { public let pausedOn: Day; public let resumedOn: Day?; public init(pausedOn:resumedOn:) }`.
- `ProgramRun.pauses: [ProgramPause]` (`init(programID:startedOn:pauses: = [])`), `ProgramRun.openPause: ProgramPause?`, `ProgramRun.isSameRun(as other: ProgramRun) -> Bool`.
- `ProgramsStorage.pauseRun(on day: Day) throws`, `ProgramsStorage.resumeRun(on day: Day) throws`; `Store` implements both in `Store+ProgramPauses.swift`, and `currentRun()` reads the pauses in the same read.
- `FailingStorage` forwards both, failing with `failsWrites`.

- [x] Tests first. `ProgramPauseTableTests` (raw SQL through the migrator, as `MigrationTests`): the table takes a row in every shape it asks for, open and resumed; refuses a bad id, a run that does not exist, a bad `paused_on`, a bad `resumed_on`, `resumed_on` before `paused_on`, each bad instant, `updated_at` before `created_at`, two rows sharing an id, a second open pause on one run; takes two resumed pauses on one run, and an open pause on each of two runs; `v4LeavesWhatWasThere` (schema at `v3`, a run and an est. 1RM added, migrate, both rows unchanged and `program_pause` empty). `theSchemaIsTheCommittedOne` holds `schema.sql`, written from `sqlite_master` as plain `sqlite3` gives it.
- [x] `ProgramPauseTests` (the store): pausing writes the pause and `currentRun()` carries it; resuming closes it with `updated_at` from the clock; the pauses come back in order of `paused_on`; decision 3's three no-ops; decision 2's three clamps (Review Focus 4); ending a paused run leaves no current run and the pause open, and the next run has no pauses (decision 4); a `paused_on` that is no day is `StoreError.notADay`.
- [x] `make fast`: red (does not compile). Implement. Green. Break each clamp and the open-pause guard once and see its test fail.
- [x] Commit.

### Task 3: The dates of a paused run

**Files:** modify `Sources/Training/ProgramRun.swift`, `Sources/Training/ScheduledSession.swift`; create `Sources/Training/ProgramRun+Weeks.swift` if `ProgramRun.swift` outgrows one job; tests in `Tests/TrainingTests/ProgramRunTests.swift` and new `Tests/TrainingTests/PausedRunTests.swift`.

**Produces** (decision 6; the one home of a run's dates):
- `ScheduledSession.day: Day?`: nil while a pause leaves it undated.
- `ProgramRun.week(on day: Day, of program: Program) -> Int?`
- `ProgramRun.firstDay(ofWeek number: Int, of program: Program) -> Day?`, `lastDay(ofWeek:of:) -> Day?`, `lastDay(of:) -> Day?`: nil while not dated.
- `ProgramRun.sessions(inWeek number: Int, of program: Program) -> [ScheduledSession]`.
- `ProgramRun.leftOff(of program: Program) -> Program.Session?`: the session a paused run picks up at; nil when not paused, and when none is left.

- [x] Tests first, `PausedRunTests`. Turn 19's diagram (sessions Sunday to Friday, a run from a Sunday, paused Wednesday of week 4, back the next Monday: sessions 4 to 6 on that week's Wednesday to Friday, week 5 the Sunday after, the last day 7 later). The sample's run (Review Focus 1). Review Focus 2, both forms. Resumed exactly a week on. Paused 23 days: 4 weeks. Paused after the week's last session; paused on the day a week opens (default 7). Two pauses (Review Focus 3), and for every case: the same sessions in the same order, none earlier than before, each on its weekday. An open pause: sessions before it dated, the rest nil, later weeks' first days nil, the last day nil, `week(on:)` the same on the pause day and 40 days later, `leftOff` the Thursday session. Past the last session, and a program with no sessions: nothing moves, `leftOff` nil. Pauses out of order or overlapping (as a restore could write): no trap, no day earlier.
- [x] `ProgramRunTests`: the existing cases with the new signatures; a run with no pauses gives every date it gave.
- [x] Red, implement, green. Break "on or after" to "after" and whole weeks to exact days once each and see tests fail.
- [x] Commit (with Task 4 if the callers do not compile apart).

### Task 4: A program's content while paused

**Files:** modify `ScreenModels/Program/RunProgress.swift`, `SessionLine.swift`, `WeeksBlock.swift`, `BlockRow.swift`, `BlockPlan.swift`, `ProgramContentModel.swift`, `Programs/ProgramCard.swift`, `Programs/WeekBar.swift`, `ProgramOverview/OverviewCard.swift`, `DayNames.swift`; tests beside each.

**Produces:**
- `RunProgress.pausedSince: Day?`, `RunProgress.days(ofBlock:) -> ClosedRange<Day>?`, `RunProgress.line(ofBlock:) -> String?` (nil for a block whose day is not known), `RunProgress.undated = "—"`.
- `WeekBar.Fill.paused`: on the bars alone, the week a paused run stands in (`ProgramCard.Block.all`).
- `SessionLine.day` is "—" for an undated session, which is never past and never "Today". `WeeksBlock.Week.note` is "—" for a week not dated.
- `ProgramContentModel.thisWeekNote: String?`: "Dated when you resume" (default 4).
- `BlockRow.line` falls back to the block's "Weeks 6–9"; `BlockPlan` leaves the dates and the note out.
- `ProgramCard.tag`: "Paused · Week 3 of 11".
- `OverviewCard`: Ends "—" while paused.
- `Day.weekdayMonthAndDay`: "Thu, Aug 20".

- [x] Tests first, on the sample paused on its mock's day (Pillars from 2026-08-03, paused 2026-08-20): This week is Mon 17 and Tue 18 past, then three "—" rows with no "Today"; the note; week 3 "This week", week 4 "—", week 1 "Aug 3"; bars done, done, paused, upcoming; Ends "—"; block rows "Week 3 of 5", "Weeks 6–9", "Weeks 10–11"; the Strength sheet "6–9" with no note; the tag. The same forty days later (Review Focus 5). After a resume on 2026-08-25: Thu 27, week 4 "Aug 31", Ends "Oct 25", "Starts Sep 14".
- [x] Red, implement, green. Commit.

### Task 5: The overview pauses and resumes

**Files:** create `ScreenModels/ProgramOverview/PauseQuestion.swift`, `PausedCard.swift`, `ScreenModels/StorageFailure+Writing.swift`; modify `ProgramOverviewModel.swift`, `ProgramPreview/ProgramPreviewModel.swift`, `Programs/ProgramsModel.swift`, `Home/HomeModel.swift`; tests `PauseQuestionTests`, `PausedCardTests`, `ProgramOverviewPauseTests`, `HomePauseTests`, and the renamed argument in the existing ones.

**Produces:**
- `PauseQuestion { title = "Pause program?"; confirm = "Pause Program" }`.
- `PausedCard { eyebrow = "Paused"; title: String ("Since Thu, Aug 20"); line: String? ("Next: …"); resume = "Resume program" }`, `init?(_ progress: RunProgress)`.
- `ProgramOverviewModel`: `pausedCard: PausedCard?`, `isPaused: Bool`, `pauseQuestion: PauseQuestion?`, `askToPause()`, `confirmPause()`, `resume()`, `show(_ run: ProgramRun)`; `failureTitle` is set by the write that failed; `init(… changed:)` replaces `ended`: called once a write to the run has gone through.
- `StorageFailure.writing(_ title: String, logger: Logger, _ write: () throws -> Void) -> StorageFailure?`: the one catch for a write a person asked for, used by Start, End, Pause and Resume (2b's review asked for it at the third write).
- `HomeModel.refresh()` hands an open overview the run the read found (`show(_:)`), and takes it off the path when `isSameRun` no longer holds.

- [x] Tests first. Asking writes nothing. Confirming pauses on the day of the tap when the day has moved since the overview opened, the card appears, the menu reads Resume, `changed` is called once. Resume on a later day: the card goes, the dates move. The overview stays on Home's path through both (it does not leave as it does on End). A pause, then a refresh on a later day, then a new Home over the same store (a kill): still paused (Review Focus 5). Each write failing: the failure and its title are held, nothing else changes. End on a paused run ends it and Home says so (default 14).
- [x] Red, implement, green. Break "the day of the tap" and "the overview stays" once each. Commit.

### Task 6: The screen, the state and its picture

**Files:** create `Screens/ProgramOverview/PausedCardView.swift`, `Screens/DesignSystem/GrowsOpen.swift`; modify `ProgramOverviewScreen.swift`, `Screens/Program/WeeksView.swift`, `DesignSystem/BlockBars.swift`, `design/tokens.json` (then `make generate`), `TestSupport/Fixtures.swift`, `TestSupport/DesignedState.swift`, `Tests/TestSupportTests/DesignedStateTests.swift` if it lists states.

- [x] Tokens: colour `bar-paused` (`#A4A5AC8C`, the done grey at 55%); motion `reveal-fade-in` (ease, 0.3 s), `reveal-fade-out` (ease, 0.2 s), duration `reveal-fade-delay` (0.12 s). `make generate`.
- [x] `PausedCardView`: the eyebrow, the title, the line, Resume program as the primary button. Gaps from the demo: 6, 4, 16; the card's bottom padding 16.
- [x] `GrowsOpen`, a `Transition`: the height opens from nothing, clipped, and the content fades as default 13 says. The screen puts the paused card over the top card inside a stack of its own, animated with `smooth` on whether there is a card.
- [x] The menu: a first group of Pause program or Resume program, then End program; Browse programs in its own. A second `confirmationDialog` on the menu's button for the pause.
- [x] `DesignedState.overviewPaused` (`overview.paused`): the sample run paused on the mock's day. `make fast`; `make build`; `make lint`.
- [x] `make snapshots-record` on a fresh simulator; `make compare STATE=overview.paused` and open it; `make affected`: every other picture unchanged.
- [x] Look at the motion: a scratch UI test, never committed, with the simulator's slow animations on, screenshots as the card opens and closes. Open them. Set slow animations back to 0.
- [x] Commit.

### Task 7: The journey

**Files:** create `UITests/PauseProgramJourneyTests.swift`; modify `scripts/test-map.txt`.

- [x] `testAProgramIsPausedStaysPausedAfterAKillAndResumes`: `launchApp(["-FreshData"])`; start Pillars; the overview; More, "Pause program"; the dialog's "Pause Program"; "Paused", a text beginning "Since ", "Dated when you resume"; More shows no "Pause program"; `terminate()`, `launchApp()`; Home's card, the overview: "Paused" still there; the card's "Resume program"; "Paused" gone, and More shows "Pause program" again.
- [x] `test-map.txt`: the class on every row that names `EndProgramJourneyTests`.
- [x] `make steady ONLY=ApexUITests/PauseProgramJourneyTests`: ten in a row, the times below and in the pull request.
- [x] Commit.

### Task 8: Docs, evidence, review, merge

- [x] `AGENTS.md`: the map, "Data" (the table, the clamps, an ended run's open pause), "A program's two screens" (a run's dates with pauses, nil for not dated), "Where tests go" (five journeys), "Keeping it fast" (the numbers). `CLAUDE.md` "Where we are". `design/README.md` where it counts states. The roadmap's row 2c ticked. This plan's last section.
- [x] One `ios-verifier` for the evidence (`make build`, `make fast`, `make lint`, `make gate-tests` three times, `make ci-checks`), one fresh reviewer who reads `v4`'s SQL first; take what holds.
- [x] Push, pull request B, `make gate`, CI `checks`; merge on both green on the head commit; delete both branches; rewrite the hand-off note; report to the lead.

## What changed against this plan while it was built

**The numbers before** (Task 0), Ben's Mac, the night of 2026-11-29 to 30, main's code at f1f4521 in this worktree, nothing else running. `make fast`: 293 passing lines, 21.1 s wall, the first in this checkout so it built everything (`uptime` 2.8 before). `make gate-tests` three times, 14 passed each: 67.9 s of test time (the first run of a new simulator: build 16 s, boot 28 s; `uptime` 4.0 before), then 56.0 s and 55.4 s (`uptime` 165 and 65 before, the runs' own load). In the third: the start journey 13.8 s, the end journey 12.9 s, the first journey 10.2 s, the overview's 9.7 s, the preview's pictures 3.8 s.

- **The mock frame needed a second change (Task 1).** The first render of `overview.paused` was a picture of the pause dialog still open. The phone-only pages stop a tap on anything marked `data-nav` and send it to the page around them; the dialog's button is `data-nav="state:paused"`, and the screen changes only when the state is sent back, as the APEX App Demo does. `scripts/mock-frame.html` now sends it back. What a page asks for that opens another screen is left unanswered, and `design/README.md` lists that among what gives a picture of the wrong moment.
- **A paused run's week is not held by a clamp.** The plan had `week(on:)` take the earlier of the day and the day of the pause. No test failed without it: while a run is paused no later week has a day to open on, so every later day already falls in the week of the pause. The clamp went. The one case it changed, a run paused with no session left, now reads "Finished" past its last day like any run.
- **An open pause with no session left undates nothing.** As a pause he came back from then moves nothing: Ends keeps its day and the card has no "Next:" line.
- **The paused card's motion is a layout, not a transition (Task 6).** The first build was a `Transition` over a layout whose height is animated. It grew open as designed and went in no time when the card was removed, with the app's animations on and with them off (timed on the simulator in slow motion: the switch under the card was at rest 0.4 s after the tap). `GrowsOpen` is now a view that keeps the last card it showed, unseen, and animates its own height both ways: the same run then read 521, 514, 508, 495, 492 pt on the way to 355.
- **`DesignedState.appModel()` was split.** An eleventh state took its `switch` over SwiftLint's complexity limit of 10. Each screen's states now share a case, and two small functions put a preview or an overview where its mock has it.
- **`ProgramOverviewPauseTests` goes through Home.** An overview reaches its Home through a weak reference, as in the app, so the tests keep each Home they open; the first run of them failed for that reason alone.
- **The journey resumes twice.** On the card, then, after a second pause and the kill, from the menu: the card's button and the menu's item are two pieces of wiring. It takes 15 s where the plan's would have taken about 13.
- **The run-ending and pause tests of the store are in files of their own,** as the plan said; `MigrationTests` gained only `v4` in its list of applied migrations.
- **Tests were written before the code of each task, and first run with it:** a new function's test cannot fail before the function exists except by not compiling. Afterwards 31 rules were broken on purpose, one at a time, and the Mac tests failed each time but twice, and both times the code changed: the clamp above (removed), and the order pauses count in (a test added, `pausesCountInTheOrderTheyBegan`). The 31: in the store, each of the three clamps, the guard against a second pause, a resume reaching an ended run's pause, `updated_at` held to `created_at`, the order the pauses are read in and each of its tie-breaks; in the arithmetic, "on or after" for the session left off and for what moves, "after" for a week's opening, whole weeks (exact days, and rounded down), the order pauses count in, the open pause with nothing left, a run's identity; in the models, an undated session being past, a week ahead keeping a day, the paused bar, the tag, the note's condition, a block row with no day, the day of the pause and of the resume, a failed write passed on as done, the overview not shown the run that was read, an overview leaving when its pauses change, asking pausing, a paused card with no pause.

**The journey, ten in a row** (`make steady ONLY=ApexUITests/PauseProgramJourneyTests`; `uptime` 3.0 before, 2.4 after): 15.1, 15.1, 15.1, 15.1, 15.2, 15.1, 15.1, 15.1, 17.1, 15.2 s. It passed on its first run. Run 9's extra 2 s sits between its first launch and its second (11.5 s between them; 9.6 s in run 10): the shape of the launch stall of segment 2a's evening. `steady` keeps one result bundle, and run 10 overwrote it, so what stalled is not known.

**The evidence** (the `ios-verifier` agent, at ee4d4c7, before the review's changes; `uptime` 1.8 to 3.3 before each run): `make build` succeeded; `make fast` 357 passing lines; `make lint` clean; `make gate-tests` three times, 15 passed each, 72.0, 72.0 and 71.9 s of test time (the pause journey 15.8 to 15.9 s, the start journey 13.5 to 13.6 s, the end journey 12.7 to 12.8 s, the first journey and the overview's 9.7 s each); `make ci-checks` green in 69 s, Periphery included ("No unused code detected").

**Looked at, on the simulator** (a scratch UI test, never committed, with the simulator's slow animations on): the menu with Pause program above End program; the dialog as a bubble at ••• with "Pause program?" and a blue Pause Program; the card's place opening step by step with the top card riding down, the week's bar, Ends and "Dated when you resume" already changed in the first frame; the menu reading Resume program; the card mid-close, faded, with the bar blue and the dates back; and a recording of the whole run, read as frames five a second.


**The review.** The first reviewer stopped before it reported: its model reached a usage limit. A second fresh agent, on another model, read the whole change, reading only. Nothing Critical. On the migration: nothing to change before it merges (it rebuilt the four migrations in plain SQLite and found `schema.sql` exact, ran both writes as SQL against no run, an ended run with an open pause, and each clamp, and checked the text comparison of the two days). On the arithmetic: it wrote the rule again in Python, recomputed every date the tests expect, and ran 30,000 made-up runs (one to six weeks, up to six sessions, any start day, up to four pauses, a third of them overlapping or out of order): no session skipped, none earlier, each on its weekday, the weeks' openings in order. One Important, taken, with a test that fails without the clause:

- **Nothing held the pause's write to the run the app is on.** With `WHERE run.ended_on IS NULL` removed, pausing would also have written a pause on every ended run that had none open, and no test failed. `pausingNeverReachesARunThatHasEnded` now does.

Also taken: a guard in `RunProgress.days(ofBlock:)` that could never be false is gone (a week's opening is always before the next one's); the card's tag when a run is paused past its last week ("Paused" alone) has its test; the paused card's foot is written from the token (`16 - cardPaddingVertical`), not as a 2; a comment wrapped. After these: `make fast` 359 passing lines, `make build` and `make lint` clean, and the gate's own run on the head commit, which the pull request carries. Not taken:

- **A run is told by its program and its first day, not by its row's id** (`isSameRun`): the same program ended and started again on one day would pass for the same run. It cannot be reached (End takes the overview off the path first), and it is what `==` did before a run had pauses. A run's id in `ProgramRun` is the fix, when something needs it.
- **The run's list of weeks is made again for each date asked** (about three times a week of the program for one drawing of Weeks). Fine at eleven weeks.
- **An index on `(run_id, paused_on)`** would serve the read's order as well as the foreign key. Not needed with a few rows a run.
- **`lastDay(ofWeek: Int.max)` overflows.** Nothing asks for it.

Seen by the reviewer in the app's picture beside the mock, beyond the known differences, each from before this segment: the switch's chosen side is bolder in the mock; the mock's Saturday tile is lighter than its other training days; the system draws the back and ••• buttons a little larger.

