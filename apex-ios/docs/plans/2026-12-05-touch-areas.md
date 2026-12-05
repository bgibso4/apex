# Touch areas: a button takes a tap on all it draws (issue 378)

Worker `hitarea`, branch `fix/ios-touch-areas`. Ben on the phone, 2026-12-05, Session detail › Edit session: "The add set button is not fully clickable. Only the rest of the button is".

## Reproduced (simulator, `session.edit`, before the fix)

Add set's element was 73 × 17 pt: its label "+ Add set". Taps on the drawn 40-pt bar at its left end, its right end, 20 pt either side of the label and 7 pt above it added nothing; a tap on the label added a set. The live card's Detail pill (104 × 44) missed taps 6 and 8 pt inside either end, and took them at its centre, 22 pt in and above the capsule.

## Cause

`AddSetButton` was a `.plain` button with its bar drawn by modifiers after it (`.frame`, then `.background`): those are not the button, so its touch area was its label. A `.contentShape` after the frame (the live pills) does not make it the button's either.

## Fix

`DrawnButtonStyle` (`Screens/DesignSystem/`): its closure draws the label, the drawing's bounds are its content shape, pressed it takes the secondary's opacity. Every button drawn from outside now draws inside it. `ButtonsDrawInsideTests` (Mac) reads `Screens` and fails on a button made larger from outside (`.frame`/`.padding`) and then drawn or given a content shape there.

## The sweep: tappable controls in `Screens` drawn larger than their label

Fixed (drawn from outside before; now `DrawnButtonStyle`):

1. Add set (`AddSetButton`: Edit session, live Edit sets, a workout without a program) · journeys tap its ends
2. Bin (`BinButton`: Edit session's set and remove-exercise bins, Edit sets' bins) · journeys tap its end
3. Swipe-revealed Delete set tile (`SwipeToTrash`) · the Mac rule
4. Live card's Detail · Swap · Note pills · `LiveWorkoutJourneyTests` taps Note near its end
5. Note sheet's chips · the Mac rule
6. Progression prompt's Undo (frame only: not seen by the rule)
7. Progress's period arrows (`PeriodControl`) · the look moved inside the label, `.plain` kept (it dims a disabled arrow, which the pictures hold) · the Mac rule
8. Recent PRs' Show all / Show fewer foot · the Mac rule
9. Exercise detail's Show all (`ShowAllFoot`) · the Mac rule
10. Program summary's records toggle · the Mac rule
11. History filter's Reset (frame only: not seen by the rule)
12. The review's "and N more" · the Mac rule
13. The review's ✕ · the Mac rule
14. Archived's Unarchive capsule · the Mac rule
15. All exercises' glass + · the Mac rule
16. The keyboard bar's Done (`DrawnButtonStyle`) and ↑ ↓ (inside the label, `.plain` kept, as 7) · the Mac rule
17. Calendar's month arrows and Today, the exercise filter's Reset, Reorder's Remove bin, the skip sheet's offer row: a frame outside a default-style button with nothing drawn (found by the review): the frame and a content shape moved into the label, the button's own style kept

Whole shape already (look drawn inside a style or the label, with a content shape where it has empty room), by reading the code:

- Named styles draw inside `makeBody`: primary, primary capsule, earned, secondary, tonal, end (Continue, Finish workout), card press (every card that opens something).
- Labels with their own content shape or fill: `SegmentSwitch`, `PickPill`, `FilterPill`, History's quick pills, `SetTick`, the week strip's days, the exercise card's name row, closed card, numbers and note line, protocol rows, the picker's rows and its new-exercise row, Suggested rows, Session detail's When rows and protocol rows, Program weeks, session rows, Progression rows, Past programs' rows and foot, Resources' rows and Add link, Est. 1RM's row, Rep records' rows, Recent PRs' rows, Exercise detail's session rows, Run's rows and Recent runs, Run's Log a run row, Program summary's rows, All exercises' rows, History filter's section titles, New exercise's match rows, the progression prompt's ✓ ✕ circles, Log a run's date chip, the review's View program summary, the lock-screen card's Log.
- Menus (Reason pill, Exercise form's menus, Rep records' pill, Settings) draw inside their labels. The bar's glass buttons (✕, ✓, •••, Filter) are the system's toolbar buttons.

Left as they are, for a fresh session if wanted:

- Calendar's day cell: its circle and dot take a tap; the empty room of the cell around them is drawn by nothing and takes none.
- The live card's rest clock (eyebrow and time) and Progress's "Show all" link: text, their tap the text's.
- Run's Trends grid: the tiles take it; the 8-pt gaps between them do not.

## Hand-off

- Done: cause, shared style, 16 sites, Mac rule, journey `SessionEditJourneyTests`, edge taps in `EditSetsJourneyTests` and `LiveWorkoutJourneyTests`, docs (`journeys.md`, `session-detail.md`, `workout-tab.md`, `pushed-screens-and-motion.md`, AGENTS.md's count).
- Done since: `make affected` green, every picture unmoved; main merged after #376; PR #380; second agent's review PASS, its five frame-only buttons fixed (17) and the scan widened; `make steady` 10/10, 11.9 to 13.5 s.
- Next: gate, merge, `make device` from origin/main, closing checklist.
