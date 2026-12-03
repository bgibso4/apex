**Where I am (perf1, parked 2026-12-03 for the Mac's restart):** branch `feat/ios-program-review-motion`, head 1fa842b7 (origin/main merged locally, NOT pushed; pushed head is 7cdde499). PR #281 open: no gate yet, checks not looked at. Done: r1–r5 (d10ad56a), the journey (7cdde499, steady 10/10), second agent's review: nothing blocking. Exact next step: fix its three small findings (remove the unused `review-leave-delay` token and `make generate`; `Measures.weightValue` from `public` to internal; build Stronger's hero as `sign + measures.weight(…)` so "+" is written once), `make fast`, `lint`, `build` on the merged tree, push, `make gate` once at load < 20, merge #281 on green `checks` + `mac-gate`, `make device`, report to the lead.

# The Program review (follow-up 6 of the final export; two pull requests)

**Where this stands (design1, 2026-12-03):** plan written and committed on `feat/ios-program-review`; nothing built. Waiting for the lead's go. Whoever builds it: read this, `docs/areas/program-summary.md`, `docs/areas/workout-tab.md`, `docs/areas/pushed-screens-and-motion.md`, and for PR 2 `docs/areas/journeys.md`; nothing else is needed to start.

**Sources** (all in this repo): `design/export/app/review.dc.html` (the phone page, 45 lines: line 19 is the phone, lines 23–44 the script); `design/export/Program Review Demo.dc.html` (the same with its notes); `design/export/complete-decisions.md` (Locked: 2a, the tap rule, 3c, 4a, 4c, 5a, the full white bars); `design/export/APEX README.md` line 140 (the "Program review" rule) and line 84 (its motion line); `design/export/Motion Explorations.dc.html` turn 6 (lines 32–33 and 526–552: r1 to r5, every pick locked: r1 fade, r2 rise, r3 count, r4 grow, r5 fade); `docs/decisions/2026-12-02-design-export/changes.md` ("Program review", follow-up row 6, and c4a in "What the final pass changed"). Where the demo and the README's numbers differ, the demo wins (RULES); where the design is silent, the default below, listed under NEEDS BEN.

## What it is

The last session of a program ends on Workout complete like any other; its **Done** opens the review instead of going back to the Workout tab (3c). A full-screen takeover, dark with a moss glow, no fireworks or trophy, six frames with one big thing each. Tap the right half for the next frame, the left half for the one before; nothing moves on by itself. **✕** goes Home. **View program summary** (grey on every frame, blue on the last) opens the regular Program summary, whose Back goes Home. There is no Done. Home's program-complete card stays as built.

## The screen (the demo's values; the phone is 390 × 844)

- **Ground:** `#090A0C` (the app's `background`) under a radial moss glow: `radial-gradient(80% 45% at 50% 30%, rgba(108,163,131,0.16) → 0 at 70%)`, the ellipse 80 % of the width by 45 % of the height, centred at 50 % across and 30 % down. Draw it with a `RadialGradient` scaled to an ellipse, or `EllipticalGradient` (startRadius 0, endRadiusFraction 0.7): a picture decides which matches.
- **Top, under the status bar** (54 pt): six bars in a row, 16 pt from each side, 4 pt apart, 8 pt under the status bar, each 3 pt tall with 2 pt corners; the current frame's bar and every one before it `#EDEEF0`, the rest `#EDEEF0` at 25 %. Then a row (4 pt below; 16 pt in on the left, 8 pt on the right): the title "<Program> · program review" (13/600 `#8F9098`) and a bare white ✕ (20 pt glyph, 44 × 44 tap area, no glass; 4a, 5a).
- **Frames:** each fills the screen under the header, 28 pt in at the sides and 48 pt above the bottom, its content centred vertically (a flexible space above and below), with 50 pt kept at the foot for the button.
- **Taps:** two halves, left and right, from 110 pt down to the bottom; under the button and "and N more", which take their own taps.
- **View program summary:** 28 pt in at the sides, 48 pt above the bottom, 50 pt tall, 10 pt corners, 15 pt text. On frames 1–5 transparent with `#8F9098` text at 600; on the last, `#659BC8` (accent) with `#0B0C0E` text at 700.
- **A row** (frames 2–5): name 15/600 `#EDEEF0` filling the line, a grey detail 13/400 `#8F9098`, the value 15/700 at least 44 pt wide, right-aligned, tabular figures; 11 pt above and below; a 1 pt `#20232A` rule above every row but the first; baselines aligned.
- **The eyebrow** of every frame: 12/700, +1.2 tracking, uppercase, moss `#6CA383` (c4a: the one exception to the 12 px rule, a new token `review-eyebrow`).
- **The hero** (frames 2–5): 72/800, −1.5 tracking, line height 1, tabular figures, 18 pt under the eyebrow, with a 28/700 grey (`#8F9098`) unit after it on the same baseline; under it, 8 pt down, a 14/400 grey line (line height 1.4). New tokens: `review-hero` (72/800/−1.5), `review-hero-unit` (28/700).

### The six frames, and where each number comes from

`ProgramSummary` (`ScreenModels/Summary/ProgramSummary.swift`) already works out every number; the review reads it and computes nothing of its own except where noted (each note is a small addition to `ScreenModels`, Mac-tested).

| # | Eyebrow | Big thing | Under it | Rows | From |
|---|---|---|---|---|---|
| 1 | "Program complete" | the program's name, 52/800, −1 tracking, 12 pt under the eyebrow (new token `review-name`) | "11 weeks · Aug 3 – Oct 18" (14/400 grey, 8 pt down) | the block bar, 22 pt down: one moss bar per block (6 pt tall, 3 pt corners, 4 pt apart), each as wide as its share of the weeks, its name under it (11/600 grey, 6 pt down, centred); at the foot, "Tap to continue" (13/400 `#7C7E86`, centred, 10 pt above the button's space) | the name: `progress.program.name` (as `ProgramComplete.name`); "11 weeks": `program.weekCount`; the dates: `ProgramSummary.top.dates`; the bar: `top.blocks` (each `ProgramCard.Block`: `names.first`, its width from `bars.count`; the review draws whole blocks in moss, not the weekly fill) |
| 2 | "You showed up" | sessions done, counting up: `top.done` | "/55" beside it: `top.planned`; "sessions done" under | Adherence · 95 % (`top.stats[0]`); Best streak · "sessions" · 24 (see NEEDS BEN 2); Missed · "mostly Fridays" · 3 (the count: `adherence`'s "Missed" line, `strong`; the weekday: the day `mostMissed` picks, exposed as a new `mostMissedDay: Weekday?`, written "mostly <Weekday>s"; no grey detail when none was missed more than once) | `top`, `adherence` |
| 3 | "Stronger" | the biggest gain, counting up, with " lb": `mainLifts[0]` | "Trap Bar Deadlift, 275 → 335. Your biggest jump." (`name`, `start`, `end`) | the next three main lifts: name · "245 → 295" · "+50" in moss (`mainLifts[1...3]`, `start → end`, `change`: a loss in grey, Same in white, as Program summary draws them) | `mainLifts` (sorted by change, biggest first). The count-up needs the gain as a number: add `amount: Double` to `LiftChange` beside its words (the pounds the change is, from the same subtraction) |
| 4 | "Personal records" | the count, counting up: `records.count` | "PRs this program" ("PR this program" for one) | the first three: est. 1RMs first (name · "Est. 1RM" · value), then rep records (name · "3 reps" · weight), the order Program summary lists them in (`records.estimatedMaxes`, `records.repRecords`); then a blue "and 6 more" (14/600 accent, 10 pt above and below, its own tap: 4c) that opens the rest in place under them and folds itself away. | `records`; "and N more": `records.count − 3`. Program summary's "Show all" logic (`shownRepRecords(expanded:)`) is not this: the review's first three run across both lists |
| 5 | "The extra work" | protocols met, counting up | " of 5" beside it (every protocol row); "protocols done in 75%+ of sessions" under | each protocol: name · "Pre" or "Post" · "51/52" in moss when met, grey when not | `protocols` (`ProtocolGroup`: `rows`, each `done`, `held`, `isMet`); "Pre"/"Post" from the group's `title` ("Pre-workout" → "Pre") |
| 6 | "That was Pillars" | the creed: "Mastery is a process, not a destination." 26/800, −0.3 tracking, line height 1.15 (new token `review-creed`) | "I am committed to the journey, knowing the path itself is the reward." 15/400 grey, line height 1.45 | none; View program summary is blue | the program's name |

**Rows in the sample:** frame 2 has three rows, frame 3 three, frame 4 three (and six more), frame 5 five.

**A frame with nothing to show is left out, and its bar with it** (NEEDS BEN 3): no main lift trained twice → no Stronger; no PRs → no Personal records; no protocols → no Extra work. Frames 1, 2 and 6 always show. Fewer than four PRs → no "and N more". A biggest change that is not a gain (every lift the same or lighter) → no Stronger frame.

## Where Done lands, ✕ and View program summary

- **When the review opens:** `WorkoutModel.done()` (today `showToday()`) asks `ProgramsModel` for the review first. It is given when the workout just finished was the run's **last session**: no session planned for the run is left after it (no planned day after today, and none of today's planned sessions unlogged). That rule is new (`RunProgress.isLastSessionDone`, package, Mac-tested: the last session done on its day, early, late after a missed one, with an extra workout after it). Otherwise Done is as today.
- **How it is shown:** the review covers the whole app (a full-screen presentation over `RootScreen`, not a push on the Workout tab's path), so the tab bar is hidden. The Workout tab under it goes back to today as Done does now.
- **✕** closes it and selects the Home tab, Home's path emptied.
- **View program summary** closes it, selects Home and pushes the Program summary on Home's path (the same `HomeDestination.summary` that Home's card opens, `HomeModel` line ~196), so its Back lands on Home. The summary is built from the same run, `ProgramSummaryModel(progress: active, endedOn: nil, …)`; `ProgramsModel.summary(recovery:)` today returns nil until the run is past its last week, so the review asks for the active run's summary directly (a new `ProgramsModel.review(recovery:)` giving the review's model with its summary inside).
- **Home after the review:** until the run is past its last week Home keeps today's mid-program look (no program-complete card yet; NEEDS BEN 4). Home's card is not changed.

## States (`design/states.json`, page `design/export/app/review.dc.html`)

The review is reached on the page by its own taps; the renderer taps by text, so a frame is reached by tapping the right half: `Tap to continue` on frame 1, then a row's or the hero's text on the later frames (any text in the right half; check each in `make mocks`).

| State | Reached by | PR |
|---|---|---|
| `review.program` | the page as it opens (frame 1) | 1 |
| `review.showedUp` | tap Tap to continue | 1 |
| `review.stronger` | then a tap on the right half | 1 |
| `review.records` | then again | 1 |
| `review.recordsMore` | then "and 6 more" | 1 |
| `review.extraWork` | from `review.records`, a tap on the right half | 1 |
| `review.end` | then again (the blue button) | 1 |

The count-up starts at 0 (r3); pictures are taken with motion off, so every hero shows its final number. A designed state that needs data the shared sample lacks builds it in itself (RULES); the sample's last run (Pillars, Aug 3 – Oct 18) is the demo's, so none should.

Not designed, no picture: a review with a frame left out (NEEDS BEN 3; one Mac test per rule instead).

## Motion (PR 2; the README's line 84, Motion Explorations turn 6, all Locked)

Existing tokens in `design/tokens.json` (`motion.animation`, `motion.duration`, `motion.distance`) where the value is the same; the rest are new tokens, added in PR 2. CSS `ease` is `cubic-bezier(.25,.1,.25,1)`, which is the tokens' `reveal-fade-*` curve.

| | What | Values (from the demo and turn 6) | Token |
|---|---|---|---|
| r1 | Workout complete's Done fades through to the review | Workout complete out 200 ms ease; the ground and glow in 260 ms ease after 160 ms; frame 1's content rises 12 pt and fades in over 420 ms, bezier(.2,.8,.2,1), after 360 ms | out: `reveal-fade-out` (0.2); ground: new `review-ground-in` (0.26, ease) + new duration `review-ground-delay` 0.16; rise: `rise` (0.42, .2,.8,.2,1) + distance `rise` (12) + new duration `review-first-rise-delay` 0.36 |
| r2 | each tap brings the next frame's content up | 12 pt and fade over 360 ms, bezier(.2,.8,.2,1), either direction; the bar turns white at once (the demo's .2 s colour fade on the bars) | new `review-frame-rise` (0.36, .2,.8,.2,1); distance `rise`; bars: `reveal-fade-out` (0.2) |
| r3 | the frame's hero counts up from 0 as it arrives | 700 ms, ease-out cubic (`1 − (1 − p)³`), rounding each frame; the hero only, never the rows | new `review-count` (0.7, bezier(.33,1,.68,1), the cubic ease-out); the app's number roll (`number-roll`) is not this |
| r4 | "and 6 more" opens the rest in place | the list grows to its real height over 450 ms, bezier(.25,.8,.25,1), the frame recentring with it; the six rows fade in over 320 ms ease after 140 ms; the link folds away (fades over 150 ms as its row closes) | new `review-more-open` (0.45, .25,.8,.25,1); new `review-more-rows` (0.32, ease) + new duration `review-more-rows-delay` 0.14; link: new `review-more-link-out` (0.15, ease) |
| r5 | ✕ and View program summary fade through | the review out 300 ms ease; Home or the summary in 300 ms ease after 100 ms | `reveal-fade-in` (0.3) both ways + new duration `review-leave-delay` 0.1 |
| — | View program summary turns blue on the last frame | the README says a 180 ms colour fade; the demo draws .25 s. The demo wins: 250 ms ease | new `review-button-tint` (0.25, ease) |

No Reduce Motion path (AGENTS.md: no accessibility work).

## The pull requests (each merged before the next)

1. **The screen.** `ScreenModels/Review/` (`ProgramReview`: the frames, built from `ProgramSummary`, with every rule above Mac-tested: which frames show, the first three PRs across both lists, "and N more", met protocols, "mostly Fridays", the hero numbers; `ProgramReviewModel`: the frame index, the taps, the records opened); the additions to `LiftChange` (`amount`), `ProgramSummary` (`mostMissedDay`), `RunProgress` (`isLastSessionDone`, the session streak if NEEDS BEN 2 holds); `ProgramsModel.review(recovery:)`; Done's branch in `WorkoutModel`; the full-screen presentation and its ✕ and button routing in `RootScreen`/`AppModel`; `Screens/Review/` (the views, drawn from tokens); new type tokens (`review-eyebrow`, `review-name`, `review-hero`, `review-hero-unit`, `review-creed`) through `make generate`; the seven states with mocks and pictures; no motion beyond the system's.
2. **The motion r1–r5 and a journey.** The tokens above; r1 to r5 in the views. A new short journey (never lengthen `LiveWorkoutJourneyTests`): a lab state with a run one session from its end, start and finish that session, Done, the review appears, tap through the six frames, "and N more", View program summary, Back to Home. `make steady RUNS=10` before merging.

Pictures for Ben after each: `~/projects/apex/apex-ios/build/review/`.

## NEEDS BEN (defaults taken)

1. **"The last session"** is the last one planned for the run: the review opens on its Done even when it is done before its planned day; never for a run ended early (End program) or for a workout after the last session.
2. **Best streak in sessions.** The review's mock says "24 sessions"; the app's Best streak (Home's card, Program summary) counts weeks ("wks"). The mock wins: the review counts the longest run of planned sessions done in a row (a new `RunProgress.bestSessionStreak(endingOn:)`), so it can read 24 where Program summary reads a number of weeks. Ben may want the two to agree.
3. **Frames left out** when they have nothing to show (no PRs, no protocols, no main lift gained), the bars counting only the frames shown.
4. **Home after the review**, before the run's last week is over, looks as it did (mid-program); the program-complete card comes when the week ends, as built.
5. **The button's tint** takes the demo's 250 ms over the README's 180 ms (the mock wins).

## Taken while building PR 1 (perf1, 2026-12-03)

Where building met something the plan did not foresee, the plainest reading, noted here:

- **The renderer cannot reach frames 2 to 6 by a text.** `scripts/mock-frame.html` taps only what the demo marks with a pointer cursor, and the review's two halves are marked `w-resize` and `e-resize` and show no text; the frames' text is not tappable (`pointer-events: none`). So the renderer learns two names drawn by their cursor, `right half` and `left half` (design/README.md, "Reaching a state"), and the states tap `right half`.
- **The hero's count-up in the mocks.** The demo counts the hero up on `requestAnimationFrame`, which Chrome's virtual clock barely runs, so a mock would show it near 0. The renderer runs a script's frame loop to its end, as it already gives CSS motion no length; every existing mock is rendered again and must not change.
- **Weights through `Measures`** (the lead: units, pull request 260). Program summary still writes its own pounds (follow-up 7's), so `LiftChange` and `RunRecords`' rows also carry their pounds, and the review words them through `Measures` read with the summary. The demo's rows show no unit ("275 → 335", "388"); the Stronger hero's unit is the setting's.
- **Best streak in sessions and the most-missed weekday** are worked out where the summary works out its other numbers (`ProgramSummary.bestSessionStreak`, `mostMissedDay`, from `RunProgress.bestSessionStreak(endingOn:)`), so the review still computes nothing.
- **The last session** (`RunProgress.didLastSession(_:)`): the workout did a session no workout did before it, no session is left after it (none dated today or later, nor undated, undone), and its session is dated today or later, or is the run's last-dated one (done late). A catch-up of an older missed session after the end never opens it.
- **Shown over the app, not presented.** The review is a layer over `RootScreen`'s tabs (a `ZStack`, the whole screen, the tab bar under it), not a `fullScreenCover`: the cover slides up by itself, and r1 and r5 (PR 2) are fades through; a layer is also in every picture with nothing to wait for.

## Taken while building PR 2 (perf1, 2026-12-03)

- The journey's start (NEEDS BEN): a journey launches only into a designed state or the lab, and a run one session from its end would need a new lab tool or a new state with a mock, so the journey starts on the review's first frame (`review.program`). Done opening the review stays a Mac test (`ProgramReviewWiringTests`).
- r3, the count: a number animated as data (`Animatable`, `ReviewCount`), `Story.hero(counted:)` rounding to whole numbers, on `review-count`.
- Not matched: Workout complete's own 200 ms fade out (the layer covers it from 160 ms); under r5 the summary is pushed as the system pushes it, beneath the fading layer.

## Hand-off

- Done: PR 1 merged (#274, fb3d3e0). PR 2 on `feat/ios-program-review-motion`: r1 to r5 with their tokens (d10ad56a); `ProgramReviewJourneyTests`, 10 of 10 in `make steady` (10.3 to 13.4 s).
- Next: push, PR, second agent's review, gate, merge, `make device`, report.
