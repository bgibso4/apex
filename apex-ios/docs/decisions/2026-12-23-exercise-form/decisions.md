# The exercise form's new rows, and counting a set another way today (2026-12-23)

**Asked:** two of Ben's picks on [the catalogue page](../2026-12-22-exercise-catalogue/decisions.md). Pick 5, the form's two new rows: "Show me a mock first". Pick 4, bike, rower and air bike start as Distance, with his note: "I actually think it depends on session... is there a way to pick one or change it?" (confirmed 2026-12-23: a default per exercise, plus switching for one workout). Mocks only, no app code.

**Shown:** `page.html`, tappable phone mocks drawn from the app's tokens and its pictures (`design/mocks/exercise.edit.png`, `live.timed.png`, `exercise.main.png`). On claude.ai: https://claude.ai/artifact/GeyQia4ceJNSXxNybKL5Jc (private to Ben).

- **A · the form**, in both variants: Counted by (Reps, Time, Distance, Rounds) and Weight (None, Whole load, Added to body) as switches under Equipment, each with a helper line; Progression step follows them (pounds with weight, 5 · 10 · 15 s for Time without, no row for Distance or Rounds). On a built-in nothing is lit until he taps; the helper line says "As the library says · Distance".
  - **A1:** one set of muscle pills grouped by body part; tap once for main, twice for "also works" (a dashed ring), a third time clears.
  - **A2 (recommended):** Main muscles' pills as today's Body part, then an "Also works" row that opens the secondary pills. One meaning per tap, and the form stays short.
- **B · in a live workout**, in both variants: the switch changes only this session, never the default or the program, and only until the first set of that exercise is logged, so a session is never half time, half distance. New sets fill from the last session counted that way, else the plan if it is counted that way, else a dash.
  - **B1 (recommended):** the card's TIME or METERS heading (his heading of 2026-12-01) is a tinted chip; a tap opens "Count Rower today by" Distance / Time, with an Undo toast. Two taps. It is a control on the card before the first set, which he asked to avoid for adding sets.
  - **B2:** the switch lives in Edit sets (his pick D of 2026-12-03), beside the bins and Add set. Four taps.
- **History, either way:** on an exercise with both kinds, Exercise detail gets a Distance · Time switch at the top, opening on the default; each side has its own records and sessions, and both chart pace per 500 m, faster drawn higher (the Distance side's pace needs pick 3). History and Session detail show each session as logged. Nothing converts between time and distance.

**Picks put to Ben (recommended first):** 1 secondary muscles: A2 / A1 · 2 the switch: B1 / B2 · 3 a distance set also records how long it took (so the Distance side has a chart): yes / no, distance and a tick as today · 4 anything else on the rows: fine as drawn / his note.

**Chosen** (Ben, 2026-12-23, through the lead):

1. **A2**, Main muscles' pills and an "Also works" row.
2. **B2**, the switch inside Edit sets, hidden: "It should be very very rare this is needed since we should be able to set it up via a program... regardless, having these types of exercises editable in the sets screen would be best."
3. **A distance set records its time too, for cardio only**; other distance work (a farmer's carry, say) stays distance and a tick.
4. **The rows are fine as drawn.** He asked: "how will we identify which exercises to do this for?" The lead's answer, which is the rule: it is set per exercise in the library, so Cardio and Conditioning exercises are distance plus time and every other distance exercise is distance only; an exercise he adds himself follows the group he files it under.

So on Exercise detail's History, the Distance side charts pace only for a cardio exercise; another distance exercise's side shows its records and sessions with no pace chart.

**Designed and deferred:** A1 (tap twice) and B1 (tap the card's heading) stay on the page. Not drawn: the secondary pills as a separate sheet (A2 shows them opening in place), Rounds' set row, and Progress tab's lists.
