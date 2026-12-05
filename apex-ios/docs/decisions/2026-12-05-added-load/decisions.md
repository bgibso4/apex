# A weighted pull-up's load as added weight (2026-12-05)

**Asked** (issue 375, item 3; the lead's picks page, with pictures): the overview's Progression mock writes Weighted
Pull-up's planned load as added weight, "This week 4×7 · +29 lb" (`img/1-mock-plus-29.jpg`); the app had no idea of
added load and wrote "70.5%" (`img/2-app-before-70-5.jpg`).

**Ben's answer, 2026-12-05** (verbatim): "Weighted pull-up, planned load: Added weight, +29 lb".

**Built** (feat/ios-added-load; the worker's facts and plan: `apex-ios/build/addedload/plan.md` on the lead's checkout):

- What is stored does not change: a set of a weighted pull-up already keeps the plate's pounds, and its est. 1RM
  is of the plate alone. No body weight is kept, no migration. `Exercise.load` (`.added`) is code, on Weighted
  Pull-up and Dips; `Measures.load` writes "+30 lb".
- Signed where the demos sign it: the overview's Progression, the Lift sheet ("Planned in Pillars · added weight"),
  the Accessories sheet, Add exercise's picked row; then (next pull request) the summary, the review, Progress and
  Exercise detail's records.
- Plain where the demos and Ben's Session detail rule write "45 lb" (session-decisions, turn 1: "No sign on added
  load: a weighted pull-up shows '45 lb', not '+45'"): set rows, the live card, the Workout tab's and a session
  preview's rows, Workout complete, Session detail.

**Defaults taken, NEEDS BEN** (with the lead; B3 goes to him as pictures):

- B1. Which exercises are added-load: Weighted Pull-up and Dips (the Add exercise demo signs its "Chest Dip +25 lb";
  his Pillars plans Dips with a weight, `apex-rn/src/data/functional-athlete-pillars.json` line 700).
- B2. No body weight: est. 1RM is of the added load. Body plus load needs a body weight (a setting or Apple Health)
  and a migration: not built.
- B3. Where the sign shows, as above.
- B4. A planned added load keeps the 5 lb / 2.5 kg step: the sample reads "+30 lb" where the mock says "+29 lb", and
  small loads plan in coarse steps (25, 30, 30, 30, 25, … 40 across the sample's eleven weeks).
- B5. Nothing added reads "+0 lb" (he rejected "BW" in Session detail, turn 7).
- B6. An exercise he adds cannot be added-load: New exercise has no control for it and no mock.

**Designed and deferred:** the physically right plan for a percentage of a body-plus-plate est. 1RM (the percentage
of body plus plate, less the body), which needs B2's body weight.
