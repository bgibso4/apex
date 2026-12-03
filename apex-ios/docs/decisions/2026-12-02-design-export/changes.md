# The design export of 2026-12-02: what was received and what it changes

**Where this stands (design1, 2026-12-02 night):** imported, diffed and written up in pull request 254; a second agent checked this page against the raw diffs and its corrections are in.

**Received:** Ben, 2026-12-02: "the downloads folder now has the latest zip folders ... Claude split it up into two ... the run, settings, and a couple other screens are done now, but we also might have made some tweaks to the app itself since I last exported. I will also be doing one more consistency pass across the app. And that will come as an additional diff later on." Two zips, `Home screen redesign brief-project-1-of-2.zip` (199 MB) and `…-2-of-2.zip` (16 MB).

## How the two parts fit, and the import

- **Disjoint halves of one tree.** No path is in both. Part 2 holds 50 files of `shots/` (which the import leaves out) and its own `README-2-of-2.md`; part 1 holds everything else (636 files, 434 of them `shots/`). Both READMEs say: "Unpack all 2 into one folder to get the whole project."
- **One zip was made** of the two (a script in the session's scratchpad that copies every entry of both into one zip and stops on a path present in both with different bytes: none was), and imported with `make design-import ZIP=<it>`. `scripts/design-import.py` is unchanged.
- **Counts:** 203 files imported (484 `shots/` left out), against 100 in the old export. Removed: `README.md` only, replaced by `README-1-of-2.md` and `README-2-of-2.md` (the export's own listing of its zips). Added: 103 files, of which 90 are `_runtime/` (below) and 13 are the new screens' pages and logs. Nothing the old export had is missing.
- **`_runtime/` (new, 19 MB):** the design tool now exports a way to open the pages from a folder: `_runtime/open-from-disk.js`, a local React (`react.js`, `react-dom.js`), and a `.js` copy of every page and file (`_runtime/files/…`). Every page gained one line in its `<head>`, `<script src="./_runtime/open-from-disk.js" data-key="…">`, which "does nothing on a web server" (its first line). `make mocks` serves the pages over HTTP, so it changes nothing there. It is imported as received ("`export/` is never edited by hand"); it adds 19 MB of copies to git. Whether the importer should leave it out, as it leaves out `shots/`, is a question for the lead (a script change, not made).

## What changed in the demos

Every demo page was compared with the old one once that `<head>` line is taken out (a script that removes the `_runtime` script tag and the joined `<head><meta>` line, then counts changed lines):

| Changed lines | Pages |
|---|---|
| 0 | **46 pages**: every page of a built screen (`app/accessory`, `calendar`, `exercise`, `exercises`, `history`, `home`, `library`, `live`, `preview`, `program`, `progress`, `session`, `summary`, `summaryEnded`, `workout`) and every other Demo and Explorations page that existed before, but the three below |
| 20 | `APEX App Demo.dc.html`: wiring only. The review joins the pages (`review`), a new demo switch "Today's workout · Last session" makes Workout complete's Done open the review (`swap:workout:done`), ✕ and View program summary leave it for Home or the summary (`leaveReview`) |
| 160 | `Motion Explorations.dc.html`: turns 6 to 8 (the review, Run, Settings) |
| 272 | `Run Explorations.dc.html`: turns 4 to 24 |

**So no built screen's design changed.** Ben's "we also might have made some tweaks to the app itself" found nothing in this export: the tweaks, if any, come with his consistency pass.

## New screens

### Run tab

- **Files:** `Run Demo.dc.html` (new), `app/run.dc.html` (new, the phone-only page the App Demo's Run tab shows), `Run Explorations.dc.html` (turns 4–24 added), `run-decisions.md` (+233 lines), the README's "Run tab" rule (new) and its motion line, Motion Explorations turn 7.
- **Locked** (run-decisions; highest turn wins): scope, runs logged by hand, running only (a cardio-focus setting and live GPS runs later; a run inside a program session is done in the Workout tab). The tab: the **Last run** card (date top right, distance as the hero with where and how long ago, the last eight runs' distances as small bars, this one blue, no caption: 6a; Time · Pace · Pain · After; the blue Log a run), **Recent runs** (the four latest in the date-tile row, then Show all), **Trends** tiles (Distance / week, Runs / week, Pace, Pain; dark weeks under a white 4-week line, Pace a dot a week, Pain only its two 4-week lines, After dotted: 28b). A tile pushes **Trends**: Progress's range control (with Program the stepper steps through programs by name: Ben, 2026-12-02), five graphs stacked (Distance / week, Runs / week, Pace, Pain during, Pain after: 27c), each with its number at the right (7b, no hero), a 4-week average line over the weeks (26a), one drag rule across all five (8a). **Runs** (Show all): a card per month (9a). **A run's detail sheet** (20a): the date as title, the Distance | Time card with pace, Where, Pain during, Pain after, RPE, Note; ••• Edit run / Delete run (Apple's dialog). **Log a run / Edit run** (the same large sheet): date chip opening the calendar (no future days), Distance | Time in one tonal card with Pace at its foot (12b, 15b), both typed (25a: decimal pad for distance, number pad for time, digits filling from the right: replaces the time wheels of 13a and 18a), Where Outside · Treadmill, starting on Treadmill, an Intervals switch row (21a), Pain during, and **Pain after only when the run is dated before today, by calendar date; never for a run dated today** (turns 14, 16), and **a Pain after saved there is that run's check-in**: Home stops asking (turn 14), RPE, Note; Pain uses Home check-in's slider and RPE the workout's RPE row, as built (turn 21); the keyboard bar's arrows move between Distance, Time and the Note; the sheet's content always ends with 58 pt under the last field (turn 12); ✓ blue once there is a distance and a time (Edit run: once something changes); Delete run asks in Apple's dialog, "Delete run?" with a red Delete Run. Naming: card and rows "Pain 2 · After 3", sheets "Pain during / Pain after" (23e).
- **Motion** (Locked, Motion Explorations turn 7): u1 Trends' range chips morph as Progress's (600 ms), u2 the stepper slides 40 px (420 ms), u3 a saved run opens at its place in Recent runs (450 ms, soft ease-out, fading in after 160 ms, blue tint fading), the oldest folding away, Last run crossfading 300 ms; u4 a deleted row slides left as it fades (260 ms), the gap closing (420 ms); u5 Pain after grows open (450 ms). Saving a run is the success haptic.
- **Open:** none on the Run screens ("Nothing open on the Run screens", turn 20).
- **Roadmap:** "Waiting on design" → a new segment (it is not in the numbered list). Needs a table of runs (a migration) and its storage protocol, and builds its distances through the units rule (below).

### Settings

- **Files:** `Settings Demo.dc.html`, `Settings Explorations.dc.html`, `app/settings.dc.html` (all new), `settings-decisions.md` (new), the README's "Settings" rule (new), the README's **Units** rule (new, app-wide), Motion Explorations turn 8.
- **Locked:** 1a, one screen, the controls in the rows, grouped cards with iOS footers; pushed from Home's gear. 2b, General: **Weight lb | kg and Distance mi | km**, two segmented controls, each switching the whole app (pace follows distance). 3a, Cardio focus, the system pull-down with Running ticked. Notifications: Rest timer (when a rest ends with APEX closed) and Pain check-in (the morning after a run), switches. Connections: WHOOP (whoop-off: a blue Connect, the whole row starts sign-in; Connected in grey, a tap asks "Disconnect WHOOP?" with "Recovery, sleep and strain stop syncing. What has already synced stays." and a red Disconnect) and Apple Health (a switch: workouts and runs saved to Health). Backup: Export backup (the system share sheet; the hint shows the last export) and Import backup ("Import backup?", "Everything in APEX is replaced by the backup's workouts, runs and programs. This can't be undone.", a red Import, then the Files picker). About: Privacy policy ›, Version. Every dialog, menu, share sheet and picker is Apple's own (Ben: "Make sure were using apples dialog boxes though"). Not in Settings: ending a program, the device lab, deleting all data; setting an est. 1RM by hand "belongs on Exercise detail (to design)".
- **Motion** (Locked, turn 8): g1 Apple's segmented control (250 ms, no bounce); g2 WHOOP's state crossfades (200 ms) with a small system spinner before "Connecting…"; g3 "Last export" fades in (240 ms).
- **Roadmap:** "Waiting on design" → buildable. Parts of it depend on others: WHOOP on segment 16; Apple Health is a new outside system (HealthKit), a technology choice for Ben and a gateway; Export and Import backup touch segment 16's backup (see the conflicts below); the Pain check-in notification needs the check-in's subject settled (issue 208).

### Program review (the program-complete moment)

- **Files:** `Program Review Demo.dc.html`, `app/review.dc.html`, `Program Complete Explorations.dc.html`, `complete-decisions.md` (all new); the README's "Program review" rule and motion line; Motion Explorations turn 6; the App Demo's "Last session" switch.
- **Locked:** the last session of a program ends on Workout complete like any other, and its **Done opens the review** instead of going back to the Workout tab (3c). Full screen, dark with a moss glow, no fireworks or trophy. Six frames, one big thing each (2a): the program; showing up (sessions done of planned, adherence, best streak, missed); stronger (the biggest main-lift gain, the next lifts start → end); personal records (the count, the first three, a blue "and N more" that opens the rest in place: 4c); protocols (done in 75%+ of sessions, each done/planned); the end ("That was <program>", then the creed as the headline: Launch turn 2a). Segmented bars across the top; tap right for the next frame, left for the one before; never moves on by itself; past bars fully white. Under the bars the title and a bare white ✕ (20 px, 44 pt tap area: 4a, 5a); ✕ goes Home. No Done. View program summary, grey on every frame and blue on the last, opens the Program summary, whose Back goes Home. The numbers are the Program summary's own.
- **Motion** (Locked, turn 6): r1 fade-through from Workout complete (out 200 ms, the ground in 260 ms, frame 1's content rising 12 px over 420 ms); r2 each frame's content rises 12 px over 360 ms; r3 the hero number counts up from 0 (700 ms); r4 "and 6 more" opens to its real height over 450 ms (cubic-bezier(.25,.8,.25,1)), rows fading in after 140 ms; r5 ✕ and View program summary fade through (300 ms); View program summary turns blue with a 180 ms colour fade.
- **Roadmap:** settles "Program-complete moment" in "Waiting on design" (it was open: "a takeover, or Home's earned card and the summary carry it"): it is a takeover after the last session, and Home's program-complete card (segment 7) stays as built. Joins the live workout's finishing (segment 6) and the Program summary (15); everything it shows is already worked out by `ProgramSummary`.

### Launch screen

- **Files:** `Launch Screen Explorations.dc.html`, `launch-decisions.md` (new), the README's "Launch screen" rule.
- **Locked:** 1b, Apple's launch screen (`UILaunchScreen`), the app icon's A mark centred on APEX's background (#090A0C) in the icon's white, nothing else; no splash of APEX's own after it: Home appears as soon as it is ready (Ben: "I like the C option but i think it slows things down too much"). 2a, the creed moves to the review's last frame.
- **In the app today:** `project.yml` sets `INFOPLIST_KEY_UILaunchScreen_Generation: YES`, a blank launch screen.
- **Roadmap:** "Launch · Small" → buildable.

## Changed, for screens already built

No built screen's demo, decision log or `inventory.md` changed (above). The one shared log that changed, `motion-decisions.md`, gained turns 6 to 8 only, all three about the new screens. What changed is three app-wide rules in `APEX README.md`, which reach built screens:

| Rule | What changed | Does the app now differ? |
|---|---|---|
| **Keyboard** (Forms and editing) | Added (owner 2026-11-28, Run Explorations turn 13): "With a keyboard up, a sheet's scrolling area ends at the top of the keyboard's bar, so the tapped field sits above it with at least 24pt clear and everything below can be scrolled up into view; nothing stays under the keyboard." | **To check** in every sheet with a text field: the Note sheet (live workout), New exercise, Session detail's edit form (pushed page, the same rule in spirit), the set and time editors' 123 mode. Not checked tonight (no build) |
| **Units** (Forms and editing, new) | "Two settings in Settings, Weight (lb ↔ kg) and Distance (mi ↔ km), each switching the whole app (pace follows distance) ... Every number that carries a unit goes through them; no screen hard-codes a unit. Mocks and demos use lb and mi." | **Yes.** The app writes "lb" in its words and its columns throughout (the live workout, Workout complete, Session detail, the progression prompt, a lift's sheet, Exercise detail, Progress, the lock-screen card) and keeps pounds in the database (`workout_set` "pounds as entered", `estimated_max` "in pounds"). Storage can stay in pounds and meters; what is shown must go through one formatter that reads the setting. A distance in a workout is in meters today (decision 7): whether a workout's meters follow mi ↔ km is not said |
| **Pickers** (Forms and editing) | One exception added: "a run's time is typed on the number pad, with its distance". | No: no built screen has a run. The live workout's time editor keeps its wheels |

The README's other new lines are the new screens' (Run tab, Settings, Program review, Launch screen, and their motion lines). No design-system value changed: no colour, type size, spacing, radius or motion token of the README was touched.

## Tokens

**Unchanged.** `tokens.json` needs nothing for the built screens. The new screens' motion values (r1–r5, u1–u5, g1–g3) become tokens when each screen is built, as every screen's have.

## The pictures

All 60 states rendered with no failure: **no state lost a switch or a tap target**, so `states.json` needs no fix. Git showed four images as changed; each was opened beside the old one and, where needed, rendered again and compared by pixel (a scratchpad script: pixels off by more than 16 in any channel):

| State | Finding | Kept |
|---|---|---|
| `calendar.otherMonth` | 0 pixels differ by more than 16: the same picture, encoded differently. Stable 3 of 3 renders | main's (restored) |
| `progress.program` | Rendered again, it came back identical to main's | main's |
| `progress.all` | 3,708 pixels in the chart area (x 202–1034, y 728–1443). Renders differ from each other (2 of 3 the same): the demo is unchanged, so this is the renderer catching the charts at different moments, a flaky state | main's (restored). **A renderer issue to file**: `progress.all` is not steady |
| `live.timeEditor` | The bar now shows the session's name ("Upper Strength · Heavy Pull") over the progress bar; before, the bar was empty. The page is scrolled under the bar, where the design shows the mini title, so the new one is the right picture. Stable 3 of 3 | **the new render** |

The app's own reference pictures (`SnapshotTests/__Snapshots__/`) do not move: no token changed.

## Where the export differs from what Ben said this week

The "Decided by Ben" and "Decided on the phone" rows (`design/README.md`) all still stand as written: the demos they correct did not change, so each "The export says" column is still true. Ben's later words win. The new export adds these differences:

1. **Backup in Settings vs the backup decision of this morning** (`docs/decisions/2026-12-02-backup`, issue 224). Ben put the automatic iCloud backup "on the back burner, not skipped", and that page listed "Settings › Backup: the last copy, a failure, Back up now, Restore" as not designed. The export now designs Settings' Backup as a **manual** file: Export backup (share sheet) and Import backup (Files picker, everything replaced). Not a contradiction (the restore is "put back whole, never merged" in both), but a different mechanism from the one the backup page recommended, and the place it said was undesigned now is. Which to build first is Ben's.
2. **Where an est. 1RM is entered.** Ben, 2026-11-29 (roadmap, "Waiting on design"): at Start ("What do you think your 1 rep max is?") or in a small onboarding. The Settings log: "setting est. 1RM by hand belongs on Exercise detail (to design)". Both can exist; neither is designed.
3. **The pain check-in's subject** (issue 208, NEEDS BEN). Settings' notification is "Pain check-in (the morning after a run)"; the app's check-in asks about the latest finished workout, as the Run tab did not exist. With runs logged, the design's check-in is about a run, a run's own sheet asks Pain after when it is dated before today, and a Pain after saved there is that run's check-in, so Home stops asking (Run tab rule; run-decisions turn 14). Issue 208 should be answered with this in hand.
4. **Units.** Ben's words in the export (run-decisions turn 5, "this is a requirement that the app will be able to change its units ... Those have been protected by tokens") say units were already protected; the app shows "lb" everywhere and stores pounds. Not a conflict with his words, but a claim the app does not meet yet (the follow-up "Units" below).

## Follow-up work, by screen, in the order to build it

| # | Work | Size | Depends on |
|---|---|---|---|
| 1 | **Launch screen**: the icon's A mark on #090A0C as `UILaunchScreen` (an image asset and the Info.plist keys in `project.yml`), no splash | small | nothing |
| 2 | **Keyboard rule** in the built sheets: check each sheet with a field against "24 pt clear, nothing under the keyboard", fix what fails | small, or one PR if several fail | nothing |
| 3 | **Program review**: the takeover after the last session's Done (the six frames from `ProgramSummary`'s numbers, the bars, the taps, ✕ and View program summary, the creed), its motion r1–r5, its designed states | one PR, maybe two (screen, then motion) | segment 6 and 15 (done) |
| 4 | **Units, the foundation**: Weight and Distance as stored settings, one formatter every shown number with a unit goes through (pounds and meters stay in the database) | one PR | Ben, for where a setting is stored (it is user data: a table or the defaults) |
| 5 | **Settings**: the screen pushed from Home's gear (General with the units and Cardio focus, Notifications, About; Connections and Backup rows wired as their parts arrive), its motion g1–g3 | one PR | 4; WHOOP's row on segment 16; Apple Health on Ben's technology choice (HealthKit); Backup on Ben's answer to conflict 1; the Pain check-in switch on 8 |
| 6 | **Run tab**: the run table and its storage, the tab (Last run, Recent runs, Trends tiles), Log a run / Edit run, the detail sheet, Runs, Trends, the motion u1–u5, designed states and a journey | a segment (about four PRs: storage and the tab, the sheets, Runs and Trends, motion) | 4; Progress's charts and range control (done) |
| 7 | **Units, through the app**: every built screen's "lb" and weights through the formatter, and kg tried end to end | a segment (many screens, mechanical) | 4 |
| 8 | **The check-in about a run** (a Pain after saved in the run's sheet is its check-in, and Home stops asking) and the Pain check-in notification | one PR | 6, issue 208 |

New designed states come with each segment's own work (none of the new pages has a `states.json` entry yet: a picture is added with the screen it tests).
