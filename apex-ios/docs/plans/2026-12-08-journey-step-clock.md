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

- [x] bats first: long launches + short steps pass; steps over the limit fail; no launch activity → full time
- [x] test-times.py, sim-tests.sh (local commit 57d3d1af, not pushed; limit written as 12 s, pending)
- [x] UI tests once (`caffeinate -is`), every journey's step time → limit (12 s unless any is over ~10 s: report)
- [x] AGENTS.md two-limits line, keeping-it-fast.md, journeys.md (Swap's split)
- [ ] PR, checks, review, gate, merge, comment + close 302, report to lead

## Notes

- Backup gate 2026-12-08: `LiveWorkoutJourneyTests/testSwapsReasonPill…` steps 13.5 s (21.3 total, 7.8 launch); next
  8.1 s. Over ~10 s: the limit is the lead's call, after a fresh run here.

## Measured (2026-12-08), journeys' steps, launches out

| Journey | backup gate | run 1 (first boot) | run 2 (warm) |
|---|---|---|---|
| LiveWorkout/testSwaps… | 13.5 | 10.7 | 10.7 |
| Exercises | 7.7 | 10.0 | 9.5 |
| SessionEdit | 7.9 | 8.0 | 9.0 |
| AddLink | 6.1 | 15.7 | 8.9 |
| Calendar | 6.2 | 11.3 | (under 7.6) |
| App | 5.9 | 11.2 | (under 7.6) |

Run 1: BUSY, `mac before the run: CPU 30% idle, load 276.51 · BUSY: not calm after a wait of 121 s`, the checkout's
first simulator boot (AddLink, App, Calendar ran first). Run 2: `mac before the run: CPU 38% idle, load 89.42 · BUSY:
not calm after a wait of 121 s`. Launches 4.9 to 10.4 s each in run 2. Over ~10 s: reported to the lead, waiting for
the number (brief step 3).

The lead, 2026-12-08: (a), keep 12 s; split Swaps the way #294 split Live workout, no other speed change. Done:
`testSwapsReasonPillAndCloseTakeTheirTouchesWithTheKeysUpOrDown` (the pill and ✕) and
`testSwapsSuggestedRowsTakeTheirTouchesWithTheKeysUpOrDown` (the Suggested rows and the card), same assertions.
`make steady` x10 green on a calm Mac: steps 5.6 to 9.1 s and 5.4 to 6.6 s (9.1 the first after the boot; `mac before
the run: CPU 93% idle, load 4.67 · calm` on the tenth).

**Next in line:** `ExercisesJourneyTests` at 9.5 to 10.0 s of steps, left as it is (the lead). Also near:
`WithoutProgramJourneyTests` took 10.5 s of steps in the gate on 77f4c77 (7.6 s in the warm run).

Gate on 77f4c77: green, 65 passed, `mac before the run: CPU 84% idle, load 49.93 · calm after a wait of 63 s`.
Review (second agent): PASS. Done after it: the first Swap half reopens Swap after ✕ and finds no reason kept (the
split had lost that proof); the docs no longer say a launch has none of the app's code (its idle wait is the app's
start); a comment on one run a test. Left: StartAsks' "20 s" comments (history).
