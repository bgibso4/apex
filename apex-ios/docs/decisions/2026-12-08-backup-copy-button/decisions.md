# Where "Make a copy now" sits on the Backup page (2026-12-08)

**Asked:** Ben picked B on [the Backup screens page](../2026-12-08-backup-screens/decisions.md), a Backup page of its own, and said the "Make a copy now" button on B2 (and on B4, beside Undo restore) "looks like it's placed really weird"; he wants to see it in better spots.

**Shown:** `page.html`, drawn from the same tokens and phone as the Backup screens page. Today's B2 and B4 for comparison, then four placements, each on B2 and on B4 (after a restore, with Undo restore). Every date and count is made up. The claude.ai link goes here once the lead has put it on the picks page.

- **1 · Full width at the card's foot. Recommended.** The status card ends with a hairline, then the button across the card's inner width (inside the card's padding, never the screen's edges). On B4 Undo restore and Make a copy now split that strip as a matched pair of equal width.
- **2 · Trailing on the line it acts on.** A "Copy now" pill at the right of the Last copy line. On B4 the card has two lines, Restored with "Undo" and Last copy with "Copy now", the pills the same width. The labels shorten, the big date drops a size, and the grey lines shorten to fit (B2 loses "iCloud Drive"; B4's Restored line reads "At 9:38 PM · Undo puts it back").
- **3 · The nav bar's trailing button.** A glass circle, the back button's twin, with iCloud's upload symbol; the card carries only information. On B4 Undo restore is the card's one full-width button and the copy button stays in the bar. Icon only, no words.
- **4 · A row at the top of the Copies list.** A blue "+ Make a copy now" row heads Copies, where the new copy lands. On B4 Undo restore is a blue row at the foot of the status card.
- **True of every option:** while a copy is being made the button or row shows the system's small spinner in place of its words; a failed copy changes the card's grey line and the button reads Try again.

**Chosen:** 1, full width at the card's foot (Ben, 2026-12-08); after a restore, Undo restore and Make a copy now split the strip as an equal pair. The pictures the states are drawn beside: `img/1-b2-status.png`, `img/1-b4-restored.png`.

**Designed and deferred:** whatever Ben does not pick of 1 to 4 above, kept on `page.html`.
