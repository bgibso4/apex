# All exercises (segment 14) Implementation Plan

> **For agentic workers:** carried out by the worker that wrote it (`seg14a`), task by task, with TDD; a later worker picks up at the first unticked task. Steps use checkbox (`- [ ]`) syntax.

**Goal:** the one Exercises screen: every exercise A–Z with its last day and best, search and the roller filter, New exercise (the floating +), and Archive / Unarchive with the Archived screen.

**Architecture:** one catalogue, in `Training`: the built-in exercises (code, as today) and the exercises Ben adds (rows), each with an optional archive (a row). `ExercisesStorage` (`Training`) reads it in one read and writes an added exercise, an archive and an unarchive; `Store+Exercises.swift` implements it beside its SQL. `AllExercisesModel` (`ScreenModels/Exercises/`) makes the page from the catalogue and History's one read (`HistoryEntry.entries`) for each row's figures. Pushed from Progress's All exercises card on Progress's own path (`ProgressDestination`).

**Spec:** `design/export/app/exercises.dc.html` (All Exercises Demo) and `design/export/exercises-decisions.md`, Locked rows only; `design/README.md`, "Decided by Ben".

## Pull requests

1. **This plan, storage and the list** (read-only): v14, `ExercisesStorage`, the catalogue, the page with its sections, letter index, search and the filter sheet; Progress's card pushes it. A row has no tap until Exercise detail (`seg13a`, `feat/ios-exercise-detail`) is on `main`; the first PR after that wires it.
2. **New exercise:** the floating +, the sheet (r9a), "Already in your list" (r12a with the count), the two alerts (r10b, 19a, the system's), the write.
3. **Archive and restore:** the 56 pt Archived row (16a, 18b), the Archived screen (13a) with the swipe's Unarchive capsule (13b, 15b), Archive / Unarchive in Exercise detail's ••• once its menu exists (the system's confirmation, not red).

## Designed states

| State | Reached by | PR |
|---|---|---|
| `exercises.list` | the page as it opens | 1 |
| `exercises.filter` | tap `filter` | 1 |
| `exercises.newMatches` | the demo's `“Press”` switch: New exercise with "Press" typed, three matches and "5 more." | 2 |

Not reachable by the renderer, so no state (Mac tests hold them; NEEDS BEN lists them): the Archived screen (its row in the demo answers a tap but `make mocks` finds nothing named `Archived` to tap), New exercise empty (the + is a drawing the frame is not taught), the alerts (✓ is a drawing; they are the system's anyway).

**The fixture is History's** (`HistoryFixture`), not the demo's 48 exercises: the app's exercises are its programs'. So the picture's rows, letters and numbers differ from the mock's; the layout is what is compared.

## Storage (migration v14; v13 is `seg11a`'s)

Built-in exercises stay code (`BuiltInExercises.swift`, ids their names in lowercase with hyphens). Two tables, both `STRICT`, both with `created_at`, `updated_at` and the check between them:

```sql
CREATE TABLE exercise (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '<Stored.idShape>'),          -- a UUID, made by the app
    name TEXT NOT NULL CHECK (trim(name) <> ''),
    equipment TEXT CHECK (equipment IN ('barbell','dumbbell','cable','machine','bodyweight','kettlebell','other')),
    lift_type TEXT NOT NULL CHECK (lift_type IN ('automatic','main-lift','accessory')),
    progression_step REAL NOT NULL CHECK (progression_step IN (2.5, 5, 10)),   -- pounds
    note TEXT CHECK (note IS NULL OR trim(note) <> ''),
    created_at …, updated_at …, CHECK (updated_at >= created_at)
) STRICT;
CREATE TABLE exercise_muscle (
    exercise_id TEXT NOT NULL REFERENCES exercise(id) ON DELETE CASCADE,
    muscle TEXT NOT NULL CHECK (muscle IN (<Muscle's raw values, written out>)),
    PRIMARY KEY (exercise_id, muscle)
) STRICT;
CREATE TABLE exercise_archive (
    exercise_id TEXT PRIMARY KEY NOT NULL CHECK (<slug shape>),   -- a built-in's id or an added one's UUID
    archived_on TEXT NOT NULL CHECK (<day shape>),
    created_at …, updated_at …, CHECK (updated_at >= created_at)
) STRICT;
```

- **An added exercise's id is a UUID** (Data, "Ids"); a lowercase UUID also passes the slug check every `exercise_id` column already has, so a workout can log one with no migration of those tables. **How an existing id resolves does not change:** a workout's exercise is still its program session's; nothing added can be logged until Add exercise in the workout exists. (Told to the lead for `seg11a`.)
- **Archive is a row, not a flag** (turn 13: "archived should be an object … so that it can support things like this"): the day it was archived (a date, as `ended_on`: the row reads "Archived Jul 2"). One per exercise; Unarchive removes it. It has no `REFERENCES`: a built-in has no row to point at. Archiving twice changes nothing.
- **Muscles are their own rows**, as the app's `Muscle` (Body part balance, History's Body part); the list is written out in the `CHECK`, so a new muscle is a new migration, as skip reasons.
- Reads: `exercises()` reads every added exercise, its muscles and every archive in one read (three statements, however many rows).

## Rules taken (each a default where the design is silent; NEEDS BEN)

1. **Any exercise can be archived, built-in or added** (turn 12, Ben: "a list of all exercises that have a field archived or not"). Archiving hides it from All exercises (and from Add exercise and Swap when they exist); its history, records and Progress stay; **a program's session still lists it** (programs are code; Q3 was a proposal).
2. **The list is every built-in exercise of the app's programs** (`ProgressHistory.exerciseCount`'s set) **and every added one, not archived**, A–Z by name ignoring case, a section per first letter, `#` for a name that starts with no letter. The index down the right edge is drawn and answers no tap, as the demo draws it (`pointer-events:none`).
3. **A row:** the name; under it the last day it was logged (Progress's Recent PRs spelling: "Today", "Mon" within six days, "Oct 29") or "Not logged yet"; at the right its **best**: the heaviest weight logged ("368 lb"); for one with no weight, the most reps in a set ("15 reps"); for a timed one, the longest set ("0:45"); for a distance, the longest ("250 m"); none when not logged. The demo's numbers match the heaviest set, not an est. 1RM.
4. **Search** matches the name, ignoring case, with the filter. Nothing matching: "No exercises match this filter." (the demo's line).
5. **The filter** (r8c), the system's picker with three columns, so one band runs across them; its rows are the system's type, larger than the demo's 19/16/14 (NEEDS BEN): Body part (All, Legs, Back, Chest, Shoulders, Arms, Core: an exercise's body parts, any of them), Equipment (All, Barbell, Dumbbell, Cable, Machine, Bodyweight, Kettlebell, Other) and Lift type (All, Main lift, Accessory); one pick each, applied on ✓, Reset puts the three on All; blue icon and dot while any is not All. The lists are the demo's sample lists ("defined by a config list later").
6. **A built-in's equipment is written by hand** in `BuiltInExercises.swift`, as its muscles are; the run and protocols-like work ("Core Circuit", "Hip Mobility Flow", "Easy Run", "Sprints", "SkiErg Intervals") are Other or Bodyweight by their names.
7. **Lift type:** a built-in is a main lift when one of the app's programs has it as a main lift, else an accessory. An added one's is what the form says; Automatic is an accessory until a program holds it.
8. **New exercise (PR 2):** the form's Body part pills are the app's muscles (seventeen, `Muscle`), not the demo's ten sample pills (Back and Shoulders are groups the app splits): Body part balance then counts an added exercise. Equipment opens the standard menu. An added exercise takes a weight unless its equipment is Bodyweight, and is never timed.
9. **"Already in your list"** matches every exercise, archived included (turn 12), names starting with what is typed first, then the most recently logged; three, then "N more. Keep typing to narrow it down."; an archived one tagged "Archived". ✓ on an exact name (ignoring case) asks: active "Bench Press already exists" (Open / Add anyway), archived "Pec Deck is archived" (Unarchive / Add anyway), the system's alert.

## Tasks

- [x] **1a** v14 and `Store+Exercises.swift`: tables, `ExercisesStorage` (`exercises()`, `add`, `archive(_:on:)`, `unarchive`), migration and refusal tests.
- [x] **1b** `Exercise.equipment`, `Exercise.progressionStep` stored; built-ins' equipment; `ExerciseCatalog` (built-ins ∪ added, archives) with Mac tests.
- [x] **1c** `AllExercisesModel`: sections, rows' figures, search, filter, `.failed`; Mac tests.
- [x] **1d** (the floating + comes with PR 2, so `exercises.list` has none yet) `AllExercisesScreen` on `PushedPage`, letter index, filter sheet; `ProgressDestination`; states `exercises.list`, `exercises.filter`, picture class.
- [x] **2** New exercise (seg14b): `NewExerciseModel`, `ExerciseMatches`, `ExerciseDuplicate`, `NewExerciseSheet`, the floating +; `exercises.newMatches` recorded.
- [x] **3** Archive and restore (seg14b): the Archived row and screen, the swipe's Unarchive. Archive in Exercise detail's ••• waits for its menu (seg13c, its PR B): the store's `archive(_:on:)` is ready.

## Where it stands (seg14a, 2026-12-02, handing off at its context limit)

- Done on `feat/ios-all-exercises`, pushed, **no pull request yet**: the plan, v14 and `Store+Exercises.swift`, built-ins' equipment, `ExerciseCatalog`, `AllExercisesModel` and its page, `AllExercisesScreen` with the filter sheet, Progress's card pushing it, `exercises.list` and `exercises.filter` recorded (`make retest ONLY=ApexSnapshotTests/ExercisesPictureTests` green; compare images opened). `make fast`, `make lint` and `make build` green.
- **Why no pull request yet:** `make unused` fails on what only PR 2 and 3 use (`add`, `NewExercise`, `Exercise.note`, `archive`, `unarchive`, `ExerciseCatalog.archivedOn`, `AllExercisesPage.archivedCount`). Fold task 2 (New exercise, which uses `add` and `note`) and task 3 (Archived row and screen, which use the rest) into this branch, then open one pull request, as the lead asks (fewer, larger).
- **Migration name:** v14 is registered after v12; `seg11a` takes v13. Merge after theirs, or settle with the lead first (Data: "Two branches that each add the next migration settle the name before either merges").
- Not run yet: `make affected`, `make gate`.

## Where it stands (seg14b, 2026-12-02)

- v14 runs after main's v13. Exercise detail landed (#238): a row of the list or of the Archived screen pushes it on Progress's path; the duplicate alert's Open and Unarchive, and a tapped match, open it too.
- One pull request for the whole segment (the lead's call: fewer, larger). The journey (`ExercisesJourneyTests`) walks list, add, find, the duplicate alert: there is no Archive in the app until Exercise detail's menu, so archive and restore are held by Mac tests, not the journey.
- No mock for the Archived screen, the empty form or the alerts (the renderer cannot reach them): built from the demo's markup read by eye.

