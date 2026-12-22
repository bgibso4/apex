# What needs you: the decisions page of 2026-12-02/03

**The page:** [the copy on claude.ai](https://claude.ai/artifact/KGoz13u9Bt9J8KHEw7M8pf), kept here as `page.html`, with its pictures in `img/` and its clips in `vid/`. It asked 33 questions and listed the phone checks.

**Ben's answers:** pasted to the lead on 2026-12-03, copied below verbatim. They are also on issues 134, 208, 119, 124, 129, 167, 152, 196, 215, 222, 236, 233 and 239.

**The work:** the clean-up, `docs/plans/2026-12-03-answers-cleanup.md`. Ben's later words win over the mock. Where he chose against the mock, the area file says so, dated, with his words.

## What each card changes

| # | Question | Ben | What it changes |
|---|---|---|---|
| 1 | A run scheduled ahead and ended before it begins | Never run | **The check failed.** `Store.lastEndedRun()` returns such a run, so Home would say it ended. Fixed in the clean-up's second PR. |
| 2 | Recovery's bars on Home: still or growing | Still | Stands: built still. |
| 3 | Evening's Time | "54 min" | Stands: built as Workout complete writes it (`SummaryStat`). |
| 4 | Evening's labels: 10 and 9 pt, or the app's 11 | "What is evening?" | The mock's 10 and 9 pt, by default. The compare goes to Ben, with what Evening is (Home's card after the day's workout). |
| 5 | Program complete's week bar: 6 pt pills 3 apart, or 8 pt 4 apart | "show me the other option" | The mock's 6 pt pills 3 apart, by default. The compare of both goes to Ben. |
| 6 | The pain check-in: after which workouts | Runs only, starting now | Not this work (seg13e). |
| 7 | A block sheet's wording | Built | Stands: the built wording, over the mock (`docs/areas/programs.md`). |
| 8 | Later dates while paused | Keep "—" | Stands. |
| 9 | Change schedule's "Rest" | The mock | 14/600, labels 18 apart. |
| 10 | Workout complete's title | The mock (26) | 26. |
| 11 | The skip-reason pill's fill | The mock | 8%. |
| 12 | Skip reasons: Apple's menu or drawn | Apple's, if alike | Stands: Apple's menu. |
| 13 | Calendar's month arrows | Keep | Stands: the system's chevrons, over the mock (`docs/areas/calendar.md`). |
| 14 | Session detail's row line and 14/400 protocol name | The mock | Both, as design values. |
| 15 | Edit session: a tap selects the field's value | Yes, and "delete a set?" | Both, in the second PR. Delete a set is a swipe today; it is made findable. |
| 16 | Session detail's PRs section | Keep (built) | Stands. |
| 17 | Note text: 14 regular or 14 medium | "Keep it consistent with the app." | One note style wherever a note is read. |
| 18 | Missing movers in body part balance | Add all | Second PR. |
| 19 | Mobility and conditioning in balance | Leave both out | Second PR. |
| 20 | A PR under one unit, "+<1" | Keep | Stands. |
| 21 | Program summary's recovery bars | Grow | Over 500 ms, as the demo. |
| 22 | Main lifts: the program's own | Main lifts only | Stands. |
| 23 | The PR count note's 11/700 | Keep | Stands. |
| 24 | Progress's Avg RPE line | 20b | Stands: confirmed in the clean-up. |
| 25 | Bars growing: one speed | 500 ms | Progress's first growth goes to 500 ms too. |
| 26 | The picked chip's tint | The mock | 13%. |
| 27 | An accessory's Weight line on a drop | Step down | Stands. |
| 28 | The Archive question | Apple's bubble; the button reads "Archive" | The exercise's name moves into the message. |
| 29 | Dips take weight | Yes | Second PR: no longer Bodyweight only. What was logged stays. |
| 30 | The A–Z index | It jumps, and drags like Contacts | Second PR. |
| 31 | New exercise's body part pills | 17 | Stands. |
| 32 | The filter's rollers 19/16/14 | The mock | 19/16/14. |
| 33 | The Stop hook past its 20 minutes | Leave it and watch | Stands. |

## From the phone checks

- **History's row press:** it takes the card press, as every card does ("We probably should align the clicks together").
- **Progress's period label:** the outgoing words clear, then the new ones fade in ("clear the outgoing one and just fade in the new one").
- **The RPE slider** ("kind of aggressive"): a side-by-side picture of the hand-built slider and the system one goes to Ben. Nothing changes until he has seen it.
- **Not this work:** Calendar's month slide (perf1) and the keyboard covering a note (seg5v).

## Ben's answers, verbatim


## Decisions
1. No: treat it as never run (no card, nothing in This week)
2. Still
3. 54 min
4. Something else — note: "What is evening? What are you even talking about?"
5. Something else — note: "You didn't show me the other option, so again, I can't recommend if I don't see the other option."
6. runs only, starting now
7. built
8. Keep "—"
9. Follow the mock
10. Follow the mock (26)
11. Follow the mock
12. Something else — note: "Don't really specify which one's which, but if the apple and drawn look very similar, we probably should just do apples menu, I think. Don't I like I don't know which one you meant by build and mock. Is one apple and one drawn or what?"
13. keep
14. Yes, follow the mock
15. Something else — note: "Yeah, this looks good. Is there a way to delete a set though? I thought I don't think we have that built. I couldn't figure out how to delete a set when editing an old session."
16. Keep the PRs section, before Notes (built)
17. Something else — note: "Keep it consistent with the app."
18. Add all
19. No, leave both out
20. Keep "+<1" (built now)
21. Grow
22. Main lifts only — note: "This is the idea here: any main lift part of the program."
23. Keep 11/700 (built)
24. 20b
25. One speed, 500 ms
26. Follow the mock
27. Step down
28. Something else — note: "I think it should be the bubble, but I actually don't know if we want to have the name of the exercise in that button. I think maybe it should be in the text of it. But you can imagine that a long exercise name might make this look kind of fucked. So I think it should just be archive in the button."
29. If yes, let Dips take weight
30. Something else — note: "Yeah, it should jump. So yes, but I think if you ever look at contacts or something, the contacts app, it's also expands them and makes them actually you can drag on the letters and stuff. It's pretty nice. It's not just tap a G, tiny little G, tap it. It's like you once you press and hold on that letter bar, you can use it nicely."
31. 17, since body part balance needs the muscles
32. Yes, follow the mock
33. Leave it and watch

## Phone checks
- Home, the collapsed bar's 20 pt wordmark: Fine
- Home, the check-in (haptics, scale, card arriving and folding): Fine
- Change schedule's Save haptic: Fine
- Live, a scroll that starts on an unrated RPE slider: Needs work — "To be honest, now that I look at it, the RPE slider is kind of aggressive. I wonder if our original RPE slider was actually better. The one we built ourselves."
- Live, the RPE slider's 6 and 10 labels: Fine
- Live, the Note sheet's keyboard and chips: Fine
- Live, Reorder's press and hold: Fine. Overruled 2026-12-22: nothing moved on his phone, and Reorder now happens in place with a handle that drags at the touch ([the record](../2026-12-22-reorder-in-place/decisions.md))
- History row's press: Needs work — "We probably should align the clicks together, right?"
- Calendar, the month slide: Needs work — "Yeah, the month slide actually does not work. I cannot slide back. I can slide forward, but when I go to slide back, it tries to just slide back to the home screen. Okay, there's no way to slide just the calendar. So it's broken."
- Session detail, swiping a set to delete against scrolling: Fine — "No, I don't think so. Not editing the session."
- Session detail, the keyboard's up / down / Done bar: Fine
- Session detail, typing a note: (no answer) — "There this is an issue. When we go to type, it moves the text box, but it doesn't move it enough. Like right now the done and arrows that are part of the keyboard are blocking the text box, so we need to move it more."
- Progress, a lift tile's line smooths from 8 sessions: Fine
- Progress, the tab's feel and chips: Fine
- Progress, the period label crossfade: Needs work — "Yeah, I don't like when they overlap halfway. I think it would be good to just maybe clear the outgoing one and just fade in the new one. Or whatever you think. But yeah, a little bit cleaner would be nicer."
- Progress, Training rising into Recent PRs' place: Fine
- Exercise detail, the est. 1RM graph's snap: Fine
- Exercise detail, the graph takes the drag: Fine
- Exercise detail, the accessory Weight graph's drag: Fine
- All exercises, the swipe to Unarchive: Fine
- All exercises, the filter sheet's haptic: Fine
