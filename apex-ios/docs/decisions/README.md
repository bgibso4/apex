# Decisions Ben made on a page

Every page of options, mocks or review that was shown to Ben, kept as he saw it, with what he decided (Ben, 2026-12-01: "we need a trail of what we looked at, what our decisions were"). Open `page.html` in a browser; the copy on claude.ai is linked in each `decisions.md`.

A folder per page: `page.html` (with `img/` where it had pictures) and `decisions.md`: what was asked, his words, what was chosen, and **what was designed and deferred**, so an option can be picked up again later. Where the decision is also recorded elsewhere in the repo (a spec, `design/README.md`, an issue), `decisions.md` says where.

| Date | Page | Decided |
|---|---|---|
| 2026-11-29 | [The technology stack](2026-11-29-tech-stack/decisions.md) | GRDB, gateways, iCloud-first backup, Live Activity in scope |
| 2026-11-30 | [Review 1: Programs and the preview](2026-11-30-review-1-programs/decisions.md) | Bars true to scale, opaque sheets, a visible card press |
| 2026-11-30 | [Review 2: the program overview](2026-11-30-review-2-overview/decisions.md) | Crispness to investigate, a program starts on its week's day |
| 2026-11-30 | [Review 3: Home with a program](2026-11-30-review-3-home/decisions.md) | The program's name, dashed past days, a sample Recovery card |
| 2026-11-30 | [Review 4: the Workout tab](2026-11-30-review-4-workout/decisions.md) | Session length not ruled out, the finisher is a post-workout protocol |
| 2026-11-30 | [Block names under the bars](2026-11-30-block-names/decisions.md) | Full name, else a hand-written short form, else none |
| 2026-11-30 | [The live workout's decisions](2026-11-30-live-workout/decisions.md) | Answered 2026-12-01 |
| 2026-12-01 | [Align to the mock](2026-12-01-align-to-mock/decisions.md) | The mock's cards, the content-top stays 24, short sheets stay |
| 2026-12-01 | [Every screen, aligned](2026-12-01-aligned-screens/decisions.md) | Waiting on Ben |
| 2026-12-01 | [The lock screen during a workout](2026-12-01-lock-screen/decisions.md) | Layout 5, "Rest over"; the log-set button designed and deferred |
| 2026-12-01 | [Distances in a workout](2026-12-01-distances/decisions.md) | Meters and a tick; Lb then Meters; a wheel by size; Remaining sets; the run still open |
| 2026-12-01 | [APEX Dev's icon](2026-12-01-dev-icon/decisions.md) | C, the accent band: Ben's pick, in place of B, the worker's default |
| 2026-12-02 | [How APEX draws its charts](2026-12-02-charts/decisions.md) | Waiting on Ben |
| 2026-12-02 | [Where the backup goes and how it comes back](2026-12-02-backup/decisions.md) | Waiting on Ben |
| 2026-12-02 | [The design export: Run, Settings, the program review, the launch screen; then the final pass and the design system](2026-12-02-design-export/changes.md) | Received and diffed twice: what each changes, the follow-up work against the final export, the checklist and the audit |
| 2026-12-03 | [The picture limit](2026-12-03-picture-limit/decisions.md) | A: delta E 2.0 to 2.5, for the glass's two ways of drawing (issue 256) |
| 2026-12-03 | [What needs you: 33 decisions and the phone checks](2026-12-03-decisions-page/decisions.md) | Mostly the mock; 15 stand as built (card 1's check failed); Evening and Program complete's bar to see again |
| 2026-12-03 | [Changing the number of sets in a live workout](2026-12-03-add-set/decisions.md) | D: "Edit sets" in the ••• menu, the card edits in place; A, B, C, E, F set aside |
| 2026-12-03 | [Notifications: Apple's permission](2026-12-03-notifications/decisions.md) | Apple's prompt on the first switch; declined goes back off with a line to iOS Settings |
| 2026-12-03 | [The picks page: the day circle, the keyboard, the audit's twelve questions](2026-12-03-picks-page/decisions.md) | Shown: the lead's picks page ([on claude.ai](https://claude.ai/artifact/7qEe2VFwMc5RdzANSaxxmx), private to Ben; the day circle's options A to D and the completeness audit's questions). Decided: the keyboard's afters; WHOOP, not Apple Health, for sleep, HRV and resting heart rate; a run keeps needing a distance; Cardio focus kept; Privacy policy hidden until there is an address; Clear all data waits for backup and restore; Easy Run left as it is. Still open: the day circle (round 2), publishing a workout to Apple Health, and mocks for a workout without a program and a new exercise mid-workout, past programs and the program summary, and focus tags; link previews' system, options to Ben first |
| 2026-12-04 | [Past programs: where they live, the story again, a program ended early](2026-12-04-past-programs/decisions.md) | B's page; its own section at Progress's foot (the latest program's card) and a history icon button on Programs; Replay the story; every run gets a story |
| 2026-12-04 | [The day circle: today done, and the run dot](2026-12-04-day-circle/decisions.md) | Four rounds; once done, today is drawn as any done day, nothing added to mark it; the run dot under every circle |
| 2026-12-04 | [Focus tags on a program](2026-12-04-focus-tags/decisions.md) | B: grey pills under the description, on the Programs card and the preview; A, the quiet line, set aside |
| 2026-12-04 | [Where the old records come into APEX](2026-12-04-import-path/decisions.md) | A: a "Bring over old records" row in Settings while APEX is empty; B (first launch) and C (agents at cutover) set aside; the row comes back whenever APEX is empty, as built |
| 2026-12-04 | [The header band behind the collapsed bar](2026-12-04-header-band/decisions.md) | Right as it is, on every tab: as #351 built it |
| 2026-12-04 | [Link previews in Resources: how they are fetched](2026-12-04-link-previews/decisions.md) | A, Apple's own link previews, as a trial behind a gateway; B (the Worker) kept open; no video length |
| 2026-12-04 | [A new exercise from inside Add exercise and Swap](2026-12-04-new-exercise-in-picker/decisions.md) | C: when a search finds nothing, a row opens New exercise's form inside the same sheet with the name filled; A and B set aside |
| 2026-12-05 | [Link previews: Add link's Paste fault, merge or not](2026-12-05-link-previews-paste/decisions.md) | A: merge as designed (the preview row and Title in Add link), the fault kept open as issue 365; B (no row) designed, deferred |
| 2026-12-05 | [The picks page of 5 December: the design pass's five, the wordmark pixel, link previews, a workout without a program](2026-12-05-picks/decisions.md) | A run's distance always one decimal ("3.0 mi"); Swap on an added exercise replaces it; a dash in an empty weight or reps cell; "Never done", "Search exercises" and no "Calendar ›" as built; the wordmark pixel fine; link previews merge with the fault; added weight for a weighted pull-up, a job of its own; Swap's list as flat rows, drawn and waiting for him to see it |
| 2026-12-05 | [A weighted pull-up's load as added weight](2026-12-05-added-load/decisions.md) | "Added weight, +29 lb": signed in plans and records, plain in set rows; six defaults with the lead |
| 2026-12-08 | [The Backup screens, three ways](2026-12-08-backup-screens/decisions.md) | B, a Backup page of its own; B5's welcome page kept; the copy button's place still open |
| 2026-12-08 | [Where "Make a copy now" sits on the Backup page](2026-12-08-backup-copy-button/decisions.md) | Waiting on Ben |
| 2026-12-09 | [Where APEX keeps daily health](2026-12-09-daily-health/decisions.md) | chosen: 1B, 2A · one `health_day` table with all nine of the old app's numbers; Disconnect keeps the saved days; 1A and 2B kept on the page |
| 2026-12-10 | [How crash reports leave the phone](2026-12-10-crash-reports/decisions.md) | chosen: none of A–C; TestFlight's own reports, Ben 2026-12-10 · A, B and C kept on the page |
| 2026-12-10 | [The WHOOP key: four options, D recommended](2026-12-10-whoop-key/decisions.md) | App Attest chosen 2026-12-10, reopened: one page (Ben, 2026-12-10) comparing D (the WHOOP login is the pass, recommended), A App Attest, B Sign in with Apple, C a rotated key; waiting on Ben |
| 2026-12-22 | [The exercise list: the app's 46, the old sheet's 78 missing, 47 proposed](2026-12-22-exercise-list/decisions.md) | Waiting on Ben |
| 2026-12-22 | [Where the exercise catalogue lives: three options, A recommended](2026-12-22-exercise-catalogue/decisions.md) | A, a library in code ("library it is"); main and secondary muscles; Neck under Back; a default per exercise plus switching for one workout; the three renamed; the form waits on its mock, the merge on an investigation |
| 2026-12-22 | [Reorder on the screen, not in a sheet](2026-12-22-reorder-in-place/decisions.md) | In place, as Edit sets: ✕ · Reorder · ✓, rows dragged by the handle at the touch; overrules the sheet (turn 416) and "press and hold: Fine" |
| 2026-12-23 | [The exercise form's new rows, and counting a set another way today](2026-12-23-exercise-form/decisions.md) | A2, an "Also works" row; B2, the switch inside Edit sets ("very very rare"); a distance set records its time for cardio only, set per exercise by its group; A1 and B1 kept on the page |
