# The design export of 2026-12-02: what was received and what it changes

Two exports came that night. The second, final for now, is first below; the first follows it as it was written (pull request 254). **The follow-up list at the end of the second section is the one to brief from**: it is against the final export.

# Second export, 22:45

**Where this stands (design1):** imported, diffed against the first, pictures checked; in its pull request.

**Received:** Ben, 2026-12-02: "I actually replaced the previous 2 zip folders, so they should be under the same name, but those most recent 4 files are everything. It also includes the design system and a checklist we were working on." Four files in Downloads (22:44–22:45): `Home screen redesign brief-project-1-of-2.zip` (199 MB) and `…-2-of-2.zip` (19 MB), the app export, replaced; `APEX Design System.zip` (1.2 MB), the design system project; `APEX Redesign Checklist.md` (313 bytes).

## The import

- Disjoint halves again (part 2: 58 `shots/` and its README). Merged into one zip and imported through `scripts/design-import.py`, unchanged: 207 files (517 `shots/` left out), 4 more than the first: `Final Pass.dc.html`, `final-decisions.md` and their two `_runtime/files` copies. Nothing removed or renamed: the three pages with a middle dot in their name (`Exercise Detail Demo · Accessory`, `· Long Name`, `Program Summary Demo · Ended`) are there under the same names (the importer reads names stored without the UTF-8 flag as UTF-8).
- Every page changed its `_runtime` tag's key (one line each): that alone is the change on 30 pages, among them every page of All exercises, Library, Progress, Settings and the review.

## What the final pass changed

Ben's "one more consistency pass" is `Final Pass.dc.html` and `final-decisions.md` (checklist f20: "re-check every screen against every rule"). Turn 1 applied what locked rules already said; turn 2 locked four questions (c1a, c2a, c3a, c4a: Ben, "i cant even tell any of the differences so just go with what you think is best for each"). Separately, `exercise-decisions.md` turn 54 locked setting an est. 1RM by hand. Every change to a page, found by a token-level diff of each page against the first export:

| Screen (page) | What changed | Does the app now differ? |
|---|---|---|
| **Every 12 px text** (Calendar ×6, Home ×2, History ×9: seven in turn 1 and the two filter chips in turn 2, Session detail ×1, Exercise detail ×2, Run ×4) | 12/600 → 12/500 (turn 1; c3a for History's filter chips). The README's rule "12px text is 12/500 in any colour" was there already; the demos now follow it | **Yes.** The app's `footnote` token is 12/600, taken from the demos (design/README.md's list), and is drawn in 9 views: Home's Recovery card, Calendar's day card, History's rows and pills, the live exercise card, the progression prompt, Reorder, the Note sheet, and the PR rows on Session detail, Workout complete, Program summary and Exercise detail. Not changed here: it moves up to 45 of the 64 app pictures (follow-up 1) |
| **The line under a sheet's title** (Program overview ×9, Program preview ×8, the live workout's Swap ×1) | 13/400 → 12/500, the Helper style (c1a) | **Yes**, where the app's sheets have that line (the lift and block sheets, Change schedule): follow-up 1 |
| **The day markers** (M T W … on Program overview ×14, Program preview ×7) | 12/600 → 12/500 (turn 2: not tappable, so the 12px rule) | **Yes**, the same `footnote` question (follow-up 1) |
| **Uppercase tracking** (Exercise detail ×109, Accessory ×3, Run ×2: 0.5 → 0.6; Home's block names ×8: 0.8 → 0.6) | Every uppercase label at +0.6 | **No**: the app's `eyebrow` and `block-label` are already +0.6 |
| **km → mi** (Home's check-in line and sheet, "32 min · 3.4 mi"; the Workout tab's run card and Logged today) | The sample run in miles (the Units rule) | No: the app's check-in names a workout, and has no run card |
| **Program summary · ended** | Its sample takes Home's ended card's numbers (9 of 55, 90%, 1 PR) | No: sample numbers only |
| **Session detail** (`app/session`) | An exercise's card now opens Exercise detail (`data-nav="exercise"`, a pointer cursor) | **Yes.** AGENTS.md: "Session detail's exercise name opens nothing, as its demo". Follow-up 2 |
| **Program summary** (`app/summary`, `app/summaryEnded`) | Each Main lifts row, each est. 1RM row and each rep-record row now opens Exercise detail | **Yes**: they open nothing in the app. Follow-up 2 |
| **APEX App Demo** | Its map: "Program summary › a lift (main lifts, PRs, rep records)" and Session detail's exercise now lead to Exercise detail ("Back Squat stands in for every lift"), ticked as wired | The two rows above |
| **Exercise detail: Set est. 1RM** (`exercise-decisions.md` turn 54; drawn in Exercise Detail Explorations only, not in the demo) | Locked: e1a, ••• reads Edit exercise · Set est. 1RM · Archive; e2a, a short sheet with ✕ and a blue ✓, the lift's name over one number in lb on the decimal pad, the Helper line "From your sets it's 368 lb. Yours is used until you next log Back Squat; then your sets take over."; your number is used until you next log that lift; e3c, the graph untouched, the header's Now reads "Now · set by hand" while it is in use; e4a, Start program opens the same sheet, titled Start <program>, for each main lift with no est. 1RM, with a line saying the program works its weights out from it, and ✓ on the last starts the program. "This settles Program preview's 'a main lift with no est. 1RM'" | **Yes**: nothing in the app writes an est. 1RM (issue 111, roadmap "Waiting on design"). Follow-up 3 |
| **APEX README.md** | The type scale names Helper for the sheet's title line (c1a), **Denominator 20/700 #7C7E86** (the " / 55" beside a 34px number, c2a), the 12px rule covers tappable chips (c3a), and one exception: **the review's moss eyebrows 12/700 +1.2px** (c4a). The Set est. 1RM rule (above). Settings' last line: "setting est. 1RM by hand is on Exercise detail (••• › Set est. 1RM)" | The review's eyebrow is a new type token, added with the review (follow-up 6). Denominator needs nothing: Program summary already draws " / 55" at 20/700 in `text-muted` (`SummaryTopCard`, through the `program-name` token, 20/700), as c2a says; only its name differs |

The other changed text: `README-1-of-2.md` and `README-2-of-2.md`, the export's file listings (35 lines more each: the new pages and `shots/`). Exercise Detail Explorations' 383 changed lines (194 added, 189 removed) are turn 54's mocks. Turn 1's "Build note: Equipment and Lift type values come from one config list" is already true in the app: each is one type in `Training` (`Equipment.swift`, `LiftType.swift`).

**No built screen's layout or behaviour changed but the two "opens Exercise detail" wirings and Set est. 1RM**, and no new screen's design changed but its type.

## The design system

- **What it is:** the design system project itself (`APEX Design System/`, 42 files): `README.md`, `tokens.json`, `tokens.css`, `api/tokens.md`, `foundations/` (colours, typography, spacing pages), `context/`, `references/`, `screens/`, `archived/`, `fonts/`, `uploads/`, a manifest and a migration report (`assets/notes/MIGRATION-REPORT.md`: the project was moved into the design tool's new Design System type, every file carried byte for byte).
- **How it came in before:** in July, before the split, as `docs/design-system/` at the repo's root (the React Native redesign, issue 61); since the split the iOS side has read the design system from `design/export/APEX README.md` (AGENTS.md: it "is the design system and `_ds/` is stale"), and `tokens.json` is written from it. `docs/` at the root is "shared history from before the split", so this one is put at **`apex-ios/design/system/`**, exactly as received (`diff -r` against the zip: identical), beside the export; `docs/design-system/` is left as the history it is.
- **Against what the repo holds:** its `README.md` is **byte-identical** to the final export's `APEX README.md`, so the app's design system did not change by arriving this way. Against `docs/design-system/`: the July README, `foundations/spacing.html` and `foundations/typography.html` differ (it is the newer system), and it adds `tokens.json`, `tokens.css`, `api/tokens.md`, `archived/`, `fonts/`, `uploads/`, the RPE brief; it lacks July's `drafts/`, `specimens/` and `templates/`.
- **Against `tokens.json`, value by value** (its `tokens.json`: 18 colours, 15 type styles, 7 spacings, 3 radii):
  - **Colours: all equal.** Its names differ from ours (`border-lt` = our `border-top`, `text-2` = `text-secondary`, `logged` = `moss`, `logged-tint` = `moss-tint`, `chart-series-light` = `chart-series`); `tonal` rgba(237,238,240,0.06) = our `tonal-fill` #EDEEF00F.
  - **Spacing and radii: all equal** (`space-screen` 20, card 14 × 16, card gap 12, label 8, section 24, tap 44; radii 10, 6, 999).
  - **Type: one differs.** `tab-title` is 28/800 **−0.4** there; ours is 28/800 with no tracking. Not new: the demos drew −0.4 on every 28 px title before tonight too, so it is a gap the app has had, not a value the design system changed. Listed as follow-up 1. Theirs alone: `index` 11/700, `chart-label` 10/600, `wordmark` 34/800 (our `size.wordmark`), none a change.
  - **`tokens.json` is not changed in this pull request.** The one value the final pass changed (12 px at 500) waits for its own (follow-up 1).

## The checklist and the audit

- `checklist.md`, beside this page: Ben's "APEX Redesign Checklist", as received. It came empty: its items are stored on the design tool's page ("The items are stored with this page and will appear here in a moment"), not in the file.
- `mismatches.md`, beside this page, unchanged: a read-only audit (written by a subagent of the lead's) of the final export's demos against the design system, about 42 mismatches (tint strengths, unnamed text styles, the 12px rule still broken 40 times, the old grey #55575F), which Ben fixes at the source in Claude Design.

## States

All 60 states rendered against the final export with no failure: **no state lost a switch or a tap target**, so `states.json` needs no fix.

## The pictures

`make mocks` on the final export (the Mac's turn taken; load under 20 when started): git showed 27 images changed. Each was compared with main's by pixel (pixels off by more than 16 in any channel, and the box they lie in), then the changed area of each opened old beside new (crops with `sips`):

| Kept, a change in the design (23) | What is seen |
|---|---|
| `calendar.today`, `calendar.done`, `calendar.otherMonth`, `calendar.twoSessions` | The day card's "Recovery 78% · Sleep 84% · Strain 6.2" line at 12/500, lighter (one band, about 8,000 px) |
| `home.workoutDay`, `home.paused`, `home.noProgram` | The Recovery card's 12 px line lighter; the block names' tracking; the check-in's line "Tue’s run · 32 min · 3.4 mi" (was 5.4 km) |
| `home.checkIn` | The check-in sheet's run line in miles |
| `history.list` | Every row's 12 px lines and the pills at 500 |
| `overview.weeks`, `overview.progression`, `overview.paused`, `preview.weeks`, `preview.progression` | The day markers M T W … at 12/500 (one 25 px band, about 790 px) |
| `overview.lift`, `preview.lift`, `overview.block`, `preview.block`, `overview.schedule` | The line under the sheet's title at 12/500 ("In Summit · from your est. 1RM 368 lb", 13/400 before), the content under it a hair higher |
| `session.read` | The PR line "5-rep record · 45 lb" at 12/500 |
| `summary.ended` | The ended sample's numbers: 9 / 55, 90%, 1 PR (were 12, 86%, 3) |
| `workout.restDay` | The run card: 3.4 mi (was 5.4 km) |
| `exercise.accessory` | The weekday label's tracking, 0.5 → 0.6 (94 px; barely visible) |

| Left as on main, not a change (4) | Why |
|---|---|
| `history.filter`, `live.failure` | 0 pixels differ by more than 16: the same picture, encoded differently |
| `progress.all`, `progress.year` | The chart band only (x 202–1034, y 728–1443), and Progress's page did not change but for its `_runtime` key: the renderer catching the charts at different moments. `progress.all` was found flaky in the first export; **`progress.year` is flaky too** |

The app's own pictures do not move in this pull request: `tokens.json` is unchanged.

## Where the final export differs from what Ben said this week

The first section's four, as they now stand:

1. **Backup in Settings vs the backup decision** (issue 224): unchanged, still manual Export / Import against the iCloud design put on the back burner.
2. **Where an est. 1RM is entered: settled, and it agrees with him.** Turn 54 locks both: by hand on Exercise detail (••• › Set est. 1RM), and at Start for each main lift with none (e4a), which is what Ben asked for on 2026-11-29 ("you've never done this workout before. What do you think your 1 rep max is?"). Only one difference: he said "or in a small onboarding", and there is none.
3. **The pain check-in's subject** (issue 208): unchanged; the final export's sample check-in is now "Tue’s run · 32 min · 3.4 mi", a run.
4. **Units**: unchanged.

And from "Decided by Ben" (`design/README.md`): every row still stands. The final pass touched none of what those rows correct (Monday-first tiles, bar widths, block names, sheet fill, the Program card's name, the rest-day card, the warm-up's "13 min", Remaining sets, the menus' icons, the deload tag, the done check): the export still draws each as its row's "The export says" column describes, and Ben's words still win.

## Follow-up work, against the final export, in build order

| # | Work | Size | Depends on |
|---|---|---|---|
| 1 | **Design consistency** (alone, when no other worker has pictures in flight; with the fixes Ben is settling from `mismatches.md`): `footnote` 12/600 → 12/500 in `tokens.json`, drawn in 9 views (Home's Recovery card, Calendar's day card, History's rows and pills, the live exercise card, the progression prompt, Reorder, the Note sheet, the PR rows on Session detail, Workout complete, Program summary and Exercise detail); it moves up to 45 of the 64 app pictures: Calendar 7, Exercise 5, History 2, Home 4, Live 12, Progress 5, Session 3, Summary 3, Workout 4. Beside it: the large title's **−0.4 tracking** (`tab-title`, a gap the app has had: every tab and every pushed page's large title), and the line under a sheet's title at Helper 12/500 (c1a) | one PR | the lead's word |
| 2 | **Session detail and Program summary open Exercise detail**: an exercise's card on Session detail, and each Main lifts, est. 1RM and rep-record row on Program summary, push the lift's Exercise detail | one PR | segment 13 (Exercise detail) |
| 3 | **Set est. 1RM**: Exercise detail's ••• item and its sheet (e1a, e2a), "Now · set by hand" (e3c), the rule "yours until you next log it", and Start program asking for each main lift with none (e4a). Writes `estimated_max` (the table exists) | one PR, maybe two (Exercise detail; then Start) | segment 13; settles issue 111's open part |
| 4 | **Launch screen**: the icon's A mark on #090A0C as `UILaunchScreen`, no splash | small | nothing |
| 5 | **Keyboard rule** in the built sheets (24 pt clear above the keyboard bar, nothing under it) | small, or one PR | nothing |
| 6 | **Program review**: the six frames, taps, ✕ and View program summary, the creed, motion r1–r5; its eyebrows 12/700 +1.2px (c4a), its own type token | one PR, maybe two | segments 6 and 15 |
| 7 | **Units, the foundation**: Weight and Distance settings, one formatter for every number with a unit | one PR | Ben, for where a setting is stored |
| 8 | **Settings**: the screen from Home's gear, motion g1–g3; WHOOP waits on segment 16, Apple Health on Ben (HealthKit), Backup on Ben (conflict 1), the Pain check-in switch on 10 | one PR | 7 |
| 9 | **Run tab**: storage, the tab, Log / Edit run, the detail sheet, Runs, Trends, motion u1–u5, states and a journey; its 12 px text at 500 and labels at +0.6 as the final pass drew them | a segment | 7; Progress's charts (done) |
| 10 | **The check-in about a run** and its notification | one PR | 9, issue 208 |
| 11 | **Units through the app** | a segment | 7 |

# First export (pull request 254)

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
