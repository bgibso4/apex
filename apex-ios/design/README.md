# Design

Ben's design export and what is made from it. Run commands as `make -C apex-ios <target>` from the repo root.

| Path | Is |
|---|---|
| `export/` | the export as imported: the demos, the phone-only pages in `app/`, the decision logs, the notes, the design system |
| `tokens.json` | the app's design tokens, written from `export/APEX README.md`, and from the demos for a value they use that the README does not name (`card-title`, `accent-pressed`, `text-dim`, `segment-lit`, `sheet`, `bar-paused`, `pill-text`, `pill-text-picked`, `ring-planned`, `text-soft`, `stat-note`, `footnote`, `superset-rail`, `set-number`, `reveal-fade-in`, `reveal-fade-out`, `reveal-fade-delay`), and from Ben on the phone for a value he asked to change ("Decided on the phone"); `make generate` turns them into Swift |
| `states.json` | the designed states that have a reference image: state name, demo page, the switches and taps that reach it ("Reaching a state") |
| `mocks/<state>.png` | the reference images, committed: every one written by `make mocks` |

## Rules

The rules for this folder are among the hard rules in `AGENTS.md`: `export/` is never edited by hand, which file is the design system, and how the export's decisions are read. One fact belongs here only: `shots/` (the exploration screenshots, about 140 MB) is left out of git, so Explorations pages show missing images.

## Decided by Ben

What Ben has said since the export wins over it, Locked options included. The export may still draw otherwise until its next version, so a picture then differs from its mock in exactly this way.

| Date | Decision | In the app | The export says |
|---|---|---|---|
| 2026-11-29 | A week opens on Sunday (issue 111): "All my programs currently are Sundays. All the mocks, if they say Monday that's wrong, then I actually want it Sunday." | `Program.weekStart`, Sunday for his three programs and for the demos' sample programs. Every view of a week starts on the program's day: the day tiles, a week's sessions. Never a fixed value | Monday first: the day tiles `M T W T F S S` on the preview and the overview, and every week list |
| 2026-11-30 | A block's bars are as wide as its share of the weeks (issue 117). On Pillars' one-week Realization block: "these are 11-week programs and that is one week of the 11 weeks. But right now it looks like it's almost a third of the program ... It looks like it's expanded the length of the name. But that's not good." | `BlockBars`, everywhere it is drawn: every week's bar has one width (`Core.BarGroups`), and a name never sets a width. Where a block's name goes is the next row's (issue 131) | The demos give each block a least width for its name (`min-width:88px`), which their sample programs never reach |
| 2026-11-30 | A block's name sits under its own bars, in full or in a short form, or is not drawn (issue 131; option 7 of the eight drawn for him). On the name of a one-week block ended at the card's edge: "Now with a long name it looks super weird." On the options: "Yeah I think option 7 is the best. If they don't fit on super long programs I think we just drop the names." | `BlockBars` and `BlockColumns`, through `Core.BarGroups`. For each block, in this order: its full name, starting under its first bar, when the name is no wider than the block; else its short form, in the same place, when that fits; else no name. Nothing overhangs, nothing is cut with an ellipsis, and a name never sits under another block's bars. The bars are as they were: one width a week, the full width of the row. A short form is stated by the program for each block, by hand (`Program.Block.shortName`), and never made from the name in code: he was shown that dropping vowels reads oddly. His programs: Hyp, Str, Rlz. A block with none goes from its name to no name | The demos give each block a least width for its name (`min-width:88px`), so a short block is drawn wide enough for it: Summit's one-week Test is named in the mocks and has no name in the app |
| 2026-11-30 | Room under the last card above Start program (issue 117): "that last block is perfectly in line with the start program. I think there needs to be more padding there ... a little bit of space between that last block and the start program." | `PushedPage`: scrolled to its end, every pushed page stops `spacing.section-gap` above what is pinned under it: Start on the preview, the tab bar on the overview and on Programs, where the last card touched it. `StartBar`'s fade starts that same gap above the button, so the last card at rest is clear of it | The demos end a page 130 px above the screen's foot: 24 px under the top of Start, 42 px above the tab bar. The preview demo starts the fade 36 px above the button |
| 2026-11-30 | A sheet is not see-through (issue 117): "I don't think we should have it see through in the background. The liquid glass right now. I think it would be better to have this our mock." | `SheetFrame` fills the sheet with `color.sheet`, at both heights. The close button keeps its glass | "Sheets: large detent glass sheet". The demos draw the fill at 96% over a blur of the page; the token is that colour, solid |
| 2026-11-30 | A session's length is shown nowhere for now, and is not ruled out (issue 138). He corrected "no session length shown beside a session, ever": "I actually don't know if we want to be fully saying that we don't want to have any time estimations on the workout. This was something before that we considered. And it's something we might want to put back in. So ... I don't want to rule it out completely. It just requires a lot more for the program to also account for." And: "I want to reverse that no session length anywhere. That's not what I meant. I didn't want it where we were currently looking at it, but here it might make sense." | Beside a session in a week's list (the preview, the overview): no length, decided. On the Today cards (the Workout tab's and Home's): open, and nothing is built, since no program states or estimates a length (the roadmap, "Waiting on design"). The warm-up's "about 13 min" at its label stays | The overview's rows: "length or ✓ or Today". Home's and the Workout tab's Today: "6 exercises · about 55 min" |
| 2026-11-30 | Home's Program card says the program's name (issue 134): "in the program card on the homepage. It doesn't say the program name. It just says program. This is weird." | `HomeProgramCard`: the card's eyebrow is the program's name ("PILLARS") in every state that draws the card. Past the run's last week its right side says how long the program ran and when ("11 weeks · Aug 3 – Oct 18"), the line of the design's own card for a finished program (Home Explorations 13f) | A grey "Program" eyebrow (home-decisions turn 27: "Program name only in the subheader"). The Home demo names the program there only once it has ended |
| 2026-11-30 | The rest day's card is a card like the others (issue 134): "The rest day card looks a little faint ... it should be the same color as the other cards." | `RestDayCardView` on `Card`: the app's gradient, border and lighter top edge. Its text and gaps are as they were. The colour `border-quiet` went with its one use | Home Explorations 32b: "no wash · flat", a flat `#0E1013` fill with a quieter border |
| 2026-11-30 | The bar's small title is a little larger and has the line under it (issue 134): "we are able to have the apex go into the collapsed small header once we start scrolling. We might want to see if we can increase that slightly and we might want to put the subheader there as well, like the subheader being Pillars week 3 of 11 hypertrophy." He said "might" twice: the sizes are the version built for him to judge | `size.wordmark-small` is 20. `TabPage` shows the line under the large title ("Pillars · Week 3 of 11 · Hypertrophy") under the small one too, in 11/600 grey, once the page's own has scrolled under the bar (`Core.TabTitleReveal.line`), on every tab that has the line | "Home's wordmark: 34px … then 17px centered on the gear's row"; the Home demo's note on the locked header: "The subheader does not come back" |
| 2026-11-30 | A program starts on the day its week opens (issue 113). Asked whether a program whose week opens on Sunday and is started on a Wednesday should have weeks from Wednesday, a short week 1, or may only start on a Sunday: "Yeah, you should only be able to start on the day the program starts. Right where you can change a day. But should only start from the designated start date. So I guess option three." | Nothing yet. The Start step picks which such day: today if it is that day, or one ahead, never the past. Change schedule can still move the day afterwards. Start waits for his mocks of the start-date step and of a program scheduled but not begun (`docs/roadmap.md`, "Waiting on design"); until then it begins today, and a run started mid-week has its weeks from that weekday | The demos start a program on the day Start is tapped |

## Decided on the phone

Ben tries what only a phone can judge in the device lab (`AGENTS.md`, "Device lab"). What he picks there is in `tokens.json` and wins over the export, which may still say otherwise until its next version.

| Date | Decision | In `tokens.json` | The export says |
|---|---|---|---|
| 2026-11-28 | The snappy spring's bounce is 0.3 (issue 93). Judged on a row let go after a drag | `motion.animation.snappy` | "a small bounce", no number |
| 2026-11-28 | A tick pops as the demos draw it (`tickPop`): the whole circle goes from 84% to 114% of its size and back to 100% over 320 ms, and the check fades in. Not the check scaling in alone with the snappy spring, which he could barely see | `motion.scale.tick-pop-start`, `tick-pop-peak`; `motion.duration.tick-pop-rise`, `tick-pop-settle` | m10 and w1 in `motion-decisions.md`: "Check pops (snappy)" |
| 2026-11-30 | The week bars grow from the left only on a program's own screen, the preview's and the overview's top card. On Programs' cards and Home's card they are in place from the start (issue 117): "kind of a cool thing, but it might be a bit overkill. Makes the app feel a little slow ... a good animation to have on just the program detail" | No token: `BlockBars(growsIn:)`, set by the two top cards. `motion.duration.bars-after-rise` is gone with its one use | Program screens motion: "week bars grow from the left once per visit", on every card; p5 in `motion-decisions.md`: "their week bars grow in after" |
| 2026-11-30 | The Workout tab's day marker slides faster (issue 138): "switching between the days, we had the animation of moving the little white bar, which is a great animation, but it needs to be a little faster." 170 ms where it was 260 ms, the side slide's, about a third shorter, and the picked day's lit letter with it; the day's content still slides in over the side slide's 260 ms. The 170 ms is not his pick yet: it is the value built for him to judge | `motion.animation.day-marker` (the side slide's curve) | The Workout demo moves the marker over 250 ms (`left .25s`), the same curve |
| 2026-11-30 | A tapped card shows that it was tapped (issue 117): "a click of it is too quick and it just disappears right away. I don't want to slow things down. But yeah, there's no feedback on that right now." The press shows for at least 150 ms, counted from when it began to show, and the tap acts at once. The 150 ms is not his pick yet: it is the value built for him to judge (replaced on 2026-12-01, the next row) | `motion.duration.press-hold` | Locked moments: "a pressed card scales to 98% and springs back", with no least time |
| 2026-12-01 | How a tapped card presses, picked in the lab's Card press exhibit (`lab.press`) from five controls: Depth 98%, Hold 350 ms, Comes in: Snaps, Dim: None, Starts: On touch. Everywhere `CardPressStyle` is drawn (Programs, Home): the press shows the moment the finger lands (`FingerProbe`), at its whole depth in the first frame, not dimmed, for at least 350 ms from the landing, and springs back with the snappy spring. The tap still acts at once, never delayed. Because it starts on touch, a scroll that begins on a card shows the press until the finger has moved 10 pt, and a touch that stops a moving list shows it for the 350 ms with nothing pushed (the exhibit said so when he picked) | `motion.duration.press-hold` (0.35, was 0.15); `motion.scale.card-press` unchanged (0.98). Snapping in, no dim and starting on touch have no token: they are `CardPressStyle`'s own rule (`Look.ships`) | Locked moments: "a pressed card scales to 98% and springs back", with no least time, springing in, and shown when iOS says the card is pressed |

The lab's `SetTick` draws the tick this way, and its keyframes are what Ben approved: a jump to the start size, a cubic rise to the peak, a cubic settle to full size. The Workout segment builds the real tick from the same tokens and the same keyframes, in the design system, and the lab then uses that one.

## Reaching a state

A state in `states.json` names its demo page and what `make mocks` does there before the picture, each thing by the text it shows, or by what it draws when it shows none:

```json
{ "name": "preview.block", "page": "design/export/app/preview.dc.html", "taps": ["Progression", "Base"] }
```

- `clicks`: the demo's own switches, which sit outside the phone. Done first, in order.
- `taps`: what a finger would tap inside the phone (a tab, a row that opens a sheet). Done after the clicks, in order, each on the screen the one before it left.

A control that shows no text is named by what it draws, written as the design's notes write it. One such name exists, `•••`: three dots, as on the overview's menu button (an `svg` of three circles and nothing else). So a state behind that menu is reached like any other:

```json
{ "name": "overview.paused", "page": "design/export/app/program.dc.html", "taps": ["•••", "Pause program", "Pause Program"] }
```

The phone-only pages hand some taps to the app around them: the pause dialog's button and Resume program change the program's state for Home too, so the page sends the tap up and changes when the state comes back. `scripts/mock-frame.html` plays the app's part for that one message. What a page asks for that opens another screen (Browse programs, the red End Program) is not answered: a picture is of one page.

A tap lands on the one thing of that name the demo marks as answering a tap (a pointer cursor, on it or on the row around it). A screen shows the same word as a plain label too: "Base" is on the preview's top card and is a row under Blocks, and only the row is tapped. A state fails, with a message that names it and the text, when the screen has nothing to tap of that name, or more than one.

No mock is captured by hand, so `make design-import` refreshes every image.

The picture is of the screen at rest: the renderer gives the demo's CSS animations and transitions no length (`scripts/mock-frame.html` says why). Its text is drawn as a phone draws it, with the Mac's font smoothing off: left on, it drew every string about one and a half weights heavier than the CSS states and than the app draws it (2026-11-30, `docs/specs/2026-11-30-crispness-investigation.md`). A demo opened in a browser on the Mac still shows the heavier text. Each of the first seven states gave the same bytes in 60 renders out of 60 (2026-11-29), each of the overview's first four in 3 out of 3, and `overview.paused` in 4 out of 4 (2026-11-30), so for these an image git shows as changed after `make mocks` is a change in the export or in Chrome.

What the renderer does not do. A new state that meets one of these gets a picture of the wrong moment, or one that differs from run to run, and no error. So open the image of every state you add, and render it a few times: `git add` the first image, then `make mocks STATE=<name>` and `git status`, where a render that differs shows as modified.

- A drawing has to be taught. `•••` is the only one the frame knows: a back chevron, a close cross or a gear cannot be tapped until `DRAWN` in `scripts/mock-frame.html` says what each is.
- A tap the page hands to the app around it and the frame does not answer changes nothing: back, a tab of the tab bar, Browse programs, the red End Program (every `data-nav` that is not `state:…`, and every `data-navtab`). The picture is of the state before the tap.
- A tap is a click. A control that answers a press and not a click (`onPointerDown`: seven of the phone-only pages have one) does not move, and the picture is of the state before it.
- An animation a demo's script makes (`element.animate`: Home and Calendar have them) keeps its length. A state reached through one is drawn wherever Chrome has got to.

## Commands

- `make design-import ZIP=<path>` · replaces `export/`, lists what changed against git, re-renders `mocks/`.
- `make mocks [STATE=<name>]` · renders the reference images. Needs the network and Google Chrome.

## When a new export arrives

Ben gives the zip's path and never diffs anything himself. A session does the rest, on a new branch:

1. `make design-import ZIP=<path>`. It lists the files added (`??`), removed (` D`) and changed (` M`). A file marked `!!` matches an ignore rule and would never reach git: narrow the rule, never the export.
2. Read the text diffs to learn what changed. From the repo root: `git add -A apex-ios/design/export`, then `git diff --cached -- 'apex-ios/design/export/*.md'`. That covers the `*-decisions.md` logs, `inventory.md`, `APEX README.md` and the notes, new files included.
3. If the design system's values changed, update `tokens.json` and run `make generate`.
4. Open every image under `mocks/` that git shows as changed. A state that fails says why: a switch or a tap target the demo no longer has (fix `states.json`), or a demo that never rendered (check the network).
5. Open the pull request. It lists the screens affected, as follow-up work.
