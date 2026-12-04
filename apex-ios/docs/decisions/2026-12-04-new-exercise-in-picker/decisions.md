# A new exercise from inside Add exercise and Swap, 2026-12-04

Shown: the lead's picks page, question 7 (on claude.ai, private to Ben), with the mocks in `img/` and their notes (`notes.md`, part 2). The page itself is not kept here: it held the day's other questions, recorded with their own decisions.

## What was asked

How to make a new exercise mid-workout without a sheet on a sheet (Ben, 2026-12-03: "It opens up a sheet, right? ... The only tough part is that it's gonna be then what, a sheet on a sheet? It's kind of fucked."; [the picks page of 2026-12-03](../2026-12-03-picks-page/decisions.md), question 4). Three ways, each keeping the form inside the picker's own sheet:

| Option | Pictures | What it does |
|---|---|---|
| A | `img/n-a-list.png`, `img/n-a-form.png`, `img/n-a-saved.png` | A "New exercise" row always at the top of the list; it opens the form inside the sheet, the name empty |
| B | `img/n-b-row.png` | Create "<typed name>" when the search finds nothing: one tap makes it with the name only |
| C (recommended) | `img/n-c-row.png`, then `img/n-a-form.png` and `img/n-a-saved.png` | When the search finds nothing, New exercise "<typed name>" › opens the form inside the sheet with the name filled, ✓ already blue |

## His words (verbatim, from the page's "Copy my answers")

> 7 New exercise mid-workout: C, on no match, with the form

## What was chosen

**C.** When a search in Add exercise or Swap finds nothing, one row reads New exercise "<typed name>" ›. It opens New exercise's form (the one All exercises has, reused) as a page pushed inside the same sheet: the back chevron, the title "New exercise", the name filled and ✓ blue. ✓ makes it and goes back to the list with it picked and tagged "New" (`img/n-a-saved.png`); from Swap, ✓ swaps at once. Nothing is ever a second sheet.

## Designed and set aside

- **A**, the always-shown row: it costs a row at the top of a list he mostly picks from, and the typed name is typed again.
- **B**, make it from the name alone: the exercise starts with no muscles or equipment, so the filters miss it until he fills them in.

Either can be picked up again from its pictures.

## Defaults taken (NEEDS BEN, not asked on the page)

- **When the row shows:** only while nothing matches (the mock). Typing "Row" with matches shows none; he types on until nothing does.
- **What it arrives with:** the app's three sets to fill in, as for any never-done exercise ("Never done, you fill in the first set"), not the mock's "1 set, no history yet". The "New" tag shows either way.

## Recorded elsewhere

`design/README.md`, "Decided by Ben", 2026-12-04. The plan: `apex-ios/build/seg5v/plans/2-new-exercise-inside-the-picker.md` in the main checkout on the Mac.
