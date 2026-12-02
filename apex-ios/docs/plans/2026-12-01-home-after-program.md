# Home after a program has ended

Worker `homefix2`, 2026-12-01. Ben, 2026-12-01: "When there's no program started, you should be able to see the calendar and the program card ... if you've never done a program maybe you wouldn't see that card, but if you have a historical program you should."

The design is the Home demo's `Ended` switch (`design/export/app/home.dc.html`, `psEnded`; home-decisions turns 14 and 15, 19a), which is already the mock of `home.noProgram`: No Active Program on top naming what ended, Recovery, This week, then the ended program's card at the foot.

## What is built

- **Storage.** `ProgramsStorage.lastEndedRun()` gives the whole run that ended last (`EndedRun.run`: its pauses and chosen week days, read as `currentRun()` reads them), its last day, and its finished workouts, in one read. Nothing new is stored; no migration.
- **`ProgramsModel.lastEnded`** holds that run's `RunProgress` on today with its workouts (`EndedProgram`), for a program this build has; the Workout tab still reads only its line.
- **`HomeProgram`** is `.active(HomeRun)`, `.ended(HomeEndedRun)` (No Active Program with what ended), or `.none` (no program has ever ended, or the one that did is not in this build).
- **This week** for an ended run: `WeekStripDay.week(of:planned:meaning: .date)` with the run's sessions on or before its last day only. A day a workout was done is moss; a planned day behind today with nothing logged is dashed; nothing after the last day is ringed; today has its blue ring.
- **The ended program's card** (`HomeProgramCard`): the program's name, "Ended Aug 20" at the right, a column per week filled in moss from the foot by the share of that week's sessions done, on the `border` track (the demo's `#20232A`).

## Rules taken (NEEDS BEN)

1. **The card's tap does nothing**, and it shows no press, until the Program summary exists (segment 15), as the Recovery card that opens nothing.
2. **A week's share** is its sessions done over its sessions due: those dated on or before the last day, plus any done anyway. A week with none due is an empty track. The demo's sample fills the week the run ended in to `done / planned` of the whole week; "adherence counts up to the day it ended" (its note) is read as the due ones only.
3. **This week opens History**, as it does with a program active, until Calendar (segment 10).
4. **A run that ended long ago** still shows This week (the calendar's week today, from the weekday its weeks opened on) and its card; nothing of it falls in the week.
5. **The line under the wordmark** says nothing, as the demo's (`subheader: ''`).
6. **The Workout tab** is unchanged: No Active Program alone.
7. The mock's Check-in card is a later segment's; the mock's week opens on Monday where Ben's open on Sunday.

## Tasks

1. Store: `EndedRun` carries the run and its workouts; tests first (`EndedRunTests`).
2. ScreenModels: `RunProgress.share(ofWeek:endedOn:)`, `WeekBar.Fill.logged`, `ProgramCard` for an ended run, `HomeEndedRun`, `HomeProgram.ended`; tests first.
3. Screens: Home draws This week and the card for `.ended`; `BlockColumns` draws a share.
4. The picture `home.noProgram` re-recorded; `make compare`; AGENTS.md "Home".
