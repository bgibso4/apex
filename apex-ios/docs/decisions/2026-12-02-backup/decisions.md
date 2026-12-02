# Where the backup goes, and how it comes back (2026-12-02)

**Asked:** before segment 16, which iCloud mechanism holds the backup and how a restore works (roadmap, "Technology choices that go to Ben first"). The outline was already his (2026-11-29): "Primarily iCloud we can start with. Cloudflare can maybe be a secondary backup."

**Shown:** `page.html`, also at https://claude.ai/artifact/Mxafwxhc3VSzNM3ZuaYkN2. Today the phone's own iCloud Backup already includes Application Support and so `apex.sqlite`. It comes back only by erasing and restoring the whole phone, and the app cannot see it.

- A · a dated copy of the whole database in the app's iCloud Drive folder, visible in Files. **Recommended.** One container each for APEX and APEX Dev (`iCloud.com.cadre.apex`, `iCloud.com.cadre.apex.dev`).
- B · the same file kept as an asset on a CloudKit record. It does what A does, but the copies are hidden, and a schema must be deployed before Release builds.
- C · every row synced through CloudKit (CKSyncEngine). This is sync, not backup. Every table needs sync work, and deletes would have to leave a trace.
- Cloudflare as the second copy: the same file put in an R2 bucket through the existing Worker. Rows in D1 were considered and dropped. This part is later, and waits for Ben (production).
- **Restore (the default on the page):** one copy is put back whole, never merged. The steps are: pick a copy, download it, check it (it must not be newer than the build; an older copy is migrated), set the current database aside so the restore can be undone, then swap the file and reopen. There is no merge because a discarded or deleted workout leaves no trace, so a merge by id and `updated_at` would bring it back.
- **Gateway:** `BackupDestination` (save, list, fetch, remove) in `Training`. `Store` takes the copy with GRDB's backup API. iCloud is named in one folder only. Its folder code runs on the Mac against a temporary directory.

**Decided:** Ben, 2026-12-02: on the back burner, not skipped; the phone's iCloud Backup is the net until then (issue 224).

**Left for whoever builds segment 16, once Ben answers:**
- **Ben sets up:** the iCloud capability (iCloud Documents) and the two containers on the developer site, then new profiles. This is an entitlements change, so it is his.
- **Not designed (Ben's):**
  - Settings › Backup: the last copy, a failure, Back up now, Restore.
  - The list of copies.
  - The restore confirm, with "the phone holds N workouts the copy doesn't".
  - The offer on a fresh install.
  - Where a failed or stale backup shows outside Settings.
- **The page's defaults, not confirmed:**
  - When to copy: on finishing a workout, and on going to the background after a change (`beginBackgroundTask`). No BGTask.
  - Which copies to keep: "several dated copies"; the exact rule is to be set.
  - The copies are visible in Files.
- **Not checked (no spike, since it needs the entitlement):**
  - iCloud Drive on the simulator and with APEX Dev's signing.
  - Upload latency.
  - The current CKAsset size limit (only B needs it).
- **Build order:**
  1. Copy and swap (Mac-tested).
  2. The `BackupDestination` socket, the folder plug and the keeping rule.
  3. The iCloud plug.
  4. The screens.
  5. Cloudflare.
