# Reorder on the screen, not in a sheet

No options page: Ben asked for this himself, on the phone, about the real APEX on TestFlight (main `e1ec3d1`).

## What he said

Ben, 2026-12-22: "the exercise re-order is not working. Nothing is happening. I can't move an exercise when the sheet pops up. And I think it might make sense to click the re-order menu options but then just re-order on the screen instead of in that new sheet?"

## Why nothing moved

A Reorder row was picked up only by a still press of half a second, and nothing on screen said so. The handle looked like you could drag it straight away, and the design demo's rows do grab at once. A drag that started at once went to the sheet's scroll view, so no row moved. In the simulator, a 1 s hold then a drag moved the row; a drag at once did nothing. The second is what `ReorderJourneyTests` now checks.

## What was decided

- ••• › Reorder turns the Exercises part into its rows **in place**, as Edit sets does: ✕ · Reorder · ✓ in the bar, the tabs dimmed, the end button disabled. It opens on the Exercises part from any part.
- Each row is **dragged by its handle at the touch**, with no hold first. The lifted row's accent border, its tilt, the dashed slot and Ben's light tap stay as they were.
- The cards fold into one-line rows and unfold again with `Tokens.Motion.quick` (0.18 s).
- ✓ keeps the order, ✕ keeps nothing, and there is still no undo toast.

## What it overrules

- The large sheet of the live demo's Reorder (workout-decisions turn 416, Locked).
- His "Live, Reorder's press and hold: Fine" on [the decisions page of 2026-12-03](../2026-12-03-decisions-page/decisions.md).

Also recorded in `design/README.md`, "Decided by Ben", and in `docs/areas/workout-tab.md`.

## Defaults the worker took (to see on the phone)

- ✓ is always blue, even before anything has moved (Edit sets' ✓ stays grey until something changes).
- Only the handle picks a row up; the rest of the row does not, so the page still scrolls under a finger elsewhere.
- No mock draws the in-place state, so it has no designed state or picture test. It was checked by eye in the pictures below.

## Pictures (simulator, the live demo's workout)

| Before: the sheet, after a drag at once | After: Reorder in place | After ✓ |
|---|---|---|
| ![](img/before-3-dropped.png) | ![](img/after-2-reorder.png) | ![](img/after-4-kept.png) |
