# Runs everywhere: History, Calendar, Session detail, Program summary

**Goal:** a run logged on the Run tab shows on the four screens that leave it out today, each as the design draws it,
all through one rule: the README's last "Data rules" bullet (cardio goes with the day's session).

**Ben asked for it** (through the lead, 2026-12-03). Known decisions, not reopened: a run always has a distance; an
Easy Run inside a workout stays as it is (an exercise, never a logged run); a run inside a program session is not
built (none of Ben's programs prescribe one).

## Where I am

Not started. Plan only (2026-12-03). PR A first; PR B starts on top of A's branch while A's CI runs.

## Sources

- `design/export/APEX README.md:146`, "Data rules", last bullet (owner 2026-11-25): cardio on a day with a session goes
  with that session (History folds it into the row, Calendar shows it on the card); two sessions: the first of the
  day, unless one has that cardio prescribed, then that one; cardio on a day with no session keeps its own row; any
  cardio, not only runs.
- `history-decisions.md:21` (rows: "cardio keeps distance and time"), `:24` (Locked "Cardio": attached, "Run · 3.1 mi
  · 28 min", "must never show twice"), `:155–157` (two sessions, any cardio). `History Demo.dc.html` (the reference
  build, locked config `OPTSD`, `:386`: `g: 'progblock'`, `r: 'glance'`, `c: 'attach'`, `lean: true`).
- `calendar-decisions.md:24` (rest days show "a run, if any"), `:25`, `:30` (Locked "Grid cells": one grey cardio dot
  = cardio logged; no planned dot; one dot whatever the activity), `:68` (1a amended with the dot). `Calendar
  Demo.dc.html`.
- `session-decisions.md:27–28` (Locked: That day = recovery, sleep, strain plus cardio that day, distance and time,
  not edited here), `:94` (turn 3: one row per cardio activity; none = no rows), `:171` (Locked 10b: no Whoop data =
  dashes, the cardio row stays; no Whoop and no cardio hides the card). `Session Detail Demo.dc.html:22`.
- `summary-decisions.md:27` (Locked page order: … Personal records · Cardio · Recovery …), `:31` (Cardio and Recovery
  separate), `:81` (Cardio: runs, distance, time and pace, longest). `Program Summary Demo.dc.html:26`.
- The existing mocks already draw runs: `design/mocks/history.list.png` (a "Run" row Sun Sep 20, "Run · 3.0 mi · 30
  min" under Run + Hips), the `calendar.*` mocks (dots on Jul 26, Aug 9, 14, 16), `session.read` (the Run row),
  `summary.finished` / `summary.ended` (Cardio). Our pictures lack them because the fixtures log no runs.
- Plans read for shape: `2026-12-03-run-tab.md`, `2026-12-01-history.md`, `2026-12-02-calendar.md`,
  `2026-12-02-program-summary.md` (item 2, "Cardio left out until cardio is logged": this plan supersedes it).

## What the design draws

**Calendar** (`Calendar Demo.dc.html`)
- The dot: `:52`, a 4 × 4 pt capsule (`width:4px;height:4px;border-radius:999px`) centred in the 7 pt row under the
  circle (`gap:3px`), `:234` drawn when the day has a run, `background:#8F9098` (token `text-secondary`). Drawn on any
  day with a run: done, rest, today. The day-circle marks are being re-mocked: build this, expect a small follow-up.
- The run line: `:66` (a day with no workout: the one card) and `:71` (a done day: inside the session card, after its
  line, before the recovery footer): `<span color:#EDEEF0>Run</span> · 4.2 mi · 41 min`, 13/600 `#8F9098`,
  `margin-top:4px`; `:252` the text `${mi} mi · ${t} min`. `:286` `runs: i ? [] : runs`: on two-session days only the
  first card carries it (the fold rule). One line per run (`sc-for`).
- Rest + run (`:213` chip "Rest + run", Sun Aug 16): the card titled "Rest day", no line, the run line, no recovery,
  not a button (`cardTap` only for planned days). Run day (chip "Run day", Fri Aug 14): the done Run + Hips card
  with "Run · 3.2 mi · 30 min" under its line. The run line opens nothing in 1a (no `onClick` on it; its `tap` is only
  used by the unpicked 1e).

**History** (`History Demo.dc.html`)
- Folded: `:65` a third line under the row, `<span #EDEEF0>Run</span> · 3.1 mi · 28 min`, 12/500 `#8F9098`;
  `:418–420` only `runs[0]` is drawn (a second run that day is not shown: NEEDS BEN 3).
- Own row (`:298–299`, `:415`): a day with no session and a run: one row per run, title "Run" (white), its second
  line "4.2 mi · 41 min" where a session has its sets, the date on the right, no time, no PR; tap: "Opens the run".
- Its group: by its date's program (`:268` `prog: inP ? 'Pillars' : 'Foundations'`), so a run row sits in the card
  of the program and block its date falls in (the mock's Sun Sep 20 run under "Strength · Sep 7").
- Count: `:464` with `lean` the group says "35 sessions": sessions only, runs not counted.
- Runs pill (`:402`): own run rows, run-kind sessions, and sessions with a run folded in. Filters (`:403–406`): Body
  part, Session and Exercise never keep a run row; Program keeps it (it has the date's program). Search: unstated
  (`:476` "a session name or a lift"). Show N sessions (`nSess`) counts run rows too.
- A missed session (not drawn in the locked `lean` build) drops its day's run (`:291`); ours has no missed rows, so
  that day's run gets its own row, which is what the rule says.

**Session detail** (`Session Detail Demo.dc.html:22`): in the That day card, under the thirds, a 40 pt row after a
hairline: "Run" 14/600 `#EDEEF0` on the left, "3.1 mi · 28 min" 13 `#8F9098` on the right; one row per cardio
(turn 3). No tap. 10b: with no recovery numbers the thirds read "–" and the row stays; with neither, no card.

**Program summary** (`Program Summary Demo.dc.html:26`): section "Cardio" after Personal records, before Recovery;
one card, three `min-height:44px` rows, label 13/600 white left, value 13/600 grey with its first part white:
**Runs** "**11** · 37.9 mi", **Time** "**6 h 12 m** · avg 9:49 /mi", **Longest** "**5.2 mi** · Oct 11". The same in
the Ended demo. Exactly `ProgramSummary.Line`'s shape (label, strong, rest), as Adherence draws it.

## The shared rule

**`CardioFold`** (new, `Training/CardioFold.swift`; Training because it is a data rule of the domain, beside
`LoggedRun`, and both ScreenModels and its tests reach it): made from finished workouts and logged runs.
- `init(runs: [LoggedRun], workouts: [WorkoutRecord])`: groups runs by `day`; for each day keeps the workout that
  started first (`startedAt`, then its id), by `WorkoutRecord.day` (its own zone, as History's date).
- `func runs(with workout: WorkoutRecord) -> [LoggedRun]`: the day's runs when `workout` is that day's first, else
  none. In the order logged (the read's order, oldest first).
- `var ownDays: [LoggedRun]`: runs on a day with no finished workout, newest first.
- "Prescribed in it" has nothing to match today: no session can prescribe a logged run, so the first workout always
  wins. The doc comment says where that check goes once a session can carry cardio (a `prescribes` test on the
  day's workouts, ahead of "first"), and nothing more is built (YAGNI).
- A run counts once: every run is in exactly one of `runs(with:)` (over the day's first workout) or `ownDays`. The
  fold is made over the whole read, before any pill, search or filter, so narrowing never moves a run to another row.

**`CardioLine`** (new, `ScreenModels/CardioLine.swift`): one run in words, for History, Calendar and Session detail:
`kind` "Run" (the only cardio there is: Settings' Cardio focus has only Running) and `detail` "3.1 mi · 28 min"
(`Measures.distanceWithUnit`, minutes rounded, at least 1, as `WorkoutRecord`'s minutes). `init(_ run:, measures:)`.

**Program summary does not call the fold**, and that is the code's argument, not an omission: the summary counts the
run's runs, and where each one shows (folded or own row) does not change whether it counts. It takes every run dated
from the run's first day to the summary's last day (`ProgramSummary`'s `last`: ended day, planned last day, or today).

## PR A: History and Calendar, with the rule

Branch `feat/ios-runs-history-calendar`. Test first in every task; `make fast` green after each.

1. **`CardioFold`** + `Tests/TrainingTests/CardioFoldTests.swift`: no runs; a run on a workout's day goes with it; two
   workouts that day → the earlier one (started first, whichever was logged first); two runs on one day both go with
   it; a run on a day with no workout is own-day; a workout just after midnight in its zone counts for that day; every
   run lands exactly once.
2. **`CardioLine`** + `Tests/ScreenModelsTests/CardioLineTests.swift`: "3.1 mi · 28 min"; km setting "5.0 km · 28
   min"; 29 s → "1 min"; 28:30 → "29 min" (rounded half up, as minutes elsewhere).
3. **History's model.** `HistoryModel`'s storage becomes `HistoryStorage & RunLogStorage & UnitsStorage` (the
   app passes `AppStorage`; `ProgramsModel.history()` unchanged). One read: entries, runs, measures.
   - New `HistoryItem` (`ScreenModels/History/`): `.workout(HistoryEntry, cardio: [LoggedRun])` or `.run(LoggedRun)`,
     with `day`, newest first (a run row before the workouts of an earlier day; on a day with workouts it never
     appears alone). `HistoryEntry.entries` stays as is (Calendar, Progress, Summary use it).
   - Its group: a workout's run, as now; a run row's, the run whose days hold its day (first day to `endedOn`, or
     to today for the run the app is on); else the latest run started before it; with none, the oldest run
     (NEEDS BEN 2). `HistoryGroup.groups(of:)` takes items; its count stays sessions only.
   - `HistoryRow`: `runID: UUID?` (an own run row; `workoutID` nil), `cardio: [CardioLine]` (folded; one line each,
     NEEDS BEN 3). A run row: title "Run", `sets` "4.2 mi · 41 min", no records, no Moved, no time.
   - `QuickPill.keeps` takes an item: Runs keeps run rows, `.run` sessions and workouts with cardio; PRs, Upper,
     Lower never keep a run row. `HistoryFilter`: Body part, Session, Exercise never keep a run row; Program keeps
     it by its group's program. Search: a run row matches its title "Run" (NEEDS BEN 4).
   - `.noHistory` only with no workout and no run. `showLabel` counts the items shown, as the demo's `nSess`.
   - `open(_ row:)`: a run row calls `openRun(id)` (set by whoever pushed History, as `openSession`).
   - Tests `Tests/ScreenModelsTests/HistoryCardioTests.swift`: folded line on the right row; two sessions → the
     first; own row placed by date between workouts; grouped in the run its date falls in; count unchanged; Runs
     pill; PRs pill drops a folded run with its session and keeps no run row; filter; search "run"; only runs →
     groups, not `.noHistory`; a failing runs read → `.failed` (`FailingStorage.failsRunsRead`).
4. **Calendar's model.** `CalendarModel`'s storage adds `RunLogStorage` (already has Units). Same read as now plus
   `loggedRuns()` and measures, one `CardioFold` per read.
   - `CalendarDay.hasCardio: Bool` (any run that date, whatever the mark).
   - `CalendarDayCard.cardio: [CardioLine]`: a done day's first card holds the fold's runs (`runs(with:)`), the
     "Same day" card none; a day with no workout puts its runs on its one card (rest, today, planned, missed).
   - Range: `first` is the month of the earliest workout or run (a run before the first workout can be reached).
   - Tests `Tests/ScreenModelsTests/CalendarCardioTests.swift`: dot on a done day, a rest day, today; none without;
     done day's line; two sessions → the first card only; rest + run card ("Rest day", no line, the run, no recovery,
     no button); a run before any workout widens the range; a failing runs read → `.failed`.
5. **Views.** `CalendarDayCell`: the dot in the existing 7 pt row (`Capsule`, 4 × 4, `Tokens.Color.textSecondary`;
   the `dotRow` comment updated). `CalendarDayCardView`: each `CardioLine` after the line, before the footer, as
   `Text("\(kind) · …")` with the kind in `text`, 13/600 `textSecondary`, `padding(.top, 4)` (the line's token).
   New shared view `CardioLineText` in `Screens/DesignSystem/` (or beside History's row) used by both screens, the
   font given by each (13/600 Calendar, 12/500 History). `HistoryRowView`: the cardio lines as the row's third line;
   a run row is the same row (title, second line, date).
6. **Opening a run from History.** The run's detail sheet (the Run tab's `RunDetailSheet`, with its ••• Edit run and
   Delete run) is today presented by `RunScreen` from `RunModel`. Smallest change that keeps one presentation: move
   the Run tab's sheets (`RunSheet`, the delete dialog) from `RunScreen` into a `runSheets(model:)` modifier applied
   once at the app's root, and add `RunModel.show(_ id:)` (reads if stale, then `open`). `AppModel` wires History's
   `openRun` (on Home's and on the Workout tab's paths) to it. RunScreen's u3/u4 motion reads `isSheetUp`; keep that
   reading `model.logging`/`model.detail`, unchanged. If the move fights the motion code, stop, ship rows that open
   nothing, and list it (rule 8). Test: `RunModel.show` on a stale model reads and opens; History's run row calls
   `openRun` with its id (`HistoryCardioTests`).
7. **Fixtures and states.** `HistoryFixture.writeRuns(into:through:missed:)` (TestSupport): the demos' runs through
   the real store, called only by `history()`, `calendar()` and the summary states (not by Progress's or Exercise
   detail's, whose pictures must not move): the demo's Friday run on each Run + Hips day done (`3 + (dd % 3) × 0.1` mi,
   `28 + dd % 4` min) and its `RUNS` (JS months count from 0: Jul 26, Aug 9, Aug 16, Sep 6, Sep 20). None on a missed
   day. Check the sample's Friday is Run + Hips (`SamplePrograms.swift:283`); if not, date them on its run day.
   - New states (`design/states.json`, page `design/export/app/calendar.dc.html`, `make mocks`):
     `calendar.runDay` (`"clicks": ["Run day"]`, Fri Aug 14) and `calendar.restRun` (`"clicks": ["Rest + run"]`, Sun
     Aug 16); `DesignedState.calendarRunDay`, `.calendarRestRun`, in the calendar list (`DesignedState.swift:137`) and
     `pickedInCalendar` (`HistoryFixture.swift:373`).
   - References re-recorded, each named in its commit: every `CalendarPictureTests` state (dots now drawn, as their
     mocks), `HistoryPictureTests/state.history-list.png` and `history-filter` (run rows and lines, as the mock).
8. **Test map** (`scripts/test-map.txt`): `Packages/ApexKit/Sources/ScreenModels/CardioLine.swift HistoryPictureTests
   HistoryJourneyTests CalendarPictureTests CalendarJourneyTests SessionPictureTests SummaryPictureTests`; the
   shared view's file the same classes; `Screens/Run/` and `ScreenModels/Run/` rows gain `HistoryJourneyTests` (the
   root sheets). `Training/` and `TestSupport/` are ALL already.
9. **Journeys.** No journey's text changes: History's and Calendar's start from `-FreshData` with no run. No new
   journey (the fold is Mac-tested). `RunJourneyTests` walks the detail sheet after the move: `make retest` it.
10. **Docs.** `docs/areas/history.md`: replace "No cardio row and no folded run line" with the folded line, own rows,
   their group, pill and filter rules. `docs/areas/calendar.md`: the dot and the run line (drop both "No cardio dot"
   sentences). `docs/areas/map.md`: `CardioFold`, `CardioLine`. Roadmap's "Calendar, Home and History follow-ups":
   cardio done.

## PR B: Session detail and Program summary

Branch `feat/ios-runs-detail-summary`, on PR A. The two screens share nothing but `CardioLine`, so one PR.

1. **Session detail's model.** `SessionDetailModel`'s storage adds `RunLogStorage & HistoryStorage` (the app passes
   `AppStorage`, `HomeModel.sessionDetail(_:)`). `read()`: `loggedRuns()`; only when a run falls on the workout's day,
   `history()` for that day's finished workouts and `CardioFold` over them (a day with no run reads nothing more; no
   store change, so `docs/areas/data.md` is untouched).
   - `SessionDetailPage.cardio: [CardioLine]`, and the card's rule moves to the page: `showsThatDay` when
     `thatDay != nil || !cardio.isEmpty`; the thirds read "–" (`RunProgress.undated`) with no recovery (10b).
     `ThatDay` itself stays recovery only (Calendar's footer reads it, and must still vanish with no recovery).
   - Tests `Tests/ScreenModelsTests/SessionDetailCardioTests.swift`: a run that day → one row; two → two; the second
     workout of a two-workout day → none; no recovery + a run → dashes + row; neither → no card; km setting; a
     failing runs read → `.failed`; the doc comment at `SessionDetailPage.swift:29` rewritten.
2. **Session detail's view.** `ThatDayCard`: under the thirds, each `CardioLine` as a 40 pt row after a `Hairline`,
   kind 14/600 `text`, detail 13 `textSecondary` trailing; its "left out until cardio" comment goes. Not a button.
3. **Program summary's model.** `ProgramSummaryModel`'s storage adds `RunLogStorage`. `ProgramSummary.cardio:
   [Line]` (empty: section hidden, NEEDS BEN 6), from the runs dated `run.startedOn ... last`:
   Runs (`"\(count)"`, `" · \(distanceWithUnit(total))"`), Time (`SummaryStat.time(minutes:)` of the total,
   `" · avg \(paceWithUnit(total seconds, total meters))"`), Longest (`distanceWithUnit`, `" · \(day.monthAndDay)"`;
   a tie goes to the later). Tests `Tests/ScreenModelsTests/ProgramSummaryCardioTests.swift`: the three lines; a run
   before the first day or after the ended day is out; kilometres; none → empty; a failing runs read → the page fails.
4. **Program summary's view.** `ProgramSummaryScreen`: "Cardio" (`SectionLabel`) and a card of `SummaryRow`s between
   Personal records and Recovery, as Adherence draws its lines; the "Cardio waits" comment goes.
5. **Fixtures and states.** No new state: the mocks already draw it. `session.read`'s fixture logs the demo's run on
   its day (3.1 mi, 28 min); the summary states call `HistoryFixture.writeRuns`. Re-recorded, named in the commits:
   `SessionPictureTests/state.session-read.png`, `session-readKilograms` (km), `session-edit` only if the card
   shows under the form (it should not: check), `SummaryPictureTests` `summary-finished`, `summary-ended`,
   `summary-kilograms`, `summary-recordsExpanded`; `ReviewPictureTests` only if a frame draws the Cardio section
   (`DesignedState+Review` writes the same fixture: call `writeRuns` there only if its mock shows runs).
6. **Test map:** `ScreenModels/Session/` and `Screens/Session/` rows already hold `SessionPictureTests`; Summary's
   rows `SummaryPictureTests` and `ReviewPictureTests`. Nothing new beyond PR A's `CardioLine` row.
7. **Journeys:** none changes (fresh data, no runs; `EndProgramJourneyTests` sees no Cardio section, hidden).
8. **Docs.** `docs/areas/session-detail.md` (drop "No cardio row until cardio is logged"; the row and 10b),
   `docs/areas/program-summary.md` (drop "Cardio waits until cardio is logged"; the section and what counts),
   `docs/plans/2026-12-02-program-summary.md` item 2 marked superseded by this plan.

Both PRs: `make build`, `make fast`, `make lint`, `make affected`; `make compare` for `calendar.runDay`,
`calendar.restRun`, `history.list`, `session.read`, `summary.finished`, the images opened and listed.

## NEEDS BEN

1. **Calendar's day marks** are being re-mocked: the dot is built as drawn now (4 × 4, grey, under the circle);
   expect a follow-up when the new mock lands.
2. **A run on a day no program run holds** (between programs, before the first): default, the group of the latest
   run started before it, else the oldest group. The demo never has one (its runs all fall in Foundations or Pillars).
3. **Two runs on one session's day**: the History demo folds only the first (`:420`); Calendar draws every one, and
   Session detail one row each. Default: History shows one line per run too, so a run never disappears.
4. **Search and a run row**: unstated. Default: a run row matches "Run" (its title), nothing else.
5. **That day with no recovery source at all** (WHOOP not connected): 10b's dashes plus the Run row, as drawn.
   Default as drawn; the plainer alternative is the Run row alone.
6. **Program summary with no run logged in the program**: default, no Cardio section (as Recovery with no number).
7. **Which runs a program counts**: default, every run dated from its first day to its last (or ended) day, folded
   or not.
8. **A History run row's tap**: the demo says "Opens the run"; built as the Run tab's detail sheet over History, with
   its ••• Edit and Delete. Calendar's run line and Session detail's row open nothing, as drawn.
