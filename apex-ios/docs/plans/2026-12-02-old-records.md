# Segment 11 · Bring the old records over

Ben, 2026-12-02: the import reads **the old app's database file** (its `apex.db`, or an Export Backup / iCloud copy of it, which is the same file), not the Cloudflare copy. When: before he switches (segment 17), no rush. It runs into an **empty** database and refuses any other, so it is repeatable and never a merge. Decisions archived in `docs/decisions/2026-12-01-carryover/`.

The old schema is `apex-rn/src/db/schema.ts` and `database.ts` (v17), read only. The old app never shapes a table: every old record is fitted to a table this app already has. One migration: `v13` adds the check that a run never ends before it starts, which AGENTS.md asks of the first other writer of `ended_on` (the lead, 2026-12-02: AGENTS.md wins over the brief).

## Shape

- `Training`: `OldRecords` (what was read from the old file, as plain values), `OldIDs` (the table, written out, of old program and exercise ids to this build's), `CarryOver` (the fit: old records in, the rows to write and the report out; pure, Mac-tested), `CarryOverReport`, and the protocol `OldRecordsImport` (`bringOver(from:zone:)`).
- `Store`: `Store+OldRecords.swift`, the only code that knows either schema's SQL. It copies the old file into a folder of its own and opens the copy on a second GRDB connection (the file is in WAL mode, and a file picked in Files has no folder SQLite may write to), refuses a file whose `schema_info` is not version 17, reads `OldRecords`, fits them, and writes everything in **one transaction**, refusing (`StoreError.notEmpty`) when any table holds a row. The bell rings once.
- Device lab (Debug, APEX Dev): exhibit **Old records** beside Sample history: the system's file importer picks an Export Backup (not the live `apex.db`: its last changes may still be in its WAL file, which is not copied), the import runs, the report shows. The database must be empty first (Sample history's Empty).

## Mapping, table by table

Every moment the old app wrote with `new Date().toISOString()` (`sessions.started_at`, `completed_at`, `set_logs.timestamp`) is already UTC to the millisecond, the new format. Days (`programs.activated_date`, `completed_date`, `sessions.date`) are the phone's local `YYYY-MM-DD`. **The old app stored no zone**: every imported moment takes the zone given to the import (the lab gives the phone's own). NEEDS BEN (default taken: the phone's zone at import). The report counts sessions whose old `date` is not their start's day in that zone, so a wrong zone shows.

| Old | New | Rule |
|---|---|---|
| `programs` row with `activated_date` | `program_run` | Each old row is one run (Restart copies the row). `program_id` from `bundled_id` (`functional-athlete`, `functional-athlete-pillars` → `pillars`, `pillars-hypertrophy`), else from its name (legacy rows). `started_on` = `activated_date`. `ended_on`: none while `active`; else `MAX(completed_date or its last workout's day or started_on, started_on)`. A row never activated is no run (counted). A program this build lacks is no run: its sessions come over as workouts without a program (below). |
| `programs.one_rm_values` | `estimated_max` | JSON of old lift id → pounds. For each lift, the value of the latest started run that has one, of a program here or not (2026-12-09). A lift that is no main lift of any built-in program, or a weight outside (0, 10000), is left out. |
| `sessions` | `workout` | `run_id` its program row's run; `week` = `week_number` (must be a week of the program); `session_id` = the program's one session on the weekday `day_template_id` names (the old templates are keyed by weekday); `started_at` as is; `started_zone` the import's zone; `finished_at` = `completed_at`, or, for a session never completed with sets logged, its last logged set's moment; never before the start. Left out: no `started_at`; never completed with nothing logged; a weekday or week the program lacks; a second session of the same run, week and session (the one with more logged sets stays, then the earlier start). `sleep`, `soreness`, `energy` (readiness): no home, dropped. `block_name`, `scheduled_day`, `actual_day`, `name`: worked out from the run, dropped. |
| `set_logs` with status `completed` or `completed_below` | `workout_set` | `exercise_id` through `OldIDs`; `set_number`; `pounds` = `actual_weight`; `reps` = `actual_reps`; `seconds` = `actual_duration` or `actual_time` (both seconds in the old app); `meters` = `actual_distance`, rounded; `logged_at` = `timestamp` (else the workout's start) with the zone. Sets `pending` or `skipped` were not done: not written (counted), which is how this app says skipped. An exercise this build lacks is left out (counted, by old id). A set of a known exercise its session does not list (an ad hoc set, an alternative) is kept: its last time and PRs count it, History's session card lists only the session's exercises. |
| `set_logs.rpe` | `workout_exercise.rpe` | The old app wrote one RPE to every completed set of an exercise: the last logged set's, rounded, when 6 to 10; otherwise left out (counted). |
| `session_protocols` with `completed = 1` | `workout_protocol` | `warmup` → warm-up, `conditioning` → post-workout, by name, when the workout's session lists that protocol in that part (a finisher's row holds its whole line, "5-8 min: KB Swings, Row, or Assault Bike", read as the built-in reads it: its name and its time both match); ticked at the workout's end, as Edit session ticks one: the old app kept no moment. A protocol ticked twice counts once. Others left out (counted). Unticked ones are not written. |
| `sessions` of a program this build lacks | `workout` with no run, week or session | Ben, 2026-12-09 (issue 234): brought over, not left out. The `sessions` rule above, less what only a program gives: no week, session or weekday check, none weighed as done twice; every exercise logged is an add (`workout_change`, as the live workout without a program keeps them), so none counts as added mid-workout; its protocols are left out (`protocolNotInSession`, unticked ones `notDone`): no session lists them. Sets, RPEs, notes and accepted progressions as for any workout. The report says "6 workouts without a program, from Functional Athlete v2" under Brought over; a run of one that brought none over (no session, or none with a start and something done) is still named under Left out, its sessions counted once (as what it held). |
| `sessions.notes` | `workout_note` (no exercise) | Trimmed; empty is nothing. |
| `exercise_notes` | `workout_note` (its exercise) | Through `OldIDs`; trimmed; empty is nothing; an exercise this build lacks is left out. |
| `weight_adjustments` | `workout_progression` | An accepted prompt: `easy` → up, `misses` → down, `pounds` = `new_weight`, taken. Its workout and exercise must have come over; the latest of one exercise in one workout stays. |
| `personal_records` | none | PRs are worked out from the sets (counted, not imported). |
| `run_logs`, `weekly_checkins`, `daily_health`, `exercise_resources`, `exercises` (the library) | none | No home in this app yet: counted. Run pain, body weight and dorsiflexion are NEEDS BEN if he wants them; Whoop is segment 16. |

Rows marked `is_sample = 1` are the old app's sample data: left out, counted. A row whose session is not in the file (the old app deleted a session without its progressions) is counted with what held it. A value the tables would refuse (a weight of 10,000 lb or more, a negative count) is left out and counted, never allowed to stop the import; only the latest run the old app called active stays open; a blank exercise note and a repeated row are counted.

## Old exercises

`OldIDs.exercises` maps every exercise id in his three definitions whose name this build has (46 of 53): the same name, so `lat_pulldown` → `lat-pulldown`, `hip_ir_liftoff` → `90-90-hip-ir-lift-off`, `incline_bench_bb` → `incline-bench-press`, `box_jump_lateral` → `one-foot-lateral-box-jump`, `plyo_pushup` → `plyo-push-up`, `weighted_pullup` → `weighted-pull-up`. No home, so their sets are left out and counted: `agility_drills` (a warm-up protocol here), `broad_jump`, `curls`, `light_farmers_carry`, `nordic_curl`, `sled_push`, `tricep_dips` (the old Functional Athlete and v2 drafts). NEEDS BEN only if the real file holds sets of them.

## Segment 17 (the Release path) will need

The same `bringOver`, reached from a one-time step in APEX (the lab is Debug only): a way to pick the file (the file importer, as here) or the Mac copying it in, shown once when the database is empty, and the report. Nothing in `Store` or `Training` is Debug only.

## Open

- Zone default (above).
- Real data: Ben's phone was unavailable on 2026-12-02 and the old app's iCloud folder on this Mac is empty, so the import has run only on the synthetic fixture.
