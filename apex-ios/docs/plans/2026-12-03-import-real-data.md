# The old records import, after Ben's first real import

Issue 234. Ben imported his real Export Backup on 2026-12-02 night (read 5 programs · 138 sessions · 2389 sets; wrote 3 runs · 132 workouts · 2305 sets) and found four faults. One pull request, `fix/ios-import-real-data`, in the order below. His data never enters the repo: every test uses made-up rows shaped like the old schema (`CarryOverTests+Rows.swift`, `OldRecordsStoreTests`). Line numbers are of `origin/main` at af44f49.

## 1. A planned day never logged shows as a rest day

Ben: "April 19th, 2026, that was supposed to be an athletic powering conditioning, but I didn't do it and it says just rest day." April 19, 2026 is a Sunday: Functional Athlete's "Athletic Power & Conditioning" (`FunctionalAthleteSessions.swift:13–16`), in the imported Functional Athlete run, which ended before Pillars started.

**Cause: Calendar, not the import.** Calendar takes its planned days from the run the app is on alone: `CalendarModel.read()` sets `planned = source.progress?.planned ?? [:]` (`CalendarModel.swift:134`), where `progress` is the active run (`:132`). A day of an ended run with nothing logged then has no plan: the grid's cell falls to `.none` (`:180–184`, the `planned[day] != nil` branch needs the active run) and its card to "Rest day" (`:206–207`). The import's side holds: the run starts on `activated_date` (`CarryOver.swift:186`), and a run's sessions sit on their weekdays from its start (`ProgramRun+Weeks.swift`), as the old app planned them, by weekday. A test below holds that too, so the cause is proven on both sides rather than assumed.

Calendar already knows every earlier run with a workout: it reads History (`:135–137`, `storage.history()`, whose `RunHistory` carries `endedOn`) and names those runs' programs and blocks (`labels(of:)`, `:252–263`).

**Failing tests first** (Mac, `Tests/ScreenModelsTests/CalendarModelTests.swift`):
- An ended run (started, a workout done in week 1, ended in week 3, another program active now): its planned day in week 2 with no workout that date is `.notLogged` in the grid, and its card is the session's name with "Not logged", not "Rest day", and opens nothing.
- The same run's planned days after its last day are `.none` (nothing after an ended run's last day is ringed, as Home's ended This week: `HomeEndedRun.swift:22`).
- With no program active and an ended run (Ben's state after the import if the active run is ended), the same holds.
- `CarryOverTests`: a made-up old database with a Functional Athlete row activated on a Sunday, its Sunday session of week 1 done and of week 2 never logged: the run's `RunProgress.planned` holds week 2's Sunday with that session. This proves the import places the day; it is expected to pass at once (it guards the import's side).

**Fix.** `CalendarModel` builds its plan from every run it knows: the run the app is on as now, plus each ended run of History's read, as `RunProgress(run:of:on:workouts:)` with its planned days kept to those on or before its `endedOn` (Home's ended rule, the same filter). The plan by day carries which run's progress it came from, so `isNotLogged(plannedOn:)` and the card's eyebrow are that run's (an earlier run's day is headed by its program's name, the rule the done cards already follow: `eyebrow(of:)`, `:224–230`). A run with no workout is not in History and stays unplanned (none come from the import: a run is written only with its workouts). The other places a day is drawn: Home's This week and the Workout tab show the run the app is on or the last ended one (already right), Program summary counts its Missed from the run itself (`RunProgress.missed(endingOn:)`): only Calendar was wrong. `docs/areas/calendar.md` gains the sentence: an ended run's planned days are drawn as the run the app is on's are, up to its last day.

## 2. Durations that cannot be true

Ben: "some of these durations are like 72 hours". **Decided by Ben (2026-12-02 night): cap at two hours** ("yeah just cap at 2. when we import into the actual app we will do some more messaging").

**Cause.** `CarryOver.swift:242`: `finishedAt: max(finish, start)`: a finish is kept however late. The old app had no way to edit its end, so a forgotten Finish became a workout days long.

**Failing tests first** (`CarryOverTests`):
- A session finished 72 h after its start comes over starting at its start and finishing exactly two hours after it; its sets keep their own moments.
- A session of 1 h 59 m, and one of exactly 2 h, come over unchanged.
- The report counts the capped ones: `CarryOverReport.capped == 1` and a line "1 workout capped at two hours" (`CarryOverReportTests` or in `CarryOverTests`).
- `OldRecordsStoreTests`: the capped workout is written (no table check refuses a set logged after its workout's end: `schema.sql` checks only `finished_at >= started_at`).
- Session detail's edit on such a workout (`Tests/ScreenModelsTests/SessionEditTests.swift`): an imported workout capped at 2 h, its Duration set to 1 h 10 m and saved, reads back 1 h 10 m. Ben can correct one by hand.

**Fix.** One named place: `CarryOver.longestWorkout` (`Duration.seconds(2 * 60 * 60)`, its comment citing Ben's words and that the cutover import will revisit it). `finishedAt = min(max(finish, start), start + longestWorkout)`, counted in `Counts`-like `capped`, reported after the Wrote lines. No migration, no state for an unknown duration.

## 3. Exercises this build does not have

Real report: jump_lunges, lat_pulldowns_machine, leg_extension, 3 rows each, left out as `.exerciseNotHere` (`CarryOver.swift:314–316`, `:363–365`, `:380–382`).

**Cause.** `OldIDs.exercises` (`OldIDs.swift:25`) is the only way an old id reaches an exercise, and the import was written before added exercises existed (v14, #242). The old `exercises` table is not read at all, only counted as having no home (`Store+OldRecords.swift:99–100`).

**Failing tests first:**
- `CarryOverTests`: an old set of `leg_extension`, with the old `exercises` row `{id: leg_extension, name: Leg Extension, type: accessory, muscle_groups: ["quads"], weight_increment: 5}`, comes over: the fit lists one added exercise (that name, quads, accessory, a 5 lb step, no equipment) and the set's `exerciseID` is that exercise's id. Its RPE, note and progression come over the same way.
- An old id with sets but no row in the old `exercises` table comes over named from its id ("jump_lunges" → "Jump Lunges"), with no muscles.
- An old exercise whose name (ignoring case) is a built-in's maps to the built-in, never to a second exercise of that name.
- Each added exercise is made once, however many sets name it.
- `OldRecordsStoreTests`: after the import, `ExercisesStorage.exercises()` lists it, and History's read finds its sets.

**Fix.**
- `Store+OldRecords.swift`: read the old `exercises` table into `OldRecords.exercises` (id, name, type, muscle groups as JSON text, weight increment) and take `"exercises"` out of `unhomedTables`.
- `CarryOver`: an old exercise id `OldIDs` does not map, with rows that would come over, becomes a `CarryOver.AddedExercise` (an id made by the import, lowercase UUID as the store's own adds, through an id maker the tests replace; and an `ExerciseFields`, #259 renamed `NewExercise`). Its muscles go through a table written out in `OldIDs.muscles`: the old app's words to this app's `Muscle` (quads, glutes, hamstrings, calves, adductors, hip_flexors and hips → hip flexors, lats, upper_back and traps → upper back, lower_back, chest and upper_chest, rear_delts, lateral_delts → side delts, shoulders → front and side delts, back → lats and upper back, legs → quads, glutes and hamstrings, triceps, biceps, grip → forearms, core; ankles, abductors, full_body, cardio and coordination have no muscle here and are dropped). The old type `main` → main lift, `accessory` → accessory, else automatic. The step is the old `weight_increment` when it is 2.5, 5 or 10, else 5. Equipment: none (the old app kept none).
- `Store+OldRecords.swift` writes the added exercises (and their muscles) in the same transaction, before the sets, with the same SQL as `Store.add(_:)` (one shared helper in `Store+Exercises.swift`, not a copy).
- Old library rows nothing logged are counted ("old library exercises not needed"), as the 57 are now.
- If seg13e's Edit exercise (v16) is on main when this is built, the added rows fit its columns; nothing here depends on it.

## 4. The report names what it leaves out

Ben: "i dont know what run this was."

**Cause.** `CarryOverReport.LeftOut.programNotHere` and `.neverStarted` are bare counts (`CarryOverReport.swift:9–11`, `:49–50`), dropped in `CarryOver.swift:158–166` with nothing of the row kept.

**Failing tests first** (`CarryOverTests`): an old program row "Functional Athlete — v2" (a program this build lacks), activated 2026-03-02, completed 2026-04-10, holding 6 sessions, gives the line "Left out a run of Functional Athlete — v2 · Mar 2 – Apr 10, 2026 · 6 sessions (a program this build does not have)"; a row never activated named "Pillars — Hypertrophy" gives "Left out Pillars — Hypertrophy · never started (not brought over)". A run with no completed date reads its last session's day, and one with no sessions says "0 sessions".

**Fix.** The two cases carry what Ben needs to know the run: `programNotHere(LeftOutRun)` (the old name, first day, last day, session count) and `neverStarted(name:)`, each its own line in `lines`. The sessions and rows they held stay counted under "rows of a run or session left out", as now.

## 5. The lab's Old records screen

`OldRecordsExhibit` draws `OldRecordsModel.lines`, which are the report's (`OldRecordsExhibit.swift:52`): the new lines show with no view change. `OldRecordsModelTests` gains a test that a report with a capped workout, an added exercise and a named run shows those lines. The Wrote lines gain "· N exercises added".

## Not in this PR

exercise_resources (seg13e's Resources), run_logs (the Run tab), daily_health (Whoop, segment 16).

## Defaults taken (NEEDS BEN, listed in the report)

- Muscles of an added exercise from the old words (the table above); old words with no muscle here are dropped.
- An added exercise has no equipment, and its name is the old library's as written ("Lat Pulldowns - Machine").
- An old exercise whose name is a built-in's maps to the built-in.
- Calendar draws an ended run's planned days up to its last day only.
- An old exercise with no row in the old library is named from its id ("jump_lunges" → "Jump Lunges"), Automatic, no muscles; two old exercises of one name become one added exercise.
- Old library rows no kept workout names are counted as "old library exercises not needed" (they were "exercises: no home").
- A left-out run with no end date reads its last session's day.

## What Ben does to import again

In APEX Dev: Device lab › Sample history › Empty the database, then Device lab › Old records › pick the Export Backup.

## Hand-off

- Done, all on Mac tests (`make fast` green, `make lint` clean): plan (73c9e87); item 1, Calendar draws ended runs' plans (5aa9607); origin/main merged (#259); item 2, the two-hour cap (a3e446e); item 3, added exercises (6d6d9c7: `OldExercises`, `OldIDs.muscles`, the shared `Store.insert(_:id:changed:in:)`; `.exerciseNotHere` is gone, every old id resolves; `.libraryNotNeeded` replaces `noHome("exercises")`); items 4 and 5, named left-out lines and the lab test (de4d637).
- Not yet run: the simulator (lead's turn): `make affected`, a designed state for Calendar's ended-run day with its data inside the state, pictures, the gate. Then PR (NEEDS BEN: the defaults above), second-agent review, `make unused`, `make device`.
- Items 3 to 5's tests were written before their code, but run once with it, so their red was not seen.
