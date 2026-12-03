# The clean-up from Ben's answers (2026-12-03)

**Source:** the brief `lead-durable/briefs/cleanup.md` and Ben's answers, verbatim, in `lead-durable/answers/2026-12-03-ben-answers.md`. They are also on issues 134, 208, 119, 124, 129, 167, 152, 196, 215, 222, 236, 233 and 239. The page he answered is https://claude.ai/artifact/KGoz13u9Bt9J8KHEw7M8pf, with its source in `lead-durable/decisions-page/`.

**Order:** U3 first (`feat/ios-units-planned`), then these, when the lead says go. Two PRs, each on a branch from origin/main:
- PR 1: `feat/ios-answers-values`;
- PR 2: `feat/ios-answers-behaviour`.

Plus one picture for Ben, with no code change.

Ben's later words win over the mock. Where he chose against the mock, the area file says so, dated, with his words.

## The cards (1 to 33, in the page's order)

Each card below is "stands" (check it, and note it in the record), "PR 1", "PR 2", or "not mine".

| # | Card | Ben | Here |
|---|---|---|---|
| 1 | A future run ended before it begins | treat as never run | **check failed:** `Store.lastEndedRun()` returns a run ended before its start, so Home says it ended. PR 2: such a run is never run (a test first). |
| 2 | Recovery's bars (Home): still or growing | Still | stands: check |
| 3 | Evening's Time | 54 min | stands: check |
| 4 | Evening's labels 10/9 pt (13c) or 11 | "What is evening?" | PR 1: the mock by default; a compare for Ben |
| 5 | Program complete's week bar 6 pt / 3 apart | "show me the other option" | PR 1: the mock by default; a compare for Ben |
| 6 | Pain check-in: after which workouts | runs only, starting now | not mine (seg13e) |
| 7 | Block sheet wording | built | stands: the built wording, over the mock (area file note) |
| 8 | "—" while paused | Keep | stands: check |
| 9 | Change schedule's "Rest" | the mock | PR 1: 14/600, labels 18 apart |
| 10 | Workout complete's title | the mock (26) | PR 1: 26 |
| 11 | Skip-reason pill fill | the mock | PR 1: 8% |
| 12 | Skip reasons' menu | Apple's if alike | stands: Apple's menu |
| 13 | Calendar's month arrows | keep | stands: system chevrons, over the mock (area file note) |
| 14 | Session detail's row line, 14/400 protocol name | the mock | PR 1: design values |
| 15 | Edit: tapping a field selects its value | yes, plus "delete a set?" | PR 2 |
| 16 | Session detail's PRs section | keep (built) | stands: check |
| 17 | Note text 14 regular or 14 medium | "consistent with the app" | PR 1: one note style everywhere |
| 18 | Missing movers | Add all | PR 2 |
| 19 | Mobility and conditioning in balance | leave both out | PR 2 |
| 20 | "+<1" | Keep | stands: check |
| 21 | Summary's recovery bars grow 500 ms | Grow | PR 1 |
| 22 | Main lifts: the program's only | main lifts only | stands: check |
| 23 | PR count note 11/700 | keep | stands: check |
| 24 | Avg RPE line, locked 20b | 20b | stands: confirm the line draws 20b |
| 25 | Bars growing: one speed | 500 ms | PR 1: Progress's first growth too |
| 26 | Picked chip tint | the mock (13%) | PR 1 |
| 27 | Accessory weight line on a drop | step down | stands: check |
| 28 | The Archive question | Apple's bubble, button "Archive" | PR 1: the name goes in the message |
| 29 | Dips take weight | yes | PR 2 |
| 30 | A–Z index | jump, and drag like Contacts | PR 2 |
| 31 | New exercise's body part pills | 17 | stands: check |
| 32 | Filter rollers 19/16/14 | the mock | PR 1 |
| 33 | Stop hook past 20 minutes | leave it | stands |

**From the phone checks:**
- **PR 1:** History's row takes the card press ("align the clicks together"). Progress's period label: the outgoing words clear, then the new ones fade in.
- **Not mine:** the RPE slider (a picture for Ben, below); Calendar's month slide (perf1); the keyboard over the note (seg5v).

## PR 1 · the small values (`feat/ios-answers-values`)

1. **First commit, the decision record:** `docs/decisions/2026-12-03-decisions-page/decisions.md`, with its README row. It holds the answers file verbatim, then one line per card on what it changes or that it stands, and the page as `page.html` if other records keep one.
2. **Where each value lives** (files found; exact lines when building):
   - **4:** `Screens/Home/EveningCardView.swift`. The labels go to 10 and 9 pt (Home's evening card, turn 13c).
   - **5:** `Screens/Home/ProgramCompleteView.swift`. The week bar's 6 pt pills, 3 apart (15a).
   - **9:** `Screens/ProgramOverview/ChangeScheduleSheet.swift`. "Rest" at 14/600, labels 18 apart.
   - **10:** `Screens/Workout/Complete/WorkoutCompleteView.swift`. The title at 26.
   - **11:** `Screens/Workout/Live/SkipSheetView.swift`. The pill's fill at 8%.
   - **14:** `Screens/Session/Detail/…`. The demo's row line, and the protocol name at 14/400, as tokens.
   - **17:** survey the live Note, an exercise's Note card, Workout complete and Session detail. Pick the one style they mostly share, apply it everywhere a note is read, and say which.
   - **21:** `Screens/Summary/SummaryRecoveryCard.swift`. The bars grow over 500 ms, as the demo does.
   - **25:** `Screens/Progress/…`. One growth speed, 500 ms, Progress's first growth included.
   - **26:** `Screens/Progress/ProgressScreen.swift`. The picked chip at 13%.
   - **Period label:** `Screens/Progress/PeriodControl.swift`. No overlap: clear, then fade in.
   - **History's press:** `Screens/History/HistoryGroupView.swift`, `.cardPress` (98%, no dim).
   - **28:** `Screens/Exercise/ExerciseDetailScreen.swift` (and Archived?). The button reads "Archive" and the name goes in the message.
   - **32:** `Screens/Exercises/ExerciseRollers.swift` and `ExerciseFilterSheet.swift`. 19/16/14.
3. **Tokens:** a new value becomes a token where none exists (the mock wins over the design system's numbers).
4. **Pictures:**
   - Shut the simulator down, record, then `retest`, then `compare` every changed state and open each one.
   - Copy the built-beside-mock compares for 4 and 5 to `apex-ios/build/cleanup/` for Ben.
   - Name each changed reference in the commit, with the reason.
5. **Docs:** each touched area file. Where Ben chose against the mock (7, 13), say so, dated, with his words.

## Where I am (docs1)

- **Ownership:** PR 1 is docs1's. PR 2 and the RPE picture are fix1's (lead, 2026-12-03), and the PR 2 notes below are left as they were, for fix1.
- **PR 1** (`feat/ios-answers-values`):
  - Committed: bc047895 (the decision record and this plan), then e7e1caac (the values). Main is merged (#294).
  - The values: Evening and Program complete (4, 5), Change schedule (9), Workout complete (10), the skip pill (11), Session detail (14), the Summary's growth (21), one 500 ms growth (25), the chip (26), the period label, History's press, Archive's wording (28), the rollers (32).
  - Card 17 stands at 14 medium: the app's typed-text style, for "consistent with the app" (NEEDS BEN).
- **Since:** pictures recorded and opened; the review's fixes; #297 open; main merged with #296's Done fix.
- **Next:**
  1. `make affected` once.
  2. Push, gate, merge.
  3. `make device`.
- **The compares for cards 4 and 5:** their own PR, `feat/ios-home-earned-states` (892fe1ed): `home.evening` and `home.programComplete`, with mocks from Home Explorations 13c and 18a.

## PR 2 · data and behaviour (`feat/ios-answers-behaviour`, fix1)

The lead's go: 2026-12-03, after #297. The lead's choices before it: 19 by ids in code, with no stored column; Dips' equipment becomes Other; a visible bin on each set row, not a press-and-hold menu; History, Calendar and This week each tested for card 1.

- **1, a run ended before it begins** (`Store+ProgramRuns.swift`, `endCurrentRun`):
  - The table already holds `ended_on >= started_on`, and the end writes `MAX(day, started_on)`. So "scheduled ahead and ended early" and "the phone's date went back" were the same row, and a read can't filter one out.
  - The fix is at the write. A run ended before its first day with no workout of its own is removed, with its pauses and chosen week days: never run. One with a workout trained, so it ends on its first day, as before.
  - Only Home (`lastEndedRun`: the ended card and This week) ever showed such a run. History and Calendar read only runs with a finished workout, so they never did; their tests hold that.
  - Tests: `EndedRunTests` (the two date-went-back tests now train first, as the rule needs); `HomeModelTests`, `CalendarModelTests`, `HistoryModelTests`.
- **18, the movers** (`BuiltInExercises.swift`):
  - Front delts to Bench, Dips and Plyo Push-up.
  - Triceps to both inclines.
  - Biceps to Lat Pulldown, Barbell Row, Hammer Row and Landmine Explosive Row.
  - The high pulls' "legs" read as the hip's extensors, Glutes and Hamstrings (NEEDS BEN).
  - Built-ins are code, so no migration. A built-in Ben has edited keeps the muscles he saved.
  - Tests: `BodyPartTests`; `ProgramSummaryBodyPartsTests` recounted where the row and Plyo Push-up gained a mover.
- **19, mobility and conditioning** (`Training/Exercise+Balance.swift`, `BodyPartRow`):
  - Hip Mobility Flow, 90/90, SkiErg Intervals and Sprints count toward no body part. Their muscles stay, for History's filter and Exercise detail.
  - An exercise Ben adds always counts. A kind he sets (a stored field, with a row in New and Edit exercise) is under NEEDS BEN.
- **29, Dips** (`BuiltInExercises.swift`): they already took weight. Their equipment goes from Bodyweight to Other, as Weighted Pull-up's is, so they leave the Bodyweight filter (NEEDS BEN). What was logged stays. Test: `EquipmentTests`.
- **15, tap selects** (`SessionEditField.swift`): `TextField(text:selection:)`, the whole value selected when the field takes focus. Checked on the simulator.
- **Deleting a set** (`SessionEditExerciseCard.swift`): each set row ends in the form's own trash (40 square, grey on the tonal fill, as Remove exercise's), and the swipe stays. The headings row keeps the column empty. A picture of it beside the demo, for Ben (NEEDS BEN).
- **30, the A–Z index** (`AllExercisesScreen.swift`, `AllExercisesPage`):
  - A touch jumps to the letter, and a drag follows the finger, with a selection tick on each new letter. A letter with no section goes to the next one down, as Contacts does.
  - The system's section index needs a `List`, and the page is cards on `PushedPage`, so the drawn index answers. It reaches 12 pt left of its letters, about Contacts' width.
  - The letter logic is Mac-tested (`AllExercisesIndexTests`).

## The picture for Ben (no code)

The RPE slider: the hand-built one (the reference `live.rpe` at `b957f791^`) beside the system one (today's reference), side by side on the live card. It goes to `apex-ios/build/cleanup/rpe-slider-old-vs-system.png`, and the lead is told. Nothing changes until Ben has seen it.

## NEEDS BEN (so far)

- **4 and 5:** the mock's values are taken by default, and the compares are in `build/cleanup/` for him to see both options.
- **PR 2:**
  - 18: the high pulls' legs as Glutes and Hamstrings.
  - 19: a kind he sets on an exercise he adds (option B).
  - 29: Dips leave the Bodyweight filter.
  - The set row's trash, with its picture.

## Hand-off

- 2026-12-03 09:40: plan drafted while held. Nothing built. U3 comes first on go. This file goes into PR 1's first commit, at `apex-ios/docs/plans/2026-12-03-answers-cleanup.md`.
