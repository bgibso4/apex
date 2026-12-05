# The header band behind the collapsed bar (2026-12-04)

**Asked** (on the lead's picks page of 2026-12-04, after #351 built it): the dark band behind the collapsed bar, made from the Home demo's `hdrStd` edge (`design/export/app/home.dc.html`), so the small title and its line are never read over the content's own text (Ben, 2026-12-04: "quite hard to see that line"; "the blur is there … maybe not strong enough"). Two questions:

1. Is the band the right strength?
2. Should it show on every tab, or on Home only? Only Home's demo draws it; the README says every tab has the same layout.

**Shown** (pictures in [`img/`](img/)): Home scrolled, before #351 (`band-before.jpg`) and after it (`band-after.jpg`).

**Decided by Ben, 2026-12-04** (the picks page's "Copy my answers", verbatim):

> Header band, strength: Right as it is
> Header band, where: Every tab

Both are what #351 built: the Home demo's `hdrStd` numbers, on every tab built on `TabPage` (`docs/areas/pushed-screens-and-motion.md`). No change. Recorded on issues 234 and 134.

**Deferred:** nothing.
