# Review 2: the program overview (2026-11-30)

The page: [page.html](page.html), first shown at https://claude.ai/artifact/MvU2adkd9hsfFxwmAALsj7. Issue 130.

- The app looked less crisp than the mocks: investigated (`apex-ios/docs/specs/2026-11-30-crispness-investigation.md`), then aligned to the mocks (see [align to the mock](../2026-12-01-align-to-mock/decisions.md)).
- Apple's confirmation bubble for End and Pause: fine as it is.
- A program starts only on the day its week opens, chosen at Start (issue 113, option 3: "you should only be able to start on the day the program starts"). The start-date step and est. 1RM entry wait for his mocks.
- The card press still invisible on a quick tap: fixed in the device lab, his picks Depth 98%, Hold 350 ms, snaps, no dim, starts on touch.
- Sheets looked smaller (he said 95%; iOS draws a short sheet at 96%): short sheets stay short (decided 2026-12-01).
