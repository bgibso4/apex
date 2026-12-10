# Plan: the daily health store (Ben's picks 1B, 2A, 2026-12-09)

Decision: `docs/decisions/2026-12-09-daily-health/`. Branch `feat/ios-daily-health-store`. One migration, `v28`
(no open PR adds one, checked 2026-12-10).

## Shape

- **Training**: `HealthDay` (a day, nine optional numbers), `HealthSource` (`whoop`), `HealthDayStorage` (save days
  from a source, replacing in place; read a source's days between two days), `RecoveryReport(on:days:from:)` (what
  `WhoopCopy.report` did, from saved days). `OldRecords.DailyHealth` + `dailyHealth`; `CarryOver.healthDays`
  (`CarryOver+HealthDays.swift`), `Counts.healthDays`; left-out reasons for a row with no number, another source, a
  date no calendar has; a number the table refuses is `.outsideTable`.
- **Store**: `Migrations+HealthDays.swift` (`healthDayV28`: STRICT, UUID id, `day`, `source IN ('whoop')`,
  `UNIQUE (day, source)`, ranges, the two times); `Store+HealthDays.swift` (upsert, read); the import reads
  `daily_health` (no longer unhomed) and writes `ON CONFLICT DO NOTHING` (WHOOP wins), the days WHOOP already held
  counted in the report; `holdsRecords` skips `health_day` as it skips `setting`.
- **Whoop**: `WhoopAccount` takes a `HealthDayStorage`; `update()` saves the days that differ from what is saved, in
  one write, only while connected; `recovery(on:days:)` reads saved days; `disconnect()` forgets only the sign-in
  (2A). `WhoopCopy` goes; `WhoopReading.days` returns `[HealthDay]` with all nine (recovery: HRV, resting HR, SpO2,
  skin temp; sleep: minutes asleep = light + deep + REM, breathing rate). WhoopTests use the real store in memory.
- **App**: `WhoopAccount(configuration:storage: store)`.
- **Screens**: Disconnect's message gets "What has already synced stays." back.
- **Copy**: BringOverReport says "N days of health data" in broughtOver; the reasons in `rows`.
- **Docs**: data.md bullet; decisions.md "Chosen: 1B, 2A"; decisions README row; RecoveryAccount.disconnect doc.

## Steps

1. [x] Training types (HealthDay, HealthSource, HealthDayStorage, RecoveryReport+HealthDays, OldRecords.DailyHealth)
2. [x] CarryOver+HealthDays, reasons, counts + TrainingTests
3. [x] Migration v28, schema.sql, Store+HealthDays, import, holdsRecords + StoreTests
4. [x] Whoop: reading all nine, account through storage, WhoopCopy removed + WhoopTests
5. [x] App wiring, Disconnect copy, BringOverReport + tests
6. [x] Docs
7. [ ] make fast, lint, build, affected; PR; gate; second-agent review; merge; report to lead
