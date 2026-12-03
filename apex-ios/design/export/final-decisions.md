# Final pass — decisions log

Same rules as the other logs. Checklist f20: "Final pass at the end: re-check every screen against every rule" (owner 2026-11-26: "leave it for one pass over everything at the end").

## Turn 1 · 2026-12-02 · every screen against every rule
Ben (2026-12-02): "lets do it".
Applied because a locked rule already says so (gen_consistency1.py, in place on the demos; the Run generators updated too):
- km → mi: Home's check-in line and sheet (32 min · 3.4 mi, the Run tab's Tue Aug 18 run); Workout landing's run card and Logged today.
- 12px text 600 → 500: Calendar ×6, Home ×2, History ×7, Session detail ×1, Exercise detail ×2 (both demos), Run tab ×4.
- Uppercase tracking → +0.6px: date-tile weekdays (Exercise detail ×3 demos, Run rows), Home's block names (was 0.8).
- Ended sample: Program summary · ended takes Home's ended card's numbers (9 of 55, 90%, 1 PR).
- Build note: Equipment and Lift type values come from one config list.
Not touched: demo toasts and side panels; Today Card, Header Audit and Exercise Header Options demos (old explorations, unlinked).

| Id | Question | Option | Stamp |
|---|---|---|---|
| c1a | Line under a sheet title (13/400) | Helper 12/500 (Claude's pick) | Redrawn in turn 2 |
| c1b | | Keep 13/400, add to the scale | Redrawn in turn 2 |
| c2a | "/ 55" beside the 34px number (20/700) | Keep, name it on the scale (Claude's pick) | Redrawn in turn 2 |
| c2b | | Record value 15/700 | Redrawn in turn 2 |
| c3a | Tappable chips and pills at 12/600 | 12/500 (Claude's pick) | Redrawn in turn 2 |
| c3b | | Keep 600 on tappables | Redrawn in turn 2 |
| c4a | The review's eyebrows 12/700 +1.2 | Keep the review's own (Claude's pick) | Redrawn in turn 2 |
| c4b | | App eyebrow 11/700 +0.6 | Redrawn in turn 2 |

Ben (2026-12-02): “lets see mocks for each one and their alternatives”

## Turn 2 · 2026-12-02 · the four questions on their screens
Full screens from the demos, both ways, with close ups. Correction: the program pages' day markers (M T W …) aren't tappable, so they follow the 12px rule (now 12/500 on the Program Overview and Program Preview demos); question 3 is only History's filter chips.

| Id | Question | Option | Stamp |
|---|---|---|---|
| c1a | Line under a sheet title | Helper 12/500 (Claude's pick) | **Locked** |
| c1b | | 13/400, as now | Not picked |
| c2a | "/ 55" beside the sessions number | 20/700 as now, named on the scale (Claude's pick) | **Locked** |
| c2b | | Record value 15/700 | Not picked |
| c3a | History's filter chips | 12/500 (Claude's pick) | **Locked** |
| c3b | | 12/600, as now | Not picked |
| c4a | The review's eyebrows | 12/700 +1.2px, as now (Claude's pick) | **Locked** |
| c4b | | 11/700 +0.6px, the app's eyebrow | Not picked |
Ben (2026-12-02): "what are suggestions for each" (answered in chat: c1a, c2a, c3a, c4a with reasons), then "i cant even tell any of the differences so just go with what you think is best for each".
**Locked:** c1a, c2a, c3a, c4a. Applied: the title line under every sheet at 12/500 (Program Overview ×9, Program Preview ×8, the live workout's Swap ×1); History's filter chips at 12/500 (×2). README type scale: Helper covers the sheet title line; Denominator 20/700 named; 12px rule covers chips; the review's eyebrows written in as the one exception. The final pass is done.
