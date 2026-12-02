# Segment 7 · Home, the rest of its states

> **For agentic workers:** REQUIRED SUB-SKILL: use `superpowers:executing-plans` to carry this out task by task. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Home's Today place gains the three states the roadmap names that need no new table: Resume (a workout in progress), the evening card (a workout finished today) and the program-complete card (a run past its last week). The check-in, which needs one, is written up for the worker after.

**Architecture:** each state is a value made in `ScreenModels/Home/` from the one read `ProgramsModel` already makes (`activeProgress`, `openWorkout`), drawn by a view in `Screens/Home/`. `TodayCard` gains `.resume` and `.evening`; the celebration card is a value of its own on `HomeRun`, above Up next. What a card's tap does stays the model's (`HomeModel.primary(of:)`, `open(_:)`), so a Mac test holds each wiring.

**Tech:** Swift, SwiftUI, the existing `Training` rules (`WorkoutSummary`, `HistoryEntry`). No migration, no package.

## Where the design is

The Home Demo (`design/export/app/home.dc.html`) has switches only for Active, Paused and Ended, and the check-in. None of the three states here has a switch, so **none is a designed state**: no `design/states.json` line, no mock, no picture test, as the rest day and Up next before them (AGENTS.md, "Home"). Their designs are the Home Explorations' locked turns, and Mac tests hold them. When the demo gains a switch, each is one line in `states.json` and one `DesignedState` case.

| State | Design | What it shows |
|---|---|---|
| Resume | 10a (Locked), bar 11a ii (Locked), action 20c (primary alone) | Eyebrow "In progress · Started 8:12"; the session's name; "Exercise 3 of 6 · Trap Bar Deadlift · 19:24" (elapsed, ticking); one segment per exercise: done grey, current blue, the rest the track; **Resume Workout**, blue, no secondary |
| Evening | 13c (Locked, "lighter stats"), 20e (card tap, no button), earned grammar (turn 13) | Centered moss eyebrow "✓ Session complete"; the session's name, large; "Thursday, Aug 20"; Time · Sets · PR at 17 pt/600 neutral; moss border at about 40%, static faint moss glow (earned cards only, turn 32). The whole card opens the workout's Session detail. Expires at midnight (turn 1, M5) |
| Program complete | 13f (structure Locked), owner call on 14 (phase bar + Adherence · PRs · Best streak), 15a (same moss for every finish), bar 19b and 17a | Above Up next: "✓ Program complete", the program's name at 32 pt, "11 weeks · Aug 3 – Oct 18", the program's bar (19b: one segment a week up to 16 weeks, a bar a block beyond; names under blocks up to 4, a row below for 5+; deloads 3 pt), filled moss by each week's share done; Adherence · PRs · Best streak. Its tap opens the Program summary (segment 15), not built: no tap until then |

Where they meet what is built:
- The evening card replaces the workout card for the day; This week already turns today moss (`hasWorkout(on:)`), as 13c draws it.
- Up next stays as built; the celebration card goes above it in Today's place (13f).
- Recovery, This week and the Program card stay in every state (Locked: "Identical 6a in every Home state").

## Rules taken (defaults where the design is silent: NEEDS BEN)

1. **Resume wins Today's place** whenever a workout is open, whatever the day and whatever the run's state otherwise says (paused, a rest day, another day's session). The Workout tab already shows that workout live; Home says the same thing.
2. **Resume Workout opens the Workout tab** (where the live workout is), the way Start Workout does.
3. **"Exercise 3 of 6"** counts the session's exercises, not its warm-up or other protocol rows; the current one is the first not yet done, where done is what the live workout's closed card already means. All done: "All 6 exercises logged" in place of the name (no design; the live demo's "all logged" state). Supersets count each member.
4. **Elapsed** is from the workout's start, as the live workout's clock counts it (`CardClock`'s rule), ticking on screen; past an hour "1:04:12".
5. **The evening card shows for a workout of the run finished today** (by the day it started, where he was), and only when no session dated today is still undone; two sessions today with one done keeps the workout card for the other. Two finished today: the later one. Midnight ends it (the next read is the next day).
6. **Evening's stats** are Workout complete's numbers (`WorkoutSummary`): Time as "54:12"-style is the demo's; the app writes Time as Workout complete does ("54 min", "1 h 23 m") so one workout never reads two ways. Sets is sets logged; PR is the count, label "PR" for one and "PRs" otherwise.
7. **Program complete's numbers:** Adherence = sessions done of those the run dated, as a whole percent; PRs = every PR set in the run's workouts (History's rule, each workout judged against what came before); Best streak = the most weeks in a row with every dated session done, "6 wks" ("1 wk"). A program of one block has no names under the bar (turn 16).
8. **The celebration card is not a button** until the Program summary exists; no pressed look.
9. **(7b) The card waits for the run's history.** It shows only once the run's finished workouts are read (`runHistory`), so not while a workout is open, and a workout of a program this build lacks costs it (logged), as it costs the evening card; a read that fails is Home's failure.
10. **(7b) The bar is `BlockBars`** (the app's program bar: 8 pt, deloads 4 pt, corners 2), filled from the left in moss, where 15a draws 6 pt pills with 3 pt deloads; one bar for every program picture. Past 16 weeks one bar a block, and a names row for 5 blocks or more (19b): not built, as no program has either (as `BlockColumns`).
11. **(7b) "PR" for one, "PRs" otherwise**, and "1 wk", as the evening card writes them; the design writes "PRs" under "4".

## Data each needs

- **Resume:** `ProgramsModel.openWorkout` (already read), its session from the run's program, the sets logged so far. No new read.
- **Evening:** the run's finished workouts (`RunProgress.workouts`, already read) for today's; its summary needs lift histories to count PRs. Read `storage.history()` only on a day a workout of the run finished (one more read, not every launch).
- **Program complete:** the run's finished workouts and their PRs: `storage.history()`'s entries for this run, read only once the run is finished.

## What is out

- The check-in (below), Calendar's tap on This week (segment 10), the Program summary (segment 15), the program-complete takeover (open with Ben, roadmap "Waiting on design").
- Any session length on these cards.

## Pull requests

- [x] **7a-1 · Resume.** `TodayCard.resume(ResumeCard)`; `ResumeCard` (eyebrow, title, progress line, segments, start moment); `ResumeCardView` on `Card`, its bar, `Resume Workout` through `HomeModel.primary(of:)`; `HomeTopCard` gains its case so the card fades in. Mac tests: `ResumeCardTests` (each line, the count rule, all done, the segments), `HomeModelTests` (resume wins over paused and rest; the button opens the Workout tab).
- [x] **7a-2 · Evening.** `TodayCard.evening(EveningCard)`, after paused and Up next, before the workout card; `EveningCardView` (13c on `Card(isEarned:)`, the whole card a `cardPress` button through `HomeModel.primary(of:)` → `openSession`); its numbers from History's own entries (`ProgramsModel.runHistory`, `HistoryEntry.entries` over `history()`, read only on a day a workout of the run finished), so the PR rule has one home; Time shared with Workout complete (`SummaryStat.time(minutes:)`); type tokens `earned-title` (24/800) and `earned-stat` (17/600) from 13c. `EarnedCard` waits for 7b, its second use. Mac tests: `HomeEveningTests`.
- [x] **7b · Program complete.** `HomeRun.celebration: ProgramComplete?`; the 19b bar (reuse `BlockBars`/`WeekBar` with `share(ofWeek:endingOn:)`); the three stats. Mac tests: adherence, streak, PRs; the card only past the last week.

Each: `make fast`, `make lint`, `make affected`, a second agent's review, `make gate`, merge per AGENTS.md. A journey is not added (Home's journeys stay as they are), so `make steady` is not owed.

## The check-in, for the worker after (needs migration v12, after seg9e's v11)

From home-decisions turns 21 and 29 and the Home Demo's check-in switch:
- **One module, two questions, one at a time, run first.** Run: "How's the pain today?" 0 to 10, due 18 to 48 h after a run that has no delayed rating, program-independent; a neutral scale (no traffic-light gradient), no default. Week: "How did the week feel?" 1 to 5, due after the week's last scheduled session.
- **21b picked:** a neutral slider, no thumb until touched, a hero numeral. Save is moss (an earned action, turn 20). "Not now" secondary.
- **29b picked:** the card sits above Today (Locked card order: Check-in → Today → Recovery → Week → Program), drawn "Check-in · Run 2 days ago". The demo: the whole card opens a sheet; Save collapses the card; Not now, the handle or the scrim close the sheet and the card stays until the 48 h window ends. Motion: a one-shot pulse on arrival (turn 32: "one brief pulse may announce something newly due").
- The Home Demo's default state shows the check-in: when it is built, `home.workoutDay`'s mock may need the check-in switch off, or a `home.checkIn` state added with the switch on. Check the mock before recording.
- Needs: a table for the answers (v12), the run's workouts with a "run" kind (the Easy Run is still a planned time and a tick, decision 7), so what counts as "a run" is a question for Ben before it is built.

### Built (2026-12-02, branch `feat/ios-home-checkin`)

- **Data:** migration `v12`, `workout_pain` (the pain 0 to 10, `rated_at` + `rated_zone`, one a finished workout, changed in place, removed with the workout by Discard and Delete through `removeWorkouts`). `CheckInStorage` in `Training` (`latestFinishedWorkout()`, `ratePain(_:ofWorkout:at:in:)`), in `AppStorage`; `Store+Pains.swift`. `PainCheckIn.isDue(at:)` holds the window, Mac-tested at 18 h and 48 h.
- **Model:** `CheckInModel` (made by `ProgramsModel.checkIn()`, held by `HomeModel`, read in `HomeModel.refresh()`): the card or nil, the sheet open, the value picked, `ask()`, `pick(_:)`, `save()`, `notNow()`. `CheckInCard` holds the words. `HomeCheckInTests`.
- **Screens:** `CheckInCardView` on `Card(isDue:)`, in `GrowsOpen` above Today (new `openDelay`/`closeDelay`); `CheckInSheet` on `SheetFrame(title: nil)`; `PainScale`; `PrimaryButtonStyle.earned`. Tokens added: `accent-wash`, `accent-edge`, `sheet-heading`, `check-in-pulse` (animation and distance), `check-in-after-rise`, `check-in-pulse-delay`, `check-in-collapse-delay`.
- **Designed states:** `home.workoutDay`, `home.paused` and `home.noProgram` now show the card (Tuesday's session done at 5:30 pm in 32 minutes, the clock at the demo's 7:52), as their mocks do; references re-recorded.
- **Defaults taken (NEEDS BEN):** (1) it asks about the latest finished workout of any run, since the app logs no runs (issue 208); (2) due 18 h to 48 h after its end, a newer finished workout superseding it; kept shown while a workout is open; (3) words: "Tue’s <session> · <time>", "Check-in · Workout yesterday / today / n days ago", "Tue, Aug 18 · <session> · <time>"; no distance (none is logged); (4) a window that opens while the app sits open shows at the next read; (5) a read that fails is Home's failure; a workout of a program or session this build lacks costs only the card, logged. The height opens over the locked 440 ms and collapses over 320 (motion-decisions, Home), and the sheet `home.checkIn` is a designed state.
- **The week question** ("How did the week feel?" 1 to 5) is not built: the design calls the module "two questions, one at a time, run first", and only the pain question was in this segment's brief.

## What did not go as planned

- **Worker `seg7a` (2026-12-02) wrote this plan and stopped at its context limit before any code.** No pull request is built. The next worker starts at 7a-1 on branch `feat/ios-home-remaining-states` (this plan is its only commit) and runs `make -C apex-ios setup` first.
- Where to start reading the code: `ScreenModels/Home/TodayCard.swift` (the four cases and their order), `HomeRun.swift`, `ActionCard.swift`, `HomeModel.swift` (`program`, `topCard`, `primary(of:)`, `sessionDetail(_:)`); `ProgramsModel.openWorkout` and `liveWorkout(maxes:ended:)` (the open workout is already in Home's one read); `WorkoutComplete.swift` and `Training/WorkoutSummary.swift` (Time, PRs, Sets for the evening card); `HistoryRow.swift` and `HistoryEntry.entries` (PRs judged against what came before, for the run's PR count); `RunProgress.share(ofWeek:endingOn:)` and `WeekBar.Fill.logged` (the ended card's moss columns, for the celebration bar); `Card(isEarned:)` (the earned card Workout complete already draws).
- Session detail is built (`HomeDestination.sessionDetail`), so the evening card's tap is live from 7a-2.
- The designs were read from Home Explorations by rendering turns 10, 11, 13 and 14 alone in headless Chrome (the head of the file, lines 1 to 31, plus the option's lines; anchors `id="10a"` etc.). Turn 15 and 19b were read from `home-decisions.md` only.
- **7a-2's review (#211)** found: a history read that threw left the run on the model (`activeProgress`, `openWorkout`) though the screen showed the failure; a workout of a program this build lacks, in any run, failed all of Home for the card; the whole history read again on every set's write during a second workout that day; no fade into the card. Each fixed with a test that fails without it (`HomeEveningTests`), and the later-of-two rule pinned.
