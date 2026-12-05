# Link previews: Add link's Paste fault, merge or not (2026-12-05)

**Asked:** the card "Link previews: a second Paste is ignored about 1 time in 5" on the lead's picks page ("APEX: picks waiting for you"), 2026-12-05, after the link previews pull request (#360) was parked with issue 365. Previews themselves were decided the day before (`2026-12-04-link-previews/`).

## What the page said (as Ben saw it)

> Link previews are built but **not merged and not on your phone**. Testing found a fault that only they bring: once the Add link field holds a web address and the preview row is showing, a tap on Paste is ignored about 1 time in 5. Tapping again works. A first Paste into an empty field always works, and so does ✓ (11 of 11).
>
> Ten guesses at the cause have been ruled out by counting taps. A log of every touch shows the tap reaches Apple's own Paste button untouched, and the button ignores it. The digging has stopped: the work is parked, whole and unmerged, until you pick.

Its three pictures:

- `img/lp-a.jpg`: **A** · As you designed it: the preview row and Title in the sheet.
- `img/lp-b.jpg`: **B** · The sheet as it is on your phone today: no row.
- `img/lp-res.jpg`: Either way, the preview shows on the Resources rows.

> In B the preview is fetched after ✓ and fades in on the Resources row; a title of your own is set through Edit link. Measured: B lost 0 of 44 taps.

The options: **Hold** link previews until the cause is found (marked recommended); **A**: merge as designed, with the fault written down as issue 365; **B**: no preview row in Add link; it shows on the Resources row.

## Ben's words (verbatim, from the page's "Copy my answers")

> Link previews, the Paste fault: A, merge with the fault

## Decided

**A.** Link previews merge as he designed them (APEX README, the Add link sheet: the preview row and the Title field in the sheet). The fault stays known and filed, issue 365, open. The cause is not dug for again unless he asks: ten hypotheses were ruled out (the table below).

The journey (`ExercisesJourneyTests`) no longer pastes over an address, which met the fault about 1 gate in 3: each paste is proved by a first Paste into an empty field in a sheet just opened (0 of 44 ignored). Never a re-tap, never a wait past it (`docs/areas/journeys.md`).

## Deferred

- **B, no row in Add link:** designed and measured (0 of 44), not built. It is the way out if the fault bothers him on the phone.
- **Hold:** not taken.

## The counts (from issue 365)

Each run is 44 Paste taps, on the simulator, with the UI tests' app (whose preview fetch fails after its 0.5 s wait), unless the row says otherwise. Each probe was a scratch UI test and was never committed.

| Variant | Taps lost |
|---|---|
| Previews fully off (no row, no fetch, as on main), twice | 0/44 |
| **B**: no row in Add link, fetch still running, second Paste over an address (twice) | 0/44 |
| Previews on, a **first** Paste into an empty field, a fresh sheet each time | 0/44 |
| ✓ just after a paste (fresh app per trial, 11 trials) | 0/11 |
| **As built (A)**: second Paste over an address | 5 to 12/44 (7 runs) |
| Sheet height held constant (row always shown) | 12/44 |
| Address row its own Equatable view | 8/44 |
| Sheet not redrawn when the fetch lands | 9/44 |
| No spinner | 9/44 |
| Title text held constant | 12/44 |
| No Title field (row with the tile only) | 5/44 |
| keyboardForm order kept at [.address] | 10/44 |
| Row fully static, model still fetching | 9/44 |
| Submit label held at .done | 9/44 |
| The system Paste in its own always-equal view | 7/44 |
| Sheet scrolling disabled (`scrollDisabled`) | 4/44 (no touch log; it came before the logger) |
| **No scroll view above Paste at all** (content in a VStack) | 9/44 |

The touch log (a passive recognizer on the window) found kept and lost taps identical: every touch is hit-tested to `UIPasteControl`, the same recognizers see it and end in the same states, nothing cancels or claims it. The full findings are on issue 365 and PR #360.
