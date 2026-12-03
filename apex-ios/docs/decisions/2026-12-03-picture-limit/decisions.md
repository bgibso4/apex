# The picture limit (issue 256)

**Asked** (2026-12-03, on issue 256): `live.rpe` failed gates on pull requests 252, 265, 269 and 278 (4 of about 20
that night) with nothing of ours changed. Apple's glass draws the tab bar and the ••• button one of two stable ways,
byte for byte the same each time, on a fresh simulator as on a long-running one. Our reference holds one way. The
other differs on 2,274 pixels (0.07% of the picture), all on glass, each by 1 or 2 of 255. Exactly one pixel, in the
tab bar, was over the limit: delta E 2.04 against 2.0.

Reference beside failure beside the difference boosted 120 times:

- [the bars at the foot](img/crop-foot-bars.png)
- [the ••• button](img/crop-more-button.png)
- [the worst pixel](img/crop-foot-worst-pixel.png)

**The options:**

- **A (recommended): raise `CPUImageMatch`'s limit from delta E 2.0 to 2.5.** Still far below anything the eye sees
  or any real change (a font weight or a colour moves thousands of pixels by much more).
- **B:** keep 2.0, and allow a gate that failed only on this picture to be run again once.
- **C:** leave everything; such pull requests wait for Ben each time.

An earlier question on the issue, whether the gate should boot a fresh simulator first, was withdrawn: the failed
picture came from a fresh simulator too.

**Ben, 2026-12-03:** "A. raise it slightly".

**Chosen:** A. `SnapshotHost.perceptualPrecision` goes from 0.98 to 0.975 (`CPUImageMatch`'s limit is
`(1 - precision) * 100`, so delta E 2.5). No reference was recorded again. `CPUImageMatchTests` pins it with a pixel at
2.34, over the old limit and within the new. AGENTS.md's picture rule says the number.

**Not chosen:** B, a second run of a gate that failed on that one picture (a re-run that passes by luck is what the
merging rule forbids); C, every such pull request waiting for Ben.
