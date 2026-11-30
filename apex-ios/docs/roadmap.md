# APEX native · roadmap

The ordered list of product segments. One segment is one pull request and one session; a segment that turns out to be more is split in its plan (1a, 1b, 1c). Written on 2026-11-27 as the foundation finished, from `design/export/inventory.md` (updated 2026-11-12) and what the export holds beyond it. The order is a proposal: Ben or the lead may reorder it; a session takes the first segment that is not done.

How to read it:

- **Design** names the reference build and the log that settles questions. Only options stamped Locked count; the notes file, where there is one, lists what the demo cannot show.
- **Brings** is what the segment adds besides its screens: tables, a module, a rule that later segments use.
- A segment adds its designed states to `design/states.json`, one picture each, and a journey for each real flow it brings: one launch walks the whole flow, and a new journey passes ten times in a row before it merges (`AGENTS.md`, "Where tests go").
- Tick a segment here in the pull request that finishes it.
- **A technology choice goes to Ben before its segment starts**, with the options looked up: a library, a framework that reaches outside the app, an architecture choice (Ben, 2026-11-28). "Never wait on Ben" covers building screens from his mocks, not choosing what they are built on. The choices known today are under "Technology choices that go to Ben first".

## The order, and why

The app is useful to Ben only once he can run a program and log a workout in it, so the list walks the path the data takes: choose a program, see it, train, then look back. Each screen arrives when the data it shows exists, so every picture is drawn from real records made by an earlier segment and never from a stand-in. The screens that only look back (History to Program summary) come after the one that writes sessions. Bringing over his old records and the server pieces come once the tables have stopped moving.

## Segments

| # | Segment | Design | Brings | Needs first |
|---|---|---|---|---|
| 1a ✓ | **Programs: the store and the Library.** The Library (Active, All programs). Home's No program card opens it. Done 2026-11-29, pull request 102, plan `docs/plans/2026-11-27-programs-library.md` | `Library Demo`; `overview-decisions.md` (Library turns 1 to 4) | The store: the SQL database on the phone (GRDB behind its gateway), its first table (a run of a built-in program), and the rules every later table follows (`AGENTS.md`, "Data"). The `Training` module's first types; the three built-in programs as code. A failure of the store shown on the screen. The check that holds every outside dependency to its gateway | nothing |
| 1b ✓ | **The program preview and Start.** A Programs card opens its preview (the top card, Weeks, Start pinned above the tab bar), Start starts the program, and Home shows it. Done 2026-11-29, pull request 110, plan `docs/plans/2026-11-29-program-preview-start.md` | `Program Preview Demo`; `overview-decisions.md` (overview turns 11 to 13) | What a program's week is (its sessions and their weekdays). What Start writes: a run ends when the next one starts, and the current run is the one not ended (migration `v2`). Home reading the run. A database of the UI tests' own, emptied when a journey asks; the journey that starts a program, kills the app and finds it active. Defaults taken where the design is open: a started program begins that day, the alert's wording | 1a |
| 1c ✓ | **The preview's Progression.** The Weeks \| Progression switch; Progression (main lifts in pounds from the est. 1RM, or in percentages for a lift with none; the Accessories row; the Blocks rows); the lift sheet and the block sheet. Done 2026-11-29, plan `docs/plans/2026-11-29-preview-progression.md` | `Program Preview Demo`; `overview-decisions.md` (overview turns 2 to 8 and 11 to 13) | The built-in programs' main lifts and their weekly sets, reps and percentages; a block's RPE cap and accessory work; est. 1RMs in the database, one row per lift (migration `v3`); a planned weight to the nearest 5 lb; the app's first sheet; a picture of the whole window, sheet included. The day a week opens on is the program's (Ben, 2026-11-29: Sunday) | 1b |
| 1d ✓ | **The large title and the motion.** What 1a to 1c left for every pushed screen: the large title that pulling down brings in, and the motion (Programs' labels and cards rise in, a card presses in, the week bars grow). Done 2026-11-29, plan `docs/plans/2026-11-29-large-title-motion.md` | `Program Preview Demo` (the script at its foot); `APEX README.md`, "Program screens motion" | One shared piece for a pushed screen's title; motion tokens and a way to keep pictures still under SwiftUI's own animations | 1c |
| 2a ✓ | **The program overview, read only.** The active program's top card (the week the run is in, bars with progress, day tiles, Started and Ends), Weeks (This week, then every week with its dates), Progression (each lift's work this week, the lift and block sheets), ••• with Browse programs. Home's card and the active card in Programs open it. Done 2026-11-29, pull request 118, plan `docs/plans/2026-11-29-program-overview.md` | `Program Overview Demo`; `overview-decisions.md` (turns 1 to 11) | The dates of a run's weeks and sessions, from the day it started. One content model and one page for a program's two screens (`AGENTS.md`, "A program's two screens"). Nothing says a session is done until segment 5 records one | 1d |
| 2b ✓ | **End program.** The system dialog ("End program?", a red End Program), the run's last day written, Home's "No Active Program" naming what ended from storage. Done 2026-11-30, plan `docs/plans/2026-11-29-end-program.md` | `Program Overview Demo`; `overview-decisions.md` (turns 14 and 15) | The first write after Start (`ended_on` is there: no migration). It lands on Home until the Program summary exists (segment 15): a default for Ben | 2a |
| 2c ✓ | **Pause and resume.** The dialog, the paused card on the overview, the grey current week, Ends "—", undated sessions, Resume program in the menu and on the card. Done 2026-11-30, pull requests 122 (the mock renderer) and 123, plan `docs/plans/2026-11-30-pause-resume.md` | `Program Overview Demo`; `overview-decisions.md` (turns 16 to 19) | A table of pauses (migration `v4`), and the rule of turn 19 as arithmetic on a run's dates: a pause moves what it holds by whole weeks, and a day past an open pause is not known (`AGENTS.md`, "A program's two screens"). `make mocks` taps a control that shows no text, so the states behind ••• have mocks. Home shows the pause on the card it has ("Paused · Week 3 of 11"); Home's paused card is segment 3 | 2b |
| 2d ✓ | **Change schedule.** The content-height sheet: seven day pills, Your week, "Starts next week", Save. Done 2026-11-30, plan `docs/plans/2026-11-30-change-schedule.md` | `Program Overview Demo`; `overview-decisions.md` (turns 20 to 22) | A table of the days Ben chose for a run's week to open on (migration `v5`), and the choice as a step in the list of a run's weeks, applied with the pauses in the order they happened: the week in progress stays, the next opens on the chosen day, sessions keep their place in the week (`AGENTS.md`, "A program's two screens"). Save plays SwiftUI's success haptic, one line; which haptic suits which moment is still Ben's to judge on the phone (below) | 2c |
| 2e | **A session's preview.** A session's row in the overview opens it. Recommended with segment 4, where its mock is: the overview demo does not wire it | `Workout Landing Demo`; `workout-decisions.md` | Every session's exercises, which no program holds yet | 2a |
| 3 | **Home with a program.** Workout day and rest day, the This week card, Up next | `Home Demo`; `home-decisions.md` | Home's states that need only a program. `home.workoutDay` already has a mock. The mock shows Whoop's recovery figure, which has no data until segment 16: the session takes the design's no-data form, or files the gap | 1b |
| 4 | **The Workout tab at rest.** This week, today's session, Start Workout | `Workout Landing Demo`; `workout-decisions.md`, `workout-notes.md` | The week's states (done, missed, more than one session a day) | 2a |
| 5 | **The live workout: logging.** Sets, weights and reps, the rest timer, swapping and adding an exercise, leaving and resuming | `Workout Session Demo`; `workout-decisions.md`, `logging-decisions.md`, `workout-notes.md` | The session tables. The logging rules, on the Mac. The largest segment: split it in its plan if the picture count or the rules call for it. **The rest timer is a Live Activity** (Ben, 2026-11-29: "This should be a live activity"), which July's spec had ruled out: a technology choice for Ben before this segment starts | 4 |
| 6 | **The live workout: finishing.** Workout complete, PRs in the moment, the motion and haptics of the flow | `Workout Session Demo`, `Motion Explorations` turns 2 and 3; `motion-decisions.md` | The PR rule (estimated 1RM and rep records at 1, 3, 5, 8, 12, 15). The RPE progression that sets next week's weights. Haptics wait for one pass on the phone (inventory, #4) | 5 |
| 7 | **Home, the rest of its states.** Resume, evening, check-in, program complete | `Home Demo`; `home-decisions.md` | The next-day pain check-in (a neutral 0 to 10 scale) | 5 |
| 8 | **History.** The session list and its filter sheet | `History Demo`; `history-decisions.md` | Muscle tags per exercise, for the body part filter | 5 |
| 9 | **Session detail.** Read and edit | `Session Detail Demo`; `session-decisions.md` | Editing a finished session, and what that does to PRs | 8 |
| 10 | **Calendar.** | `Calendar Demo`; `calendar-decisions.md` | A session done on another day than planned. The follow-ups in the inventory are not designed yet (below) | 5 |
| 11 | **Bring the old records over.** Read the React Native app's database once and write its sessions, programs and runs into the new tables | none: no screen beyond a one-time step | Real history for every screen after it. Needs Ben: when, and whether it runs on his phone from the old app's file or from the Cloudflare copy | 9 |
| 12 | **Progress.** The tab's landing: Strength, Consistency, Protocols. **Needs the charts investigation first** (below) | `Progress Demo`; `progress-decisions.md` | The estimated 1RM per main lift (average of the best 3 sessions) | 9 |
| 13 | **Exercise detail.** A main lift, an accessory, rep records, sessions | `Exercise Detail Demo` and its two variants; `exercise-decisions.md`, `exercise-detail-notes.md` | Exercises keyed by ID. Link previews are still open in the notes | 12 |
| 14 | **All exercises.** The list, add an exercise, archive and restore | `All Exercises Demo`; `exercises-decisions.md` | Archive joins Exercise detail's menu | 13 |
| 15 | **Program summary.** Mid-program and ended | `Program Summary Demo`, `Program Summary Demo · Ended`; `summary-decisions.md` | Body part balance. The end of a program, from Home's earned card | 9 |
| 16 | **Backup and Whoop.** The automatic backup, **iCloud first** with Cloudflare as a possible second (Ben, 2026-11-29: "Primarily iCloud we can start with. Cloudflare can maybe be a secondary backup"), a way to restore from it, Whoop sign-in and the health figures Home shows | none yet for sign-in; Home's health bar is in `Home Demo` | Touches the Worker and its database: that pull request waits for Ben (`AGENTS.md`, "Merging") | 5 |
| 17 | **Cutover.** The native app replaces the React Native one on Ben's phone: TestFlight or a signed install, crash capture with **MetricKit** (Ben, 2026-11-29), the old app frozen | none | Needs 11 and 16, and Ben's go | 1 to 16 |

## Technology choices that go to Ben first

None of these is chosen by a session. Each is brought to Ben with its options looked up (current documentation, not memory) before the segment that needs it starts, and each gets a gateway of its own with its first use (`AGENTS.md`, "Hard rules"; `scripts/gateways.txt` lists the frameworks known today with no place yet (ActivityKit and WidgetKit, Charts, CloudKit, MetricKit, AuthenticationServices, Security), so none of those can be imported before then; a choice that needs another framework adds its line).

| For | The choice | Where it stands |
|---|---|---|
| Segment 5, the live workout | The rest timer on the lock screen and in the background: a Live Activity (`ActivityKit`) | In scope (Ben, 2026-11-29). How it is built, and what it shows, goes to Ben first |
| Segment 5 | Haptics | Apple's own. Which haptic for which moment is tried in the device lab first |
| Before segment 12, Progress | Charts: an investigation of the options against Ben's chart designs (Apple's Swift Charts is the one July's spec expected) | Asked for by Ben, 2026-11-29. Not started |
| Segment 16, backup | Where the copy goes and how it is restored: iCloud first, Cloudflare possibly second | Decided in outline (Ben, 2026-11-29). Which iCloud mechanism (a file in iCloud Drive, CloudKit), and the restore, go to Ben first. No restore exists today |
| Segment 16, Whoop | Sign-in and where the token is kept | July's spec: Apple's web sign-in sheet, the token in the Keychain, through the existing Worker. To confirm |
| First real use, at the latest segment 17 | Crash reports: Apple's MetricKit | Yes (Ben, 2026-11-29). How the reports get off the phone goes to Ben first |
| Segment 17, cutover | How the app gets onto the phone for daily use | TestFlight, or a signed install as today |
| A screen with long lists (History, segment 8) | How a screen learns that data changed (today a screen reads the database when it appears) | To raise with the workout segment (`AGENTS.md`, "Data", Reading) |

## Waiting on design

Not buildable yet. Each joins the list above when its reference build is locked and imported (`design/README.md`, "When a new export arrives").

| Screen | Where it stands |
|---|---|
| Run tab | In exploration: `Run Explorations`, `run-decisions.md` (scope: log by hand and trends; running only). Runs logged in a workout arrive with segment 5; the tab does not |
| Settings | Not started. Units, integrations, data, cardio focus. Segment 16's sign-in needs a home: Settings, or a default the session takes |
| Program-complete moment | Open: a takeover, or Home's earned card and the summary carry it. Until decided, segment 7 builds the card |
| The Start step: choosing the start date | Ben, 2026-11-29 (issue 111): "We need to be able to select a day". Today or a day in the future, never the past. Until it is designed, Start begins the program today |
| Entering an est. 1RM for a main lift that has none | Ben, 2026-11-29: at Start ("you've never done this workout before. What do you think your 1 rep max is?") or in a small onboarding. Until then such a lift reads in percentages; the table exists (`estimated_max`) and nothing in the app writes it |
| A program scheduled but not begun | What Home, Programs and the Workout tab show between starting a program and its first day. Ben: "kind of a weird state... we probably need to mock that one up as well" |
| A testing week for a lift whose 1RM is unknown | Later (Ben, 2026-11-29): flag a lift as "I don't know my 1RM" and make its first week a testing week while the rest of the program starts normally |
| Launch | Small; the wordmark is locked |
| Calendar, Home and History follow-ups | More than one session on a day; a session done on another day; Calendar's own preview of an upcoming session (inventory, "Follow-ups on finished screens") |
| Consistency pass | Every finished design checked against the rules added since. Ben has not said when |

## Deferred

Reserved in the inventory, not designed: training without a program (#71), run history (#73), logging a missed day after the fact, bottom search with a folding tab bar, GPS runs, importing very old logs.

## What every segment should know

- **Time is judged on Ben's Mac, one test at a time** (issue 101, built in pull request 109). A journey may take 20 s and a picture test 2 s for each state it draws; today the journey takes about 8 s and a picture 1 s. CI runs no simulator test: `make gate` on the Mac posts the result on the pull request, and a merge needs it beside CI's `checks`. Journeys are welcome, one for each real flow, and a new one passes `make steady` ten times in a row before it merges. Over a limit: speed the test up, split a journey, or move the behaviour to a Mac test; changing a limit is Ben's (`AGENTS.md`, "Keeping it fast").
- **Tables are designed with the first screen that stores the data**, never ahead of it (Ben, 2026-11-27). The phone's database is the source of truth; the Cloudflare copy is a backup.
- **A gap in a mock** goes in the worker's report under NEEDS BEN with the default taken; the lead files the GitHub issue labelled `needs-ben`. Work goes on.
