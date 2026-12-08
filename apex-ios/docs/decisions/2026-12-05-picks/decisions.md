# The picks page of 5 December: the design pass's five, the wordmark pixel, link previews, and a workout without a program (2026-12-05)

**Asked:** three cards on the lead's picks page ("APEX: picks waiting for you", on claude.ai, private to Ben), each with pictures at phone width (in `img/`):

- **The design consistency pass** (issue 375): every designed screen compared with its mock; five differences his to call.
  1. "Calendar ›" on Home's This week card: `px-week-app.jpg` (as built: the whole card opens Calendar), `px-week-mock.jpg` (one mock draws it).
  2. A run of exactly 3 miles: `px-run-app.jpg` ("3 mi"), `px-run-mock.jpg` ("3.0 mi").
  3. A weighted pull-up's planned load: `px-pull-app.jpg` (a percentage), `px-pull-mock.jpg` (added weight, "+29 lb").
  4. Add exercise's search words: `px-search-app.jpg` ("Search exercises"), `px-search-mock.jpg` ("Search 340 exercises").
  5. The list under Swap's Suggested: `px-swap-app.jpg` (as built: lettered cards). Options: flat rows like Add exercise, lettered cards, or nothing until he searches (the mock draws nothing). No picture of the flat rows was shown.
- **Home's small wordmark moved one pixel** (#371): `bt-zoom.jpg`, 4× zoom, before above and after below.
- **Link previews, the Paste fault** (PR #360, issue 365): no picture.
- **A workout without a program, three differences from mock 4a** (#355, issue 363): `np-app.jpg` (as built), `np-mock.jpg` (the mock he picked from): Swap, the empty cells, the words.

**Ben's answers, 2026-12-05 about 08:20** (the page's "Copy my answers", verbatim):

```
APEX picks
This week card, Calendar ›: Leave it off
A run of exactly 3 miles: 3.0 mi
Weighted pull-up, planned load: Added weight, +29 lb
Add exercise, search words: Search exercises
Swap, the list under Suggested: Flat rows
Note on the five differences: [note: I need to see a mock showing the alternative first though]
Home’s small wordmark, one pixel: Fine
Link previews, the Paste fault: A, merge with the fault
Workout without a program, Swap: Show Swap, as the mock
Workout without a program, empty cells: A dash, as the mock
Workout without a program, the words: Never done, as built
```

About 08:45, in chat, on the lead's reading that the note is about Swap's list: "Sounds good and yeah that's what I meant for the alternative".

**What each led to:**

| His line | What it led to |
|---|---|
| This week card, Calendar ›: Leave it off | No change: the whole card opens Calendar. |
| A run of exactly 3 miles: 3.0 mi | Built in this PR: `Measures` writes a run's distance always to one decimal ("3.0 mi", "5.0 km"): History's run line, the Runs list and its months, the run sheet, Home's check-in, the notification, Program summary, the trends. A lift's weight keeps dropping ".0". |
| Weighted pull-up, planned load: Added weight, +29 lb | A real job (the app has no idea of added weight): a plan first, a session of its own. |
| Add exercise, search words: Search exercises | No change. |
| Swap, the list under Suggested: Flat rows | Drawn on branch `feat/ios-swap-flat-rows`, then shown as a demo (below, 2026-12-07); built in #396. |
| Note: I need to see a mock showing the alternative first though | Read as the note on Swap's list (confirmed by him at 08:45): the picture above. |
| Home's small wordmark, one pixel: Fine | No change: the re-recorded reference stands. |
| Link previews, the Paste fault: A, merge with the fault | PR #360 resumed as designed, with the Paste fault filed (issue 365). |
| Workout without a program, Swap: Show Swap, as the mock | Built in this PR: every added exercise offers Swap while nothing of it is logged; Swap replaces it in its place (below). |
| Workout without a program, empty cells: A dash, as the mock | Built in this PR: a dim "–" in every live card's weight or reps cell still to fill in. |
| Workout without a program, the words: Never done, as built | No change. |

**Swap with no planned exercise behind it** (the worker's reading of "Show Swap, as the mock: replace this exercise with another", the option's own words):

- Swap on an added exercise replaces it: the one picked takes its place in the order, planned as Add exercise plans it (its last time's sets, or one set never done without a program, three in a program's workout), and the first leaves the workout with what it had written (its sets not logged, its count, a timer). Offered only while nothing of it is logged, as Swap anywhere; the store refuses it once a set is.
- No Undo swap, Swapped tag or "for …" line: nothing planned stands behind it. The card offers Swap again.
- The sheet is Swap's ("Swap for today", Suggested by the exercise's muscles, the list), with no Add reason pill: a reason is kept to say why a planned exercise was not done, and none was planned.
- Its line: **"Back Squat leaves this workout"** in place of "Back Squat stays in the program", which does not fit (NEEDS BEN: the lead's words).
- It falls out for an exercise added to a program's workout too, so it is offered there as well (the bin in Reorder still takes one away).
- No migration: the change rewrites the add's own row of `workout_change`.

**Not shown, defaults taken (NEEDS BEN):** the sheet's line above; no reason pill on such a swap; the dash is dim (the mock's) on the row that is next too; a program's accessory with no weight yet reads the dash as well, as every cell still to fill in.

**Designed, deferred:** "Nothing under Suggested until I search", the mock's own, set aside for flat rows.

## The demo of 7 December: all flat rows

**Asked:** the lead's scrollable demo of the Swap sheet (`swapdemo.html` here; the same three views as pictures in `img/`), with three switches: **All cards** (`img/swapdemo-cards.jpg`: Suggested in a card of its own, every exercise below it in cards by first letter), **All flat rows** (`img/swapdemo-flat.jpg`: no cards, Suggested and every exercise as plain rows with a line between them, the way Add exercise looks) and **As built today** (`img/swapdemo-today.jpg`: Suggested as plain rows, then lettered cards). Earlier he had said of the built one: "I don't like having it mixed."

**Ben's answer, 2026-12-07:** "All flat rows i think looks best."

**What it led to:** Swap's Suggested and its list under it are drawn with one row, `FlatPickRow` (DesignSystem), which Add exercise's list draws too, so the three cannot drift apart. The list is Add exercise's in Recent's order, without what the workout holds, under "All exercises · Recent"; Suggested's heading and the search stay as they were, and the list's one heading is Add exercise's. A lift never done reads "Never done" at the right, as Add exercise words it (follow-up J1's default). Pictures moved: `live.swap`, `live.swapReason`, `live.swap.suggested`.

**Deferred:** nothing.


**A trial switch, 2026-12-07** (Ben, on the phone after #396: "Flat swap sheet looks okay...might actually want to check the cards like we had before for everything"): the device lab's Swap's list exhibit switches the real Swap sheet between Flat rows (as built, the default) and Cards (Suggested in a card of its own, then every exercise in cards by first letter, as before #396; picture `SnapshotTests/__Snapshots__/LabSwapListPictureTests/state.lab-swapCards.png`). It is a trial until Ben picks; the loser is then removed, with the switch.

**Ben's pick, 2026-12-07, 23:05** (after trying the switch on his phone): "So for the swap sheet, I think I might like the flat better, but I think we need better organization of it. The one nice part is that things were grouped in these the flat sheet, but this one is just a mess. I can't there's no point in even scrolling. I have to search. Should we maybe not do recent and should we maybe do alphabetical like we were? And then the other thing is we need a little bit more buffer on the title and subtitle overlay when we scroll. ... we have the top bar, it's right under the subtitle. So there's it looks a little weird when you scroll."

**What it led to:** flat rows, A to Z. The switch, the Cards drawing and their pictures are gone. Under Suggested (unchanged), Swap's list is Add exercise's A to Z: a label per letter over flat rows (`FlatPickRow`), no Recent order; the search still narrows it. Add exercise shares the list but keeps its own order, opening on Recent, with its Filter page's sorts unchanged. Every sheet's header (✕, title, line) now keeps 12 pt of the sheet's solid fill under its last line (`sheet-header-bottom`, the room that was the content's own top padding), and the content scrolls under it only from there, so no row reads through or touches the subtitle; at rest every sheet sits where it did. Scrolled Swap, before and after, in the simulator: `img/swap-scrolled-before.jpg`, `img/swap-scrolled-after.jpg`.

**Deferred:** nothing.
