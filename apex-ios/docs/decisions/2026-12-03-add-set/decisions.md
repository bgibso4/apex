# Changing the number of sets in a live workout (2026-12-03)

**Asked:** Ben, in a live workout: "Is there a way to change the number of sets in it?" There was none. He asked for a mock before any build. The lead drew two rounds from the live demo (`design/export/app/live.dc.html`), 390 × 844 at 3×, on the same moment of the same workout: Barbell Row open, sets 1 and 2 logged, rest running. In every option a logged set can never be removed, and an added set copies the last set's weight and reps and arrives not logged.

**Shown, round 1** (pictures in `img/`; `current.jpg` is the card as it was):

- A · Add set under the last set, swipe a set left for a bin (`a-rest.jpg`, `a-swiped.jpg`, `a-all-logged.jpg`).
- B · Add set and Remove last set in the ••• menu, in a group named after the open exercise (`b-menu.jpg`).
- C · a "− 4 sets +" stepper on the card's SET · WEIGHT · REPS line (`c-stepper.jpg`).

**Ben, on round 1:** "for the add set, it should be in some edit view. i dont want to see it normally". All three put the control on the card or the menu at all times, so all three were set aside.

**Shown, round 2** (`page.html`, the page he answered):

- D · "Edit sets" in the ••• menu, after Add exercise and Reorder: the Exercises list becomes an edit view in place, as Session detail becomes Edit session (✕, the title, a ✓ grey until something changes). On the open card each set not logged shows a bin where its ring was, a logged set keeps its tick, and Add set takes the place of Detail · Swap · Note (`d-menu.jpg`, `d-editing.jpg`). **Ben's pick.**
- E · the Reorder sheet renamed Edit workout, with "− 4 sets +" on each row (`e-menu.jpg`, `e-sheet.jpg`).
- F · Add a set after this and Remove this set, under the set editor's wheels (`f-set-editor.jpg`).

**Decided by Ben, 2026-12-03:** "Yeah D for edit sets". D is built (plan `docs/plans/2026-12-03-edit-sets.md`).

**Set aside, and why** (each designed, so it can be picked up again):

- A, B, C: the control shows all the time; he wants it only in an edit view.
- E: you change a number without seeing the sets, only the last set can go, and the row's − and + share it with Reorder's drag and an added row's swipe. Finished exercises are not drawn there, so a finished exercise could not get one more set.
- F: it is not a view you enter on purpose: the two rows show every time you change a weight, which is close to "seeing it normally", and a set removed there is removed outside an edit mode, where the toast rule asks for an Undo.

**D's choices the mock made, his to overrule** (the lead's notes): the wording and place, "Edit sets" with Session detail's pencil as the menu's third row; the bin in view, not behind a swipe; Add set in place of Detail · Swap · Note so the card keeps its height; the part tabs dimmed while editing; weights and reps plain numbers (the set editor still changes them); only an open card shows the controls.

**Not drawn, defaults taken in the build:** listed under NEEDS BEN in the plan, each with a picture.

**As built** (`d-built.jpg`, the picture `live.editSets`, beside `d-editing.jpg`): as drawn, with one difference. The pinned Continue stays at the foot, disabled while editing; D draws no Continue in either picture (NEEDS BEN in the plan).
