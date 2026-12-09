# The Backup screens, three ways (2026-12-08)

**Asked:** issue 224. The backup engine is merged (PR 402) and made a copy to iCloud Drive on Ben's phone. Its screens were not designed (`docs/areas/backup.md`, "Not built yet"): Settings › Backup (the last copy, a failure, Make a copy now), the list of copies, the restore confirm with what the phone holds that the copy doesn't, Undo restore, the offer on a fresh install, and a failed copy.

**Shown:** `page.html`, drawn from `design/tokens.json` and the Settings demo (`design/export/Settings Demo.dc.html`). Every date and count is made up. The claude.ai link goes here once the lead has put it on the picks page.

- **A · in Settings, with Apple's dialogs. Recommended.** Backup stays a group on the one Settings page (locked 1a): Last copy, Copies (count, pushes a list by day), "Make a copy now" inside the card. A copy's tap asks in Apple's dialog, whose message says what the phone holds that the copy doesn't. After a restore an "Undo restore" row waits in the group. A failure is the line under the group, brighter grey with a dot, and the button reads Try again. Fresh install: a card above Home's empty page, Restore or Start fresh.
- **B · a Backup page of its own.** One Backup row in Settings opens a page: a status card with the button, then the copies. A copy opens its own page with a table (phone against copy) and Restore this copy, then Apple's dialog. Undo sits in the status card after a restore. Fresh install: a Welcome back page before Home.
- **C · rows in Settings, restore in a sheet.** Last copy, then "Make a copy now" and "Restore from a copy" as blue rows. Restore opens an opaque sheet of copies with radio picks; the picked copy says what would be lost; Restore at the foot, then Apple's dialog. Fresh install: one Apple dialog over Home.
- **Asked with any option (the worker's defaults):** Export backup and Import backup, drawn in Settings but never wired, go, since the copies are already files in Files. A failed copy is said in Settings only, nothing on Home.
- **True of every option:** a restore while a workout is open is refused ("Finish or discard the workout first."); a refused restore changes nothing and says why; the tapped row or button shows the system spinner while a copy downloads and is checked.

**Chosen:** B, a Backup page of its own (Ben, 2026-12-08). B5, the Welcome back page before Home on a fresh install, is kept as a page of its own. Where "Make a copy now" sits on B2 and B4 is still open: Ben said it "looks like it's placed really weird", and four placements wait for him in [the copy button page](../2026-12-08-backup-copy-button/decisions.md).

**Designed and deferred:** A (in Settings, with Apple's dialogs) and C (rows in Settings, restore in a sheet), kept on `page.html`.
