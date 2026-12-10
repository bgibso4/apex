# Where APEX keeps daily health (2026-12-09)

**Asked:** Ben, 2026-12-09: WHOOP's readings are held in memory only, so the Recovery card is empty offline, and the old app's 280 days of `daily_health` were left out of his import ("no place for them yet"). He wants APEX to store daily health. A data-model choice, so it goes to him before anything is built (`docs/areas/data.md`; memory: stack decisions need Ben).

**Shown:** `page.html`. The claude.ai link goes here once the lead has put it on the picks page.

- **The proposal:** one table, `health_day`: one row per day per source (`UNIQUE (day, source)`), the day a date (the day he woke, in the zone he slept, as `WhoopReading` already files it; no zone column), the source `whoop` only (a `CHECK`), a UUID id, `created_at` and `updated_at`, every number nullable, `STRICT`. One migration (the next free name, settled with any other branch adding one).
- **How it fills:** WHOOP's update (launch, coming back, after Connect, the last 31 days) saves its days in one transaction, replacing a day in place; a day WHOOP stops reporting is kept. Bring over old records brings the old rows: same refusals (schema version 17, a database holding records); `health_day` does not count as a record, as `setting` does not (else connecting WHOOP first closes the import); an old day is written only where no row exists, so WHOOP wins; a row with no number, another source or an impossible date is left out and counted. The same `holdsRecords` check decides Welcome back (`AppModel`) and a restore's refusal (`WelcomeBackModel`), so the exception reaches them, and must: WHOOP's sign-in survives a reinstall in the Keychain, so the first update would otherwise hide Welcome back. A restore stays whole: days saved after the copy go, and WHOOP's next update brings back 31. Old dates kept as written (the old app filed a day by the UTC date the night began, the same morning for an evening bedtime).
- **Left out:** `raw_json` (WHOOP's format would leak past the gateway; nothing reads it), `synced_at` (the row's times), the old counter id.
- **Gateway:** a storage protocol in `Training` (save days, read days), implemented by `Store` (`Store+HealthDays.swift`); `Whoop` saves through it and never imports `Store`; Home keeps reading `RecoverySource`, its report built from saved days instead of `WhoopCopy`.
- **Enables now:** the Recovery card offline once today was read; the average and bars whole after a restart; the old days in the backup. **Later, each its own job:** trends, recovery across a program's story, older WHOOP history on demand.
- **Deliberately not:** no new screen or number on the card, no Apple Health, no WHOOP workouts or raw data, no second wearable, no hand-typed day, no backfill past 31 days.

**The two choices:**

1. Which numbers a day keeps. **A (recommended):** six: recovery, sleep performance, strain (the card's) plus HRV, resting heart rate and minutes asleep (Ben, 2026-12-03: "sleep, HRV and resting heart rate… get that from Whoop"). **B:** all nine of the old app's, adding SpO2, skin temperature, breathing rate; the page says it steps past "the old app never shapes a table" (`docs/areas/data.md`).
2. What Disconnect does to saved days. **A (recommended):** they stay; Disconnect forgets the sign-in only, and the dialog's "What has already synced stays." returns; `RecoveryAccount.disconnect()`'s doc ("forgets the sign-in and what was read") changes with it. **B:** they are removed, imported old days with them.

**Chosen:** 1B, 2A (Ben, 2026-12-09). A day keeps all nine numbers the old app kept: recovery, sleep, strain, HRV, resting heart rate, minutes asleep, plus SpO2, skin temperature and breathing rate. Disconnecting WHOOP keeps the saved days, and the dialog's "What has already synced stays." returns. Everything else as the page proposed. Built in `feat/ios-daily-health-store` (plan `docs/plans/2026-12-10-daily-health-store.md`): all nine come from the three WHOOP records the app already read, so every one is stored when WHOOP sends it.

**Designed and deferred:** 1A (six numbers) and 2B (Disconnect removes the days), kept on `page.html`.
