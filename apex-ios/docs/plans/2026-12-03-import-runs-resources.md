# The import's runs and resources (issue 234, after #269)

Ben's re-import (issue 234, the lead's comment of 07:40) left out `run_logs` (26 rows) and `exercise_resources` (2 rows) as "no home in this app". Both have one now: the Run tab's `logged_run` (#271, `v19`) and Edit exercise's Resources, `exercise_link` (#259, `v16`). Ben: "Runs didnt import so i dont have a good list to view the screen". One PR, branch `fix/ios-import-runs`. No table changes; the flat two-hour cap stays (Ben: old times are not a good metric).

## Old runs → `logged_run`

The old app's Run screen (`apex-rn/app/(tabs)/running.tsx`, `src/db/runs.ts`) wrote one row a run: `date` (the phone's local day, `2026-08-03`), `duration_min` (minutes, a fraction), `distance` (miles: the form's unit was "mi", and its stats sum it as miles), `pain_level` (0 to 10, the same scale), `pain_level_24h` (0 to 10, asked the next day), `notes`, `included_pickups`, `session_id` (the program session it was logged beside), `is_sample`.

| Old | New | How |
|---|---|---|
| `date` | `ran_on` | as is; not a day → left out (a value the tables cannot hold) |
| `distance` mi | `meters` | × the meters of a mile, a fact moved from `Measures` onto `DistanceUnit` in `Core` so both use it; none or 0 → left out, counted ("runs with no distance": the table needs one) |
| `duration_min` | `seconds` | × 60, to the nearest second; 0 or less → left out |
| `pain_level` | `pain_during` | as is; outside 0 to 10 → none, counted by field |
| `pain_level_24h` | `pain_after` | as is; the same |
| `included_pickups` | `intervals` | as is |
| `notes` | `note` | trimmed; only spaces → none |
| `session_id` | none | **no home**: a logged run stands alone. Counted by name: "run_logs.session_id: no home in this app" (rows with one) |
| `is_sample` | none | a sample row is left out, as every sample row is |
| none | `place` | the old app kept none. Default **Treadmill**, the Log a run sheet's own default. NEEDS BEN |
| none | `rpe` | none |

The id is new, as every imported record's is.

## Old resources → `exercise_link`

`exercise_resources`: `exercise_id`, `label`, `url`, `created_at` (UTC, SQLite's `datetime('now')`).

- `exercise_id` resolves as a set's does (`OldExercises`): by `OldIDs`, else a built-in's name, else an added exercise. An exercise a resource names is added even when no kept workout names it.
- `label` → `title`, `url` → `address`, trimmed; either blank → left out (blank).
- `created_at` → the link's added moment, so Resources keeps the old order; one unreadable → the import's moment.

Not counted: each old row's own `id` and `updated_at` (bookkeeping, not what he logged; every record gets new ones). A run of a day or more, or of no time, is left out as a value the table cannot hold.

**NEEDS BEN:** the old form's distance was optional, so a run logged with only a time is left out ("runs with no distance"): `logged_run` needs meters, and the table does not change here. The place of every old run is Treadmill.

## Where it goes

- `OldRecords` gains `runLogs` and `resources`. `Store+OldRecords` reads them, and both tables leave `unhomedTables`.
- `CarryOver` gains `loggedRuns: [LoggedRun]` and `links: [ExerciseLink]`, in a file of their own (`CarryOver+Runs.swift`). `Counts` gains `loggedRuns` and `links`.
- The store writes them in the import's one transaction, through the statements `saveRun` and `restoreLink` use (each extracted to a static `insert(… in:)`, as `Store+Exercises` did for added exercises). Links come after the added exercises.
- The report: a fourth line, "N runs for the Run tab · N resources". A field with no home: a new reason, `fieldNoHome("run_logs.session_id")`.

## Tests (Mac, TDD)

`CarryOverRunsTests` (Training): miles to meters; minutes to seconds; no distance left out; sample left out; pain kept, outside dropped and counted; note trimmed; session link counted; resources resolve a built-in, an old id and an added exercise (one no workout names); blank resource left out; added moment kept. `OldRecordsStoreTests`: an old file with runs and resources comes over into `loggedRuns()` and `links(of:)`, and the two tables no longer show as "no home". The report's lines.

## Then

`make affected` (no screen changes: none expected), push, review, gate, merge. Then `build/imp2/for-ben.md` updated with the re-import steps, and `make device`.

## Where I am

Built and Mac-tested (`CarryOverRunsTests`, `OldRecordsStoreTests`): `make fast` green, lint clean, `make affected` 42 passed, the review passed (its findings 1–4 taken). Next: push, PR, gate, merge, then `for-ben.md` and `make device`.
