# Judge a journey on its steps, not its launches (issue 302, Ben chose B)

Brief: the lead's `stepclock`. A journey's judged time is its time minus its launches; pictures unchanged.

## How launches are measured

From the result bundle, no code in the tests: `xcresulttool get test-results activities --test-id <id>` gives each
test's activity tree. `XCUIApplication.launch()` is an `Open <bundle id>` activity (its child `Launch …` holds the
kill of a running app, the automation session and the wait for idle). Activities carry a start time only, so an
activity ends where its next sibling starts, and the last of a list where its parent ends; the top level ends at the
test's end. Measured on backup's gate (2026-12-08): launches 4.4 to 7.8 s each.

- `sim-tests.sh` asks `test-times.py --journeys` for the journeys' ids, gets each one's activities into
  `<bundle>.activities.json` (one document a line), and passes that file to the report.
- `test-times.py TESTS_JSON SNAPSHOTS_DIR ACTIVITIES [--busy]`.

## Checkpoints

- [ ] bats first: long launches + short steps pass; steps over the limit fail; no launch activity → full time
- [ ] test-times.py, sim-tests.sh
- [ ] UI tests once (`caffeinate -is`), every journey's step time → limit (12 s unless any is over ~10 s: report)
- [ ] AGENTS.md two-limits line, keeping-it-fast.md, journeys.md if it states the limit
- [ ] PR, checks, review, gate, merge, comment + close 302, report to lead

## Notes

- Backup gate 2026-12-08: `LiveWorkoutJourneyTests/testSwapsReasonPill…` steps 13.5 s (21.3 total, 7.8 launch); next
  8.1 s. Over ~10 s: the limit is the lead's call, after a fresh run here.
