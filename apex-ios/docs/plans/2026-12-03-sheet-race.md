# A picture of a sheet waits for the sheet (brief: sheetrace)

## Where I am (parked 2026-12-03 for the Mac's restart)

- Branch `fix/ios-sheet-race`, from origin/main 8ec1fff. PR #280 is open; its pushed head is b255b19 (first version). No gate yet. CI not checked.
- Done and pushed (b255b19): `DesignedState.presentsOverScreen` (14 states, checked by a full `make affected` run, 38 passed, no reference changed), the host waits for a listed state's sheet, a not-listed state that presents fails, `SnapshotHostTests`, one line in `docs/areas/pushed-screens-and-motion.md`, the test-map row.
- Done locally, committed with this file, NOT pushed: the second agent's review, taken whole:
  1. The stub tests now go through the host's own `show(_:in:)` with a SwiftUI sheet that arrives 1 s late (`LateSheet`); reverting `presents` makes `testAListedPictureWaitsForItsLateSheet` fail.
  2. The not-listed check runs again after the picture is drawn (`failIfUnlisted`).
  3. A listed state settles once, waiting for its sheet (no second settle).
  4. The late sheet is a `.task` cancelled with its view: no stray sheet in a later test.
  The area line now says a sheet later than the drawn picture still gets past the check.
- Not yet run on the review's changes: `make affected` (it was stopped for the park), so the new SnapshotHostTests have not run on the simulator.
- Exact next step: `make affected` (every class: SnapshotHost.swift maps to ALL). If green, push, update PR #280's body (saved at `~/projects/apex/apex-ios/build/sheetrace/pr-280-body.md`; add the review's changes and the new run), merge origin/main, `make gate`, merge if green with `checks`. `live.rpe` alone, or a picture missing its sheet: stop, tell the lead.
- For the report: the two mocks perf1 saw differ (`history.filter`, `session.readKilograms`): no quick cause found (no clock, web font or saved setting in either demo; fresh Chrome profile); not fixed here.
