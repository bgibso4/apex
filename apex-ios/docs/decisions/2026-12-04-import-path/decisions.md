# Where the old records come into APEX

**Shown:** pick 8 on the lead's picks page of 2026-12-04, held privately by the lead; no pictures, only the options in words. The full pick that page was written from, with the facts behind it, is beside this file: [pick.md](pick.md) (docs1's `build/audit/import-path-pick.md`).

## What the page said (pick 8, as Ben saw it)

- **The file is the one you already know:** in the old app, Settings › Export Backup › Save to Files. The new app picks it from Files.
- **Nothing in APEX ever wipes data.** You start with an empty APEX by deleting the old test copy and installing the new one. So this does not touch your rule that clearing data waits for backup and restore.
- **It cannot overwrite real data.** The import already refuses to run if APEX holds even one workout, run or started program. Settings such as units are kept.
- **A · A “Bring over old records” row in Settings › Data, shown only while APEX is empty.** Pick the file, read a short report of what came over and what was left out. The row disappears once anything is recorded.
- **B · Offered on first launch.** A card asks “Bring over your old records?” with Choose file and Not now. After Not now it never asks again, and there is no way back short of reinstalling. No mock draws this screen yet.
- **C · Not in APEX at all.** At the switch you plug the phone into the Mac, a one-off build runs the import, then the normal APEX replaces it. No screen to design, but you cannot redo it yourself and it is harder to check.

## Ben's words (verbatim, from the page's "Copy my answers")

> 8 Where the old-records import lives: A, a Settings row while APEX is empty

## Decided

**A.** A "Bring over old records" row in Settings, shown only while APEX holds no record. Ben picks the old app's Export Backup from Files and reads a short report of what came over and what was left out. The row is gone once anything is recorded, and never comes back. Nothing in APEX empties data: an empty APEX comes from deleting the old test copy and installing the new one (issue 224's rule, Clear all data waits for backup and restore, stands).

*As built (PR 2, 2026-12-04):* "never comes back" holds unless every record is deleted one by one (a run, a workout, an unbegun program): the row follows the store's own refusal rule, so an emptied APEX offers it again, and the import would be allowed. Listed for Ben (NEEDS BEN: keep, or latch the row off once anything was ever recorded).

- **Built in:** rev1's plan `import-in-the-real-app` (PR 1, `Store.holdsRecords()` and the rollback proof, #337; PRs 2 and 3, the model and report, then the Settings row and report page).
- **The row's group:** the page said "Settings › Data". There is no Data group, so the row is the first of the Backup group, the group about moving data. That, the row's words, the report's title and figures, which left-out reasons it shows and the refusal's words have no mock: built from the design system and shown to Ben as built.

## Deferred

- **B, offered on first launch:** needs a mock of Home's empty card and a stored "Not now". Not built. It could come back as a way in beside the row.
- **C, done at cutover by the agents:** no one-off build is made.

Also recorded in `design/README.md`, "Decided by Ben".

## Can the Bring over old records row come back? (2026-12-04)

**Asked** (the lead's picks page of 2026-12-04, after PR 2's "as built" above): the row follows the store's refusal rule, so an APEX emptied record by record offers it again. Keep that, or latch the row off once anything was ever recorded?

**Shown:** Settings' Backup group with the row (`img/bo-row.jpg`) and the report after an import (`img/bo-report.jpg`).

**Ben's words** (verbatim, from the page's "Copy my answers"):

> Bring over old records, the row: As built, it shows whenever APEX is empty

**Decided:** as built. The row shows whenever APEX holds no record, and so can come back. No change.
