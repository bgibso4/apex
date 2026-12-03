# A picture of a sheet waits for the sheet (brief: sheetrace)

## Where I am

- Branch `fix/ios-sheet-race`, PR #280. The review's changes are committed and pushed with origin/main merged; `make affected` on them: 38 passed (the Pause journey 21.0 s over its 20 s, a journey this branch does not touch; mac before the run: CPU 78% idle, load 6.85). Main's new `preview.startAsks` opens Start's SetMax sheet, so it is listed, and so is main's `overview.accessories`, which the gate on 99ca596 caught with the not-listed check (16 states). Next: the gate on the pushed head, merge if green with `checks`.
- The two mocks perf1 saw differ (`history.filter`, `session.readKilograms`): no quick cause found (no clock, web font or saved setting in either demo; fresh Chrome profile); not fixed here.
