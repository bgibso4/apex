# A workout without a program (2026-12-04)

**Asked:** Ben wants to log a workout without a program. Today the Workout tab and Home's No Active Program card show the line "Log a workout without a program", and a tap does nothing. The lead's worker drew one round from his own demo pages, 390 × 844 at 3×. The day is Thu, Oct 22, after Pillars finished. The notes that came with the pictures are in `notes.md`, as written.

**Shown** (pictures in `img/`):

- `1-way-in.png`: the way in, as it is today: the quiet line under Choose a program.
- **Title:**
  - A · "Workout" (`2a-empty-title-workout.png`), recommended.
  - B · the date (`2b-empty-title-date.png`).
- **Empty state:**
  - A · a card, "No exercises yet / Add them as you go. Each one starts from what you did last time.", with Add exercise in it (`2a`), recommended.
  - B · the Add exercise sheet opened straight away.
- `3-picker.png`: the Add exercise sheet over the empty workout. With nothing in the workout yet, Do it next and Add to end become one "Add".
- **Add set:**
  - A · always at the card's foot in this workout (`4a-with-exercises-add-set.png`), recommended.
  - B · only through ••• › Edit sets, as with a program (`4b-with-exercises-edit-sets.png`).
- `5-history-row.png`: History, with a group of its own, "Without a program", and its row "Workout".
- `6-session-detail.png`: Session detail's top card: "Without a program", "Workout", Sets with no planned count.
- **Not drawn:** a workout logged while a program is paused, either standing alone or inside the run's card with a grey tag.

**Ben's answers, 2026-12-04** (the picks page's "Copy my answers", verbatim):

```
6 No-program workout, title: Workout
6 No-program workout, Add set: Always shown here
6 Logged while a program is paused: Stands alone
```

**Decided by Ben, 2026-12-04:**
- The title is "Workout" (A).
- Add set is always shown in a workout without a program (A).
- A workout logged while a program is paused stands alone: it belongs to no run and has its own History group.

The lead's reading: none needed (`lead-durable/answers/2026-12-04-picks-page-answers.md`, row 6).

**Not asked, defaults taken** (the mock's own calls, his to overrule):
- Empty state A, the card with Add exercise in it.
- One "Add" in the picker while the workout is empty.
- No "Added" tag on its cards.
- A never-done exercise arrives with one empty set and "No history yet". An exercise done before arrives with last time's sets.
- Swap's "<exercise> stays in the program" line is dropped.
- The Upper and Lower pills in History miss it.

**Set aside, and why:**
- **The date as title (B):** it repeats what Session detail's bar and History's right column already say.
- **Add set only through Edit sets (B):** here nearly every set after the first is one he adds himself, so that would be two taps far from the card each time.
- **The paused workout inside the run's card:** not drawn. It would have given the run a workout with no session.

**Built:** PR A (#332) holds the data and the readers. PR B holds the live workout and the way in, and PR C holds where it is read back.

**Built in PR B, where it departs from the pictures** (each a default, listed for Ben as NEEDS BEN):
- A never-done exercise's line reads "Never done", the app's words everywhere, where 4a says "No history yet".
- Its one set's weight and reps are empty to fill in, the live demo's "empty-weight card", where 4a draws a dim "–".
- Swap is never offered on an added exercise, and here every exercise is added, so 4a's Swap pill leaves its place empty.
- While the workout is empty, the pinned end button is tonal and disabled, and Reorder, Edit sets and Finish workout are disabled in •••: a workout with nothing in it is never finished, only discarded. 2a draws no button.
- Home's Resume card for such a workout with none in it reads "No exercises yet".

**Added 2026-12-20:** Ben, on the phone, his program past its last week: "I finished a program right now and I realize I can't start a workout without a program. I thought this was a feature we added." Up next, the card a finished program shows, never had the line: home-decisions 20c (Locked) draws its button alone, and `notes.md` says "not under Up next". It now has the same line under Choose next program, on Home and on the Workout tab. The line's words, style and place are the paused card's. Not decided: a way in on a running program's rest days, or between its last session and the end of its last week.
