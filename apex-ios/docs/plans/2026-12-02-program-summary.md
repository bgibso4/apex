# Program summary (segment 15) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans (the worker carries it out itself). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Program summary, the calm report of a run: pushed from Home's program-complete card and from Home's ended card, and opened by End Program in place of the overview, as the Program Summary Demo draws it.

**Architecture:** `ProgramSummaryModel` (`ScreenModels/Summary/`) is made by `ProgramsModel.summary(of:)` from reads the app already has: the run as Home sees it (`RunProgress`: its planned days, blocks, adherence, best streak, `days(ofBlock:)`), History's one read (`HistoryEntry.entries`: each workout's `WorkoutSummary`, its PRs judged against every workout before it, its record's sets, ticks and ratings), the program (`Program.mainLifts`, its protocols, `Exercise.bodyParts`) and Home's `RecoverySource` for the Recovery card. It is pushed on Home's path (`HomeModel` path case `.summary`), as Calendar and History are.

**Tech Stack:** Swift 6, SwiftUI, GRDB behind `Store` (read only, through the storage protocols the app has). No new package, no framework, no migration, no new table. If one seems needed, stop and report to the lead.

**Spec:** `design/export/app/summary.dc.html` (the reference build: a finished program), `design/export/app/summaryEnded.dc.html` (ended early: only its top card differs), `design/export/summary-decisions.md` (the Locked table; highest turn wins; turn 11's rules check), `design/README.md` "Decided by Ben" (wins over both), `AGENTS.md` "Home", "A program's two screens", "History".

## Global Constraints

- Tokens only. A measurement with none is a named private constant citing the demo's CSS.
- Calm report: no moss border, glow or eyebrow on this page (turn 2). Moss only on gains and the done fill of the phase bar. No next step on the page.
- Copy: middots, never em dashes. Title the program's name (17/700, the pushed header). "Aug 3 – Oct 18" (en dash); ended: "Aug 3 – Aug 20 · Ended". Section labels "Main lifts", "Personal records", "Recovery", "Protocols", "Adherence", "Body part balance"; right-hand notes uppercase 11/700 (START → END, BY BLOCK, SESSIONS DONE, WORKING SETS).
- **Charts by hand.** The charts technology is with Ben (worker `charts`). The phase bar is Home's (`ProgramCard.Block`, already hand-drawn); the Recovery card's bars and the Protocols and Body part bars are drawn in SwiftUI as `BlockColumns` and Recovery's bars are today. Never Swift Charts or a package before Ben's answer. Each hand-drawn chart is listed in its PR.
- One home for each meaning: adherence, best streak and the phase bar are `RunProgress`'s and `ProgramComplete`'s, never recounted; PRs are History's (`WorkoutSummary.records`), never re-judged; a workout's minutes and sets are `WorkoutSummary`'s.
- A failed read shows `StorageFailedView`, never an empty report.

## Designed states (`design/states.json`, `make mocks`)

| State | Page | Shows | PR |
|---|---|---|---|
| `summary.finished` | `summary.dc.html` | a finished run: top card, Main lifts, Personal records (rep records capped at three) | 15a, 15b |
| `summary.ended` | `summaryEnded.dc.html` | a run ended in week 3: "· Ended", the bar filled to week 3, adherence to the day it ended | 15a |
| `summary.recordsExpanded` | `summary.dc.html`, taps `Show 2 more` | every rep record and "Show fewer" | 15b |

Each from a fixture (`TestSupport/Fixtures.swift`): a finished Pillars run with workouts logged so every section has rows. The numbers are the fixture's, not the demo's (the demo is an 11-week Pillars; the app's Pillars is its own).

## Data each section needs (no table)

| Section | From |
|---|---|
| Top card | `ProgramComplete`'s blocks and stats (adherence, PRs, best streak), its `ran` dates; the hero: workouts done (`RunProgress.workouts` count) of sessions planned (`/ 55`). Ended: adherence to `ended_on`, as `ProgramCard(ended:on:)` |
| Main lifts | `Program.mainLifts` trained in the run: the heaviest working-set weight of the lift's first workout in the run → of its last; sorted by change; up moss "+60", down grey "−5", none "Same" |
| Personal records | `WorkoutSummary.records` of the run's workouts. Estimated 1RM: one row per lift whose est. 1RM rose in the run, its last est. 1RM and the rise over its est. 1RM before the run (every one shown). Rep records: the latest per lift and rep count, newest first, three then "Show N more" in place |
| Cardio | **Left out:** nothing logs cardio (the Run tab). NEEDS BEN |
| Recovery | `RecoverySource` per block day range (`RunProgress.days(ofBlock:)`): averages of recovery, sleep, strain on top (24/800), then one row per block: light bar recovery, dark bar sleep on 0–50–100, strain at the row's end. Hand-drawn |
| Protocols | The program's pre- and post-workout protocols; per protocol the workouts whose record ticked it, "47 of 52"; bar moss at 75%+, grey below |
| Adherence | Sets: `setsLogged` of `setsPlanned`, summed; Avg RPE: mean of `averageRPE`, first block's → last block's; Training time: summed minutes, avg per workout; Missed: sessions planned to the last day with no workout; Most missed: the weekday with the most, "Friday · 2 of the 3" |
| Body part balance | Working sets per group from `Exercise.bodyParts` (primary movers). The muscles under each group (3b, locked) need a muscle per built-in exercise, by hand in code (no table): its own PR, 15d |

## Ways in

- Home's program-complete card (`ProgramCompleteView`) becomes a button (`.cardPress`), whole card the target (20e).
- Home's ended card becomes a button opening the ended run's summary.
- End Program (overview's menu, through the dialog) opens the summary in the overview's place: Back goes to Home (summaryEnded's note).
- **Mid-program:** the demo draws none. Default (NEEDS BEN 1): no way in mid-program until Ben says; the roadmap's "Mid-program" is read as the demo's ended-early page.

## PRs

- **15a** (`feat/ios-program-summary`): the model and the page shell; top card, Main lifts, Adherence; the three ways in; states `summary.finished`, `summary.ended`; a journey step in `EndProgramJourneyTests` (End Program lands on the summary, Back on Home) if it stays under its limit, else a Mac test of the path.
- **15b:** Personal records with the in-place expand; Protocols; `summary.recordsExpanded`.
- **15c:** Recovery (hand-drawn rows).
- **15d:** Body part balance, groups then muscles.

## NEEDS BEN (defaults built)

1. No mid-program way in (above).
2. Cardio left out until cardio is logged. Superseded: built by `docs/plans/2026-12-03-runs-everywhere.md`, PR B.
3. Main lifts' start → end is the heaviest working set of the first and last workout that trained the lift in the run.
4. Est. 1RM rise is measured against the lift's est. 1RM before the run's first workout; a lift with no earlier history rises from its first workout in the run.
5. (15a) Most missed shows only when a weekday was missed more than once; on a tie, the weekday missed first.
6. (15a) A weighted bodyweight lift's weight is written as logged ("35 → 55"), not as added load ("+35 → +55" in the demo): nothing in an exercise says its weight is added to the body.
7. (15a) Best streak is Home's celebration card's, in weeks ("5 wks"); the demo writes "24" with no unit.
8. (15a) A run ended on or after its last planned day reads as finished (no "· Ended").
9. (15a) Main lifts are the program's own (`Program.mainLifts`): the sample Pillars has four, the demo lists seven (it counts Barbell Row, Romanian Deadlift and Overhead Press).

10. (15b) The top card's PRs, and Home's celebration card's, now count the Personal records rows (a lift and kind once, its latest), as summary-decisions after turn 10 says ("corrected to 9 to match the section"); before 15b they counted every workout's PRs.
11. (15b) A protocol's "of" is the workouts whose session holds it, not every workout of the run (a session without it is not a miss); a protocol no workout held, and a group with none, are left out.
12. (15b) A rise is the rounded last est. 1RM less the rounded est. 1RM before ("388 lb", "+31" add up).
13. (15b) A one-rep record reads "1 rep · 285"; rep records of one workout keep the session's order.
14. (15b) Show N more opens with the smooth spring (350 ms, no bounce), the nearest token to the demo's `apGrow .35s`.
15. (15b) The Personal records count note is the section label's note style (11/700, uppercase), where the demo draws "9" in 11/600.

16. (15c) Recovery's averages are over every day of the run the source has a number for, not the mean of the blocks' averages; a block's over its own days, cut at the day the run ended.
17. (15c) Recovery's bars stand in place, as Home's Recovery bars and every bar off a program's own screen do (issue 117); the README's "chart bars grow from the axis 500ms, 40ms stagger" waits on Ben's answer there.
18. (15c) A metric with no number over the run reads "—" on top and has no bar in a block's row; a block with no number at all has no row.
19. (15c) Debug builds read the sample recovery, which reports the same sleep (84%) and strain (6.2) for every day: the summary's rows then differ only by nothing. The demo's block-to-block differences need Whoop's source (segment 16).
20. (15d) Ben's programs train muscles the locked list leaves out: Adductors, Hip flexors (Legs) and Forearms (Arms) are muscles of their own, shown when trained (Hip Adduction, Hip Flexor Curl, Copenhagen Plank, Cossack Squat, Farmer's Carry), never folded into a listed one. Each built-in exercise's muscles are by hand in `BuiltInExercises.swift`; its body parts are now its muscles' groups, the same for every exercise as before (History's filter unchanged).
21. (15d) A group counts a logged set once, whichever of its muscles moved it; a muscle counts every set it moved, so a group's muscles can add to more than the group (a squat set is Quads and Glutes). The demo's numbers add up exactly. Groups and muscles most sets first (the demo's order is both), a tie in the code's own order (`BodyPart`'s, History's filter's; a muscle's the locked list's); a bar is its share of the largest group, as the demo draws muscles and groups alike; a group or muscle with no set is left out, and with no set at all the card.
22. (15d) The sample programs' own exercises (the demos', `SamplePrograms.swift`: Walking Lunge, Trap Bar Deadlift, …) have no muscles, as before: tagging them would change History's filter picture. The summary's designed states count only the built-in exercises their workouts log.
23. (15d) The muscle tags keep each exercise's body parts as History's filter had them, so a mover whose group the exercise was not tagged with is left out: Bench, Dips and Plyo Push-up have no Front delts, Incline no Triceps, Lat Pulldown and the rows no Biceps, the high pulls no legs. Ben says which to add; each one also adds the exercise to that body part in History's filter.
24. (15d) Every logged set of an exercise with muscles is a working set: mobility and conditioning count too (Hip Mobility Flow, 90/90 Hip IR Lift-off, SkiErg Intervals, Sprints), as History's Body part filter already matched them.

## Where it stands

- 2026-12-02, `seg15a`: this plan only.
- 2026-12-02, `seg15b`: **15a built** on `feat/ios-program-summary`: `ProgramSummaryModel`/`ProgramSummary`/`LiftChange` (`ScreenModels/Summary/`), the page (`Screens/Summary/`: top card, Main lifts, Adherence), the three ways in, `summary.finished` and `summary.ended` with pictures, the End journey landing on the summary and going Back to Home. Hand-drawn: the phase bar is `BlockBars`, reused; no new chart. Next: 15b (Personal records with the in-place expand, Protocols, `summary.recordsExpanded`), branched from main.

- 2026-12-02, `seg15c`: **15b built** on `feat/ios-summary-records`: `RunRecords` and `ProtocolGroup` (`ScreenModels/Summary/`), History's read carrying each workout's ticks (one more statement, still fixed), the two cards, `summary.recordsExpanded`, the summary fixture ticking protocols and setting five rep records after History's last day (`HistoryFixture.write(forSummary:)`). Hand-drawn: a protocol's bar is `ShareBar`. Next: 15c (Recovery), then 15d, each from main.

- 2026-12-02, `seg15d`: first the below-the-fold check (the records rows, Show 2 more / Show fewer, Protocols) against the demo rendered scrolled: no difference to fix. **15c built** on `feat/ios-summary-recovery`: `RunRecovery` (`ScreenModels/Summary/`), `SummaryRecoveryCard` (`Screens/Summary/`), the source handed through `ProgramsModel.summary(recovery:)`, the two series greys as tokens (`chart-series`, `chart-series-dark`: the README's #A4A5AC and #70727A), and `RecoveryReport.held` / `shown(strain:)` shared with Home's card and That day. Hand-drawn: the Recovery rows. Next: 15d (Body part balance, groups then muscles, with each built-in exercise's muscles by hand in code), from main.

- 2026-12-02, `seg15e`: **15d built** on `feat/ios-summary-body-parts`: `Muscle` (`Training`, each with its group; `BodyPart.muscles`), `Exercise.muscles` written by hand for every built-in exercise, `Exercise.bodyParts` now their groups (one fact), `BodyPartRow` (`ScreenModels/Summary/`), `SummaryBodyPartRows` (`Screens/Summary/`). Hand-drawn: each row's bar is `ShareBar`. Checked by eye against the demo rendered scrolled (a throwaway build with the card first): the same rows, indent, bars and counts. Segment 15 is done but for Ben's answers.

## What did not go as planned

- 15a: the top card reuses Home's `BlockBars` (Locked: "reuses Home's phase bar"), so its bars are Home's 8 pt with block gaps and thin deloads, not the demo's flat 6 pt row. The stat row is the demo's (values 15/700, labels left-aligned), not `EarnedCard`'s centred one.
- 15a: End program lands on the summary through `HomeModel.refresh()` (an overview whose run is the one that ended last gives its place to that run's summary), so a run ended under an open overview by any means lands there too; no new callback.
- 15b: the mock renderer does not scroll, so `summary.recordsExpanded`'s mock, and its picture, show the page's top, as `summary.finished` does: the expanded rows are below the fold in both. The expand is held by Mac tests (`ProgramSummaryRecordsTests`), not by a picture.
