# Plan · the Backup screens (issue 224, Ben's B + button option 1, 2026-12-08)

Worker `backupui`, branch `feat/ios-backup-screens`. Brief: lead's `briefs/backupui.md`. Checkpoint: tick as done.

## What is built

- **Settings** (B1): the Backup group becomes "Data" with one "Backup" row (last copy's time, chevron; "• Failed"
  when the last try failed after the last good copy), footer "Copies in iCloud Drive, made by themselves."
  Bring over old records stays in that group while APEX is empty. Export/Import backup rows go.
- **Backup page** (B2, option 1): status card (Last copy · big time · "iCloud Drive · N copies"; a failure's line in
  the grey one's place, button "Try again"), hairline, full-width "Make a copy now". Footer with the keeping rule.
  Copies group, each row "Today, 7:42 PM" · size · chevron, pushing the copy page.
- **After a restore** (B4, option 1): card "Restored" · "The copy from Sun, Dec 6" · "At 9:38 PM. What was here
  before is kept."; Undo restore and Make a copy now split the strip equally. Shown while a restore is recorded
  and undo is possible; Undo clears it (NEEDS BEN: how long it stays).
- **One copy** (B3): title = the copy's label; table Phone | Copy for Workouts, Runs, Programs, Latest workout, the
  differing phone values bright; "Restore this copy" under a hairline; footer. Restore → Apple's dialog →
  restore. Refused while a workout is open ("Finish or discard the workout first.").
- **Welcome back** (B5): on launch, when APEX holds no record and a copy exists, a full-screen page over Home: the
  newest copy's time, "N workouts · N runs · size", Restore (primary) / Start fresh. Start fresh hides it for
  this launch (NEEDS BEN: not remembered).
- **Engine additions** (behaviour of copy/restore unchanged): `BackupContents` (counts) read from the phone and from
  a fetched copy (`DatabaseCopies.contents()` / `contents(ofCopyAt:)`, Store does SQL); `BackupStatus.lastRestore`
  recorded by restore, cleared by undo; `BackupLibrary` protocol in front of `Backups` so designed states use a
  stand-in (`StandInBackups`, TestSupport).
- **Lab**: Backup exhibit removed (all its actions are on the real screens).

## Steps
- [ ] 1 Store: contents of the phone / of a copy file (tests in BackupStoreTests)
- [ ] 2 Training: BackupContents, lastRestore, Backups.contents(of:), BackupLibrary (tests in BackupsTests)
- [ ] 3 ScreenModels: BackupModel, BackupCopyModel, WelcomeBackModel, BackupWords; Settings row; HomeDestination;
      AppModel/HomeModel wiring (tests)
- [ ] 4 Screens + DesignSystem pieces; remove lab exhibit
- [ ] 5 Designed states: mocks cropped from the decision pages (img/), states.json, DesignedState, pictures
- [ ] 6 Docs: backup.md, settings.md, device-lab.md, decisions.md picks, journeys? (none planned)
- [ ] 7 build, fast, lint, affected; PR; review; gate; merge; report
