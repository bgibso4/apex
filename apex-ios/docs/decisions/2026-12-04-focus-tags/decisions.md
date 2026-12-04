# Focus tags on a program (2026-12-04)

**Asked:** the old app showed a program's focus areas as small chips: Pillars and Pillars Hypertrophy have `"focus": ["hips", "core", "back"]` (`apex-rn/src/data/*.json`, `FocusChips.tsx`). Ben's export has no place for them. The lead drew two options from the Library and preview demos (`design/export/app/library.dc.html`, `preview.dc.html`), 390 × 844 at 3×. They were shown on the lead's picks page of 2026-12-04 (question 5); that page's other questions are recorded with their own builds.

**Shown** (pictures in `img/`):

- **A**, a quiet line: "Focus · hips, core, back" under the description, 12/500 in the eyebrow grey (`t-a-card.jpg`, `t-a-preview.jpg`). `t-a-eyebrow-clipped.jpg` shows why the line is not in the eyebrow: next to the active card's "Week 3 of 11" tag it clips to "HIP…". This was the lead's recommendation.
- **B**, grey pills, one per area: History's quiet "Moved" tag, 10 pt under the description (`t-b-card.jpg`, `t-b-preview.jpg`). **Ben's pick.**

**Decided by Ben, 2026-12-04** (the picks page's "Copy my answers", verbatim): "5 Focus tags: B, grey pills". Recorded in `design/README.md`, "Decided by Ben".

**Set aside, and why:** A was designed, so it can be picked up again. It is one more grey line on a card that already has an eyebrow and a description. He chose the pills over it.

**The mock's choices, his to overrule** (the lead's notes):

- The pill is the app's quiet `Tag`, as History draws "Moved": 20 high, 8 side padding, white at 8%, grey 11/700.
- The pills sit 6 apart.
- Each area is capitalised ("Hips"). The old app drew them uppercase.
- They appear only on the Programs card and the preview's top card, not on Home.

**Defaults taken in the build** (NEEDS BEN in its PR):

- **Summit stays bare.** `t-b-preview.jpg` puts "Legs, Back" on Summit, but that was sample text: no real program gives Summit a focus, and `t-b-card.jpg` draws Summit with no pills. The card mock is taken as the truth.
- **Pillars' description already names its focus** ("Functional Athlete with more for hips, core and back"). It is kept as written; rewording it is his call.
