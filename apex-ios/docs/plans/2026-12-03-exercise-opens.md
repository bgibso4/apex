# Session detail and Program summary open Exercise detail (follow-up 2 of the 2026-12-02 export)

Branch `feat/ios-opens`, one pull request. Sources:
- `docs/decisions/2026-12-02-design-export/changes.md`: follow-up row 2 and "What the final pass changed";
- the Session detail and Program summary demos: `data-nav="exercise"` on an exercise card's heading, and on each Main lifts, est. 1RM and rep-record row, 16 rows in `summary.dc.html`. Neither demo draws a press.

## What

- **Session detail, read page:** an exercise's card pushes that exercise's Exercise detail on the path the page is on: Home's (from History), the Workout tab's, or Progress's. While Edit session is open a card opens nothing.
- **Program summary:** each Main lifts, est. 1RM and rep-record row pushes that lift's Exercise detail on Home's path.

## How

- Each row carries its `Exercise` (`SessionExerciseCard.exercise`, `LiftChange.exercise`, `RunRecords.EstimatedMax.exercise`, `RunRecords.RepRecord.exercise`).
- `SessionDetailModel.open(_ card:)` and `ProgramSummaryModel.open(_ exercise:)` call a `showExercise` closure. Whoever pushed the page sets it, as `leave` is set: `HomeModel.openSession`, `HomeModel.summary()` (both ways in: Home's cards and End program), `WorkoutModel.openSession`, `ProgressModel.openSession`.
- Home's path gains `.exercise(model, subpage)` (the shape Progress and the Workout tab use, drawn by `ExerciseDetailPages`). Its rows open Session detail on Home's path, and the bell reaches it in `HomeModel.refresh()`.
- **Press:** the card takes `.cardPress`, as every card that opens something does (Ben, 2026-11-30). The rows take `.plain`, as Exercise detail's Sessions rows do.
- No picture changes: nothing drawn changes at rest.

## Tests

- Mac: on Home's path and on the Workout tab's, the card opens the right Exercise detail (by its title); while editing nothing opens; a summary row opens its lift's over the summary.
- Journey: one tap and one assertion on the shortest journey that stands on one of these screens, if its time allows.

## NEEDS BEN

1. The demo puts the tap on the card's heading; the whole card opens here and presses as a card, since the brief says "an exercise's card".
2. The summary's rows show no chevron, as the demo's, though they open something.

## Hand-off

- Model, views and Mac tests written; `make fast` running. Next: lint, journey step, affected, review, push, gate.
- 04:50: built; Mac tests, lint and unused green. Review fixed: docs committed, tests added (Home's bell reaches the pushed Exercise detail; Progress's path; the summary End program leaves), names derived from the exercise, "on every path". Kept: `openExercise` repeated on Home, Workout and Progress (three lines each, the codebase's pattern). Journey: none fits one tap (History's and Calendar's workouts log no set; End program's summary has no workout), so the route is Mac-tested. Next: merge main, affected, push, gate.
