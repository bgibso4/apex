# Pick: where you bring your old records into APEX

Today your old workouts can only be brought over in APEX Dev, the test app, from its hidden lab. APEX, the app you will train in, has no way to do it. This pick decides where that one-time step lives.

## Recommendation: A, a "Bring over old records" row in Settings that shows only while APEX is empty

You would start APEX with nothing in it: delete the APEX now on your phone (an old test copy) and install the new one. Then you bring your file over once. After that the row is gone for good. Nothing in the app ever has to wipe data, so it doesn't break your rule that clearing data waits for backup and restore (issue 224).

## The facts behind it

- **How your old file gets onto the phone.**
  1. In the old app, Settings › Export Backup saves a copy of its database and opens the share sheet.
  2. You tap Save to Files.
  3. In the new app you pick that file from Files.

  It is the same file the lab uses today, so there are no new steps for you.
- **The import already refuses a phone with records.** If APEX holds even one record (a workout, a run, a program started), it brings nothing over and tells you why. Only your settings, such as units, may be there already, and they are kept. Your real data can't be overwritten by a second import.
- **What "emptying the test data" means.** In APEX Dev, the lab's Empty button deletes every row of every table. That button exists only in APEX Dev, never in APEX, and none of the options below adds one.
- **Why you don't need it.** Deleting an app from the home screen also deletes its data. So "delete the old APEX, install the new one" gives an empty APEX, and nothing inside the app has to clear anything. An import that cleared data first would be a "clear all data" by another name. None of these options do that.

## The options

**A · Settings › Data › "Bring over old records", while APEX is empty (recommended)**
- **Your thumbs:**
  1. Delete the old APEX from your phone.
  2. Install the new APEX.
  3. In the old app, Export Backup › Save to Files.
  4. In APEX, Settings › Bring over old records › pick the file.
  5. Read the short report: workouts, runs and est. 1RMs brought over, and what was left out.
- **After:** the row disappears once anything is recorded, and never comes back.
- **Cost:** one Settings row and the lab's report screen, moved into the app.

**B · Offered on APEX's first launch**
- **Your thumbs:**
  1. Delete the old APEX and install the new one.
  2. On first open, a card asks "Bring over your old records?" with Choose file and Not now.
  3. Pick the file and read the report.
- **After:** after "Not now" it never asks again. If you change your mind, there is no way back short of deleting and reinstalling the app.
- **Cost:** a first-launch screen, which no mock draws yet.

**C · No import in APEX: done at cutover by the agents**
- **Your thumbs:**
  1. Export Backup › Save to Files, as above.
  2. Plug the phone into the Mac and leave it.
- **How it works:** a one-off build of APEX that includes the import goes onto your phone at the switch. The import is run once, then the normal APEX replaces it.
- **Cost:** no screen to design, but you can't redo it yourself later. It also means an install that isn't the normal APEX, so it is harder to check that the import ran right.

## What all three share

- The import is the one already tested twice on your real file in APEX Dev.
- It brings workouts, sets and RPEs, warm-ups ticked, notes, the progression you accepted, est. 1RMs, runs and links. What it leaves out is in the audit (`completeness-2.md`).
- One fix comes first under every option: exercises you added in the middle of a workout must show in Session detail (audit item NEW 2, planned next).
- The new APEX also has to get onto your phone: TestFlight or a signed install. That is a separate pick, already on the switch list.
