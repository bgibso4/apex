# Design

Ben's design export and what is made from it. Run commands as `make -C apex-ios <target>` from the repo root.

| Path | Is |
|---|---|
| `export/` | the export as imported: the demos, the phone-only pages in `app/`, the decision logs, the notes, the design system |
| `tokens.json` | the app's design tokens, written from `export/APEX README.md`, and from the demos for a value they use that the README does not name (`card-title`, `accent-pressed`, `text-dim`, `segment-lit`); `make generate` turns them into Swift |
| `states.json` | the designed states that have a reference image: state name, demo page, the switches that reach it |
| `mocks/<state>.png` | the reference images, committed: written by `make mocks`, or captured by hand ("Captured by hand") |

## Rules

The rules for this folder are among the hard rules in `AGENTS.md`: `export/` is never edited by hand, which file is the design system, and how the export's decisions are read. One fact belongs here only: `shots/` (the exploration screenshots, about 140 MB) is left out of git, so Explorations pages show missing images.

## Decided by Ben

What Ben has said since the export wins over it, Locked options included. The export may still draw otherwise until its next version, so a picture then differs from its mock in exactly this way.

| Date | Decision | In the app | The export says |
|---|---|---|---|
| 2026-11-29 | A week opens on Sunday (issue 111): "All my programs currently are Sundays. All the mocks, if they say Monday that's wrong, then I actually want it Sunday." | `Program.weekStart`, Sunday for his three programs and for the demos' sample programs. Every view of a week starts on the program's day: the day tiles, a week's sessions. Never a fixed value | Monday first: the day tiles `M T W T F S S` on the preview and the overview, and every week list |

## Decided on the phone

Ben tries what only a phone can judge in the device lab (`AGENTS.md`, "Device lab"). What he picks there is in `tokens.json` and wins over the export, which may still say otherwise until its next version.

| Date | Decision | In `tokens.json` | The export says |
|---|---|---|---|
| 2026-11-28 | The snappy spring's bounce is 0.3 (issue 93). Judged on a row let go after a drag | `motion.animation.snappy` | "a small bounce", no number |
| 2026-11-28 | A tick pops as the demos draw it (`tickPop`): the whole circle goes from 84% to 114% of its size and back to 100% over 320 ms, and the check fades in. Not the check scaling in alone with the snappy spring, which he could barely see | `motion.scale.tick-pop-start`, `tick-pop-peak`; `motion.duration.tick-pop-rise`, `tick-pop-settle` | m10 and w1 in `motion-decisions.md`: "Check pops (snappy)" |

The lab's `SetTick` draws the tick this way, and its keyframes are what Ben approved: a jump to the start size, a cubic rise to the peak, a cubic settle to full size. The Workout segment builds the real tick from the same tokens and the same keyframes, in the design system, and the lab then uses that one.

## Captured by hand

`make mocks` clicks a demo's own switches, which sit outside the phone. A state reached by a tap inside the phone (a tab, a row that opens a sheet) is captured by hand: its image is in `mocks/`, it is not in `states.json`, and neither `make mocks` nor `make design-import` refreshes it. After a new export, capture these again.

| State | Demo | Taps inside the phone |
|---|---|---|
| `preview.progression` | `export/app/preview.dc.html` | Progression |
| `preview.lift` | the same | Progression, then the Back Squat row |
| `preview.block` | the same | Progression, then the Base row under Blocks |

How: a copy of `scripts/mock-frame.html` whose `switchNamed` takes the last visible element with the text inside `[data-screen-label]` where the script takes the first outside it, served beside the demo and loaded by the same Chrome call as `scripts/render-mocks.py` makes (390 × 844 at 3×). Teaching the renderer a `taps` list would make these three ordinary states.

## Commands

- `make design-import ZIP=<path>` · replaces `export/`, lists what changed against git, re-renders `mocks/`.
- `make mocks [STATE=<name>]` · renders the reference images. Needs the network and Google Chrome.

## When a new export arrives

Ben gives the zip's path and never diffs anything himself. A session does the rest, on a new branch:

1. `make design-import ZIP=<path>`. It lists the files added (`??`), removed (` D`) and changed (` M`). A file marked `!!` matches an ignore rule and would never reach git: narrow the rule, never the export.
2. Read the text diffs to learn what changed. From the repo root: `git add -A apex-ios/design/export`, then `git diff --cached -- 'apex-ios/design/export/*.md'`. That covers the `*-decisions.md` logs, `inventory.md`, `APEX README.md` and the notes, new files included.
3. If the design system's values changed, update `tokens.json` and run `make generate`.
4. Open every image under `mocks/` that git shows as changed. A state that fails says why: a switch the demo no longer has (fix `states.json`), or a demo that never rendered (check the network).
5. Open the pull request. It lists the screens affected, as follow-up work.
