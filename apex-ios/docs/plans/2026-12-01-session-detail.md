# Session detail (segment 9) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans (the worker carries it out itself, as the hand-off says). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Session detail, a finished workout read and edited in place, as the Session Detail Demo draws it: opened from History's rows, the Workout tab's done card and Workout complete; its ••• holds Edit session and Delete session, and Delete workout leaves the done card.

**Architecture:** A finished workout is known by its stored id (`workout.id`), which `WorkoutRecord` now carries (`id: UUID?`, nil only for a record built in memory). One storage contract for the screen, `SessionDetailStorage` (`Training`): read one finished workout with its run and its protocols, the lift histories of everything finished before it, save an edit as one write, delete it. `SessionDetailModel` (`ScreenModels/Session/Detail/`) makes the page as values from that read, Mac-tested; PRs, Sets and Avg RPE are `WorkoutSummary`'s, so they are worked out again from whatever is stored after an edit (no table holds a PR). The edit is a draft value (`SessionDraft`) the model holds until ✓, so ✓'s grey and blue is `draft != saved`. `SessionDetailScreen` (`Screens/Session/Detail/`) is a pushed page on `PushedPage` with the date as its title.

**Tech Stack:** Swift 6, SwiftUI, GRDB behind `Store`. No package, no framework. One migration (`v11`, notes), in the third pull request only.

**Spec:** `apex-ios/design/export/Session Detail Demo.dc.html` and `app/session.dc.html` (the reference build); `design/export/session-decisions.md` (Locked table, turns 1 to 14); `APEX README.md` (Pickers, Deletes, Menus, Workout complete's View session, pushed screens).

## Global Constraints

- Tokens only; a measurement with none is a named private constant citing the demo's CSS. No lint, hook, tolerance, limit, package or framework change.
- Copy uses middots, never em dashes. Title "Thu, Aug 20"; eyebrow "Pillars · Week 3 · Hypertrophy"; "7:02 am – 8:25 am"; stats Time · PRs · Sets · Avg RPE, time "54 min" under an hour, "1 h 23 m" from one (Workout complete's `SummaryStat`s, reused); "Target 4 × 5 · RPE 8"; "RPE 9"; PR lines "5-rep record · 45 lb" and "Est. 1RM 209 lb · +6"; a missed set's reps alone, grey ("4"); "Edit session", "Delete session"; dialog "Delete Upper Strength · Heavy Pull on Thu, Aug 20? This can’t be undone." with "Delete Session".
- A failed read shows `StorageFailedView`; a failed write is said in `failureAlert` and nothing is passed off as done (`AGENTS.md`, "Data").
- Ben's history is not brought over: every state is drawn from fixtures written through the real store.
- Stay out of `livefix`'s files (the live workout: `ScreenModels/Workout/Live/`, `Screens/Workout/Live/`) and `homefix`'s (Home, the tabs, menus, the overview's Weeks). The done card (`WorkoutScreen.swift`, `WorkoutModel.swift`) and Workout complete's View session are touched only where the wiring needs it.
- Every rule of `AGENTS.md`, "Data", for `v11`: the next free number on main (v10 is the last; tell the lead if another branch holds v11).

## Pull requests

- **9a · read and delete.** The storage read and delete by id, the read page, the three ways in, ••• with Delete session (Edit session drawn, inert until 9b), Delete workout gone from the done card. Designed state `session.read`, its picture, a journey step.
- **9b · edit in place.** Edit session: When (Date, Start, Duration as grey pills with inline pickers, Ends), every set's numbers as fields, swipe a set to its trash, Add set, the remove-exercise trash with its dialog, RPE, protocol circles, grey ✓ until changed, Discard Changes on close; one write on ✓, then the read page with PRs, Sets and Avg RPE worked out again. Designed state `session.edit`.
- **9c · notes.** Migration `v11`: a workout's note and an exercise's note. Read: the Notes section after That day, an exercise's note at its card's foot, each only when there is one. Edit: the Note field under When, an exercise's note field closing its card.

## Decisions taken (NEEDS BEN, each a default)

1. **That day.** Recovery, Sleep and Strain come from `RecoverySource` for the workout's day, as Home's card: the sample in a Debug build, nothing in Release. Cardio is not logged anywhere yet, so there are no cardio rows; with no recovery and no cardio the card is not drawn (10b: "no Whoop and no cardio hides the card").
2. **Which exercises are listed:** those of the session with a set logged, in the session's order; an exercise skipped (nothing logged) has no card. The section's count is that number. Sets listed are the logged ones; a set with numbers never ticked is not shown.
3. **A planned set never done** is not drawn as a row (the demo shows only sets done); a short set is its reps in grey, judged against its week's target reps.
4. **The PR line's gain** ("+6") is the new est. 1RM less the est. 1RM before this workout, both rounded to whole pounds; a rep record names its weight. The kind is `WorkoutSummary`'s, judged against every finished workout that started before this one, of any run (as History).
5. **Add exercise** is not built: the logging screen's Add exercise sheet, which the lock says to reuse, does not exist yet. The button is left out until it does.
6. **Editing keeps the progression answer** of an exercise whose sets change: the prompt cannot be asked again on a finished workout, and the next session's weight follows it. Its skip reason goes once a set of it is logged, as in the live workout.
7. **A set added in edit** is logged at the workout's end, in its zone. Moving the start or the date leaves the sets' own moments as they were.
8. **A Delete from Workout complete's View session** brings the tab back on today (`WorkoutModel.done()`), as Done.
9. **The Workout tab gains a path** (`WorkoutModel.path`) for Session detail, which the done card and Workout complete push onto.

## Review Focus

- A workout of an ended run opened from History: it reads and deletes by its id, never by "the run the app is on". (9a, store test.)
- An edit that lowers a set below a PR: the PR goes, and a later workout's PR judged against it comes back (History reads again through the bell). (9b, model test.)
- An edit moving the start past another workout: PRs are judged in the new order. (9b, model test.)
- Duration edited so the end is before the start cannot be saved: Duration is minutes from the start, at least 1. (9b, model test.)
- Session detail open when the workout is deleted elsewhere: the page leaves the path, not a failure. (9a, model test.)

---

## 9a · read and delete

### Task 1: The store reads and deletes a finished workout by its id

**Files:**
- Create: `Packages/ApexKit/Sources/Training/SessionDetailStorage.swift`, `Packages/ApexKit/Sources/Training/FinishedWorkout.swift`, `Packages/ApexKit/Sources/Store/Store+SessionDetail.swift`
- Modify: `Training/WorkoutRecord.swift` (add `public let id: UUID?`, last init parameter `id: UUID? = nil`, carried by `finished(at:running:)`), `Store/Store+History.swift` and `Store/Store+Workouts.swift` (records read carry their id), `Training/AppStorage.swift` (add `SessionDetailStorage`)
- Test: `Packages/ApexKit/Tests/StoreTests/SessionDetailStoreTests.swift`

**Interfaces — produces:**
- `public struct FinishedWorkout: Equatable, Sendable { let id: UUID; let run: ProgramRun; let record: WorkoutRecord /* with ticked */; let histories: [Exercise.ID: LiftHistory] }`
- `public protocol SessionDetailStorage { func finishedWorkout(_ id: UUID) throws -> FinishedWorkout?; func deleteWorkout(_ id: UUID) throws }`

- [ ] Tests: a finished workout of the current run reads back with its sets, ratings, ticks and run; one of an ended run reads back the same; an unknown id and a workout in progress read nil; `histories` hold only sets of workouts finished and started before it (a heavier set the day after is not in them); `deleteWorkout` removes it and every row that points at it (sets, ratings, ticks, answers, reasons) and leaves others; deleting an unknown id changes nothing; History's records carry their id.
- [ ] Run `make -C apex-ios fast`: they fail. Implement, run again: pass. Commit.

### Task 2: `SessionDetailModel` makes the read page

**Files:**
- Create: `Sources/ScreenModels/Session/Detail/SessionDetailModel.swift`, `SessionDetailPage.swift` (the page as values), `SessionExerciseCard.swift` (an exercise's card)
- Test: `Tests/ScreenModelsTests/SessionDetailModelTests.swift`

**Interfaces — produces:** `@Observable public final class SessionDetailModel: Identifiable` with `init(id: UUID, storage: any SessionDetailStorage & ProgramsStorage, recovery: (any RecoverySource)?, programs: [Program])`, `page: Loaded<SessionDetailPage?>` (nil: the workout is gone), `read()`, `askToDelete()`, `confirmDelete()`, `isAskingToDelete`, `failure: StorageFailure?`, `deleted: () -> Void` (set by whoever pushed it).
`SessionDetailPage`: `title` ("Thu, Aug 20"), `eyebrow`, `name`, `when`, `stats: [SummaryStat]`, `thatDay: [ThatDayStat]?` (nil: not drawn), `exercises: [SessionExerciseCard]`, `protocols: [ProtocolGroup]` (empty: hidden), `deleteMessage`.
`SessionExerciseCard`: `name`, `target` ("Target 4 × 5 · RPE 8"), `rpe: String?`, `record: String?`, `columns` (`.weightAndReps`, `.weightAndTime`, `.reps`, `.time`, `.weightAndMeters`, `.meters`), `rows: [(number, weight: String?, value: String, isShort: Bool)]` as a struct.

- [ ] Tests (each with the demo's values from fixtures): the eyebrow, title, time range, the four stats equal Workout complete's for the same record; PR lines "5-rep record · 45 lb" and "Est. 1RM 209 lb · +6"; a short set is grey; a bodyweight exercise has no weight column; That day present with the sample source and absent with none or a failing one; protocols in warm-up and post-workout groups with each ticked or not, empty for a session without; a failing read is `.failed`; a deleted id reads nil; `confirmDelete` deletes and calls `deleted`; a failing delete sets `failure` and calls nothing.
- [ ] Fail, implement, pass, commit.

### Task 3: The screen, the three ways in, Delete leaves the done card

**Files:**
- Create: `Sources/Screens/Session/Detail/SessionDetailScreen.swift` (+ a view per card as needed), `SnapshotTests/SessionDetailPictureTests.swift`
- Modify: `HomeDestination` (`.sessionDetail(SessionDetailModel)`), `HistoryScreen`/`HistoryRowView` (rows open it, with the card press), `HistoryRow` (carries the workout id), `WorkoutModel` (`path`, `openSession(_:)`; `deleteShownWorkout` goes), `WorkoutScreen` (the done card's View session opens it, its ••• and dialog go), `WorkoutCompleteView` (View session opens it), `TestSupport` `DesignedState.sessionRead`, `design/states.json`, `scripts/test-map.txt`, `UITests/HistoryJourneyTests.swift` (open the row, find Session detail, delete it through ••• and the dialog, find History saying it has none)
- [ ] Mac tests for the wiring in `WorkoutModel` and `HomeModel`; the picture recorded and compared with `make compare STATE=session.read`; `make affected` green; `make steady ONLY=ApexUITests/HistoryJourneyTests` ten in a row. Commit, review, gate, merge.

## 9b · edit in place

### Task 4: `SessionDraft` and the one write

- `Training/SessionEdit.swift`: `public struct SessionEdit: Equatable, Sendable { startedAt, finishedAt, sets: [LoggedSet], ratings, ticked }`; `SessionDetailStorage.saveWorkout(_ id: UUID, _ edit: SessionEdit) throws`: one transaction, replaces sets, ratings and ticks, writes the start and end, removes a skip reason for an exercise with a logged set, keeps answers; refuses an end before the start.
- `ScreenModels/Session/Detail/SessionDraft.swift`: `date`, `start`, `durationMinutes` (≥ 1), sets by exercise, ratings, ticks; `edit(of:)`; `ends` ("Ends 8:25 am"); `addSet(to:)` copies the last set's numbers; `removeSet`, `removeExercise`; `isChanged`.
- Tests: the Review Focus lines above; a set added copies the last; removing the last set of an exercise removes its card; undoing every change turns `isChanged` false; ✓ writes once and the page reads again.

### Task 5: The edit page

- Edit mode in place on `SessionDetailScreen`: close top left (Discard Changes dialog when changed), ✓ top right (grey glass until changed, then blue), When with pills and inline pickers (the graphical calendar, wheels for Start and Duration), number-pad fields with the keyboard bar (↑ ↓ Done), swipe a set to its trash (slide out 180 ms, close 300 ms: tokens), full-width tonal Add set beside the remove-exercise trash (dialog), RPE field, protocol circles. Designed state `session.edit`, its picture and compare.

## 9c · notes

### Task 6: `v11`, notes read and edited

- `v11`: `workout.note TEXT` is not added to a table that exists (a rebuild): a table `workout_note` (`id`, `workout_id` REFERENCES, `exercise_id` NULL for the workout's own, `text` non-empty, `created_at`, `updated_at`; unique per workout and exercise). `schema.sql`, the migration test from v10, the refusals. Delete removes them.
- Read: Notes card after That day; an exercise's note at its card's foot. Edit: the Note field under When; each exercise's note field closing its card. Empty text removes the row.

## 9b · notes as it stands (worker `seg9b`, 2026-12-01, stopped at a clean commit for context)

- **Done on `feat/ios-session-edit`:** `make mocks` can tap a menu row drawn as a word beside its icon (`scripts/mock-frame.html`, `named()`: an element whose text is the name and whose children show no text; bats test "a tap lands on a row whose word stands beside its icon"; all 21 renderer tests pass). `session.edit` is in `design/states.json` (`taps: ["•••", "Edit session"]`) and its mock is committed; two renders a minute apart gave the same bytes. Every other mock re-rendered unchanged by the new rule.
- **Found, not mine:** `design/mocks/live.timeEditor.png` renders differently on `main`'s renderer as well (the bar now shows "Upper Strength · Heavy Pull" and the progress line): the committed mock is out of date with the export or Chrome. Left as it was; whoever next touches the live mocks re-renders it and opens the image.
- **Still to do for 9b:** Tasks 4 and 5 as written above (`SessionEdit`, `saveWorkout`, `SessionDraft`, the edit page, `DesignedState.sessionEdit`, its picture and compare). The mock (`design/mocks/session.edit.png`) shows: close and grey ✓ glass buttons with "Edit session" as the title; the eyebrow and name with no card; When (Date, Start, Duration as grey pills) then "Ends 8:25 am" under the card; Note (9c); Exercises with "Swipe a set to delete" at the section's right; the RPE as a field at the card's top right; weight fields with "lb" inside at the right and reps fields.
- **Fold in from 9a's review:** `WorkoutDestination` declared `nonisolated` and `Sendable` like `HomeDestination`; Session detail gets a stale flag like History's in place of a read on every bell; the est. 1RM gain says nothing in place of "+0" (no gain to state).
- **A set added past the plan:** `LiveWorkout.rows` makes rows for `1...planned.sets` only, so a set added in edit (Add set) is not drawn by the read page as built. The mock is silent on how many sets; build the simplest (rows for every stored set number, at least the plan's) and list it as a default.

## 9b · notes as it stands (worker `seg9c`, 2026-12-01, stopped for context; branch pushed, no pull request yet)

- **Done, Mac-tested (`make fast` green, `make lint` clean, `make build` green):** `SessionEdit` and `SessionDetailStorage.saveWorkout` (`Store+SessionDetail.swift`: one transaction; a kept set keeps its moment and zone, a new set is in the workout's zone at the edit's end; a set not in the edit goes; ratings and ticks replaced, a new tick at the end; an exercise with a set logged loses its skip reason; answers stay; an end before the start and an id not finished are refused, writing nothing: `SessionEditStoreTests`). `LiveWorkout` draws a row for every stored set number past the plan. `SessionDraft` (`ScreenModels/Session/Detail/`): `startedAt` (Date and Start pills), `durationMinutes` (≥ 1), `ends`, `duration`, `sets(of:)`, `change(_:set:to:)`, `addSet(to:)` (copies the last), `removeSet(of:number:)` (later sets move up; the last one takes the card and its rating), `removeExercise(_:)`, `rate`, `toggle`, `isChanged` (false again once every change is undone), `edit`. `SessionDetailModel`: `startEditing()`, `draft` (bindable), `close()` (asks when changed), `isAskingToDiscard`, `discard()`, `save()` (one write, then reads again; a failure is said and the form stays). The stale flag: the bell calls `storageChanged()`, the screen's `onAppear` calls `appear()`. `WorkoutDestination` is `nonisolated` and `Sendable`. Review Focus lines held by `SessionDetailModelTests` (lowering the record set takes the PR away; a start moved before the workout it beat leaves it no PR; Duration at least 1).
- **Left for 9b (Task 5, the screen only):** ••• gains Edit session (above Delete; `taps: ["•••", "Edit session"]` is the mock's path) calling `startEditing()`; with `model.draft` set, `SessionDetailScreen` draws the edit form in place (`design/mocks/session.edit.png`): the bar's close (Discard Changes dialog via `close()`/`discard()`) and ✓ (grey glass while `!isChanged`, blue after; `save()`), "Edit session" as the title, eyebrow and name with no card, When (Date, Start, Duration as grey pills with inline pickers in `draft.zone`) and `draft.ends` under it, Exercises with "Swipe a set to delete" at the section's right, each card with the RPE field at its top right, weight fields with "lb" inside and reps fields, swipe a set to its trash, Add set (tonal, full width) beside the remove-exercise trash (dialog), the protocol circles. `DesignedState.sessionEdit` (`sessionRead`'s model with `startEditing()`), its picture in `SessionDetailPictureTests`, `make compare STATE=session.edit`. The mock's Note card is 9c's: the picture will lack it until then.
- **The "+0" nit** is not fixed here: Ben's PR change (below) drops the gain from the card altogether.
- **Next, its own pull request after 9b (Ben, via the lead, 2026-12-01):** "I think the PRs are not represented well right now … use our PR label that we have mid-workout. It should be on the row that earns the PR. And then instead of that estimated one row max increase being part of the subheader … the PR section below the recovery, which is very similar to the PR section [of Workout complete]." So: `RecordTag` on the set row that earned the PR; no est. 1RM line on the card; a PRs section after That day shared with Workout complete's (`WorkoutCompleteView.records`, `SectionLabel` "PRs"), not copied; a Decided-by-Ben row in `design/README.md` quoting him. Then 9c (notes, `v11`), then the segment's end.
- **Defaults taken (for issue 196):** a set added in edit copies the last set's numbers and is logged at the workout's end; removing a set renumbers the later ones; removing an exercise's last set removes its rating too; a protocol ticked in edit is ticked at the end, in the workout's zone; unlogged sets of a finished workout (numbers never ticked) are dropped on the first save; progression answers are kept whatever the edit (decision 6), even for an exercise removed.

## 9b · notes as it stands (worker `seg9d`, 2026-12-01)

- **Done (Task 5):** ••• › Edit session turns the page to its form in place (`SessionEditForm`): close (Discard Changes dialog, the demo's "Discard your changes to this session?") and ✓ (grey glass until changed, then `.glassProminent` blue), "Edit session" as the title, the back button hidden; eyebrow and name with no card; When (`SessionWhenCard`: grey pills, one inline picker open at a time, the graphical calendar, a wheel for Start, two wheels for Duration, all in the workout's zone) and Ends; Exercises with "Swipe a set to delete"; each card (`SessionEditExerciseCard`) with the RPE field, weight fields with "lb" inside and reps fields (`SessionEditField`, number pad, decimal for pounds), a set swiped to its trash (`SwipeToTrash`, 64 pt slide, 52 pt grey trash), Add set (accent tint, full width) and the remove-exercise trash (the demo's "Remove <name> from this session? Its sets and note go with it.", Remove Exercise); Protocols ("Tap to change", 28 pt circles in 50 pt rows). The number pad's bar has ↑ ↓ Done (the field's name dropped, as the owner allowed). Model: `SetField` (a field's text and back), `SessionDraft.dateLabel`, `startLabel`, `day`, `timeOfDay`, `durationHours`, `durationRestMinutes`, `SessionExerciseCard.loadField`/`valueField`/`removeMessage`, `SessionProtocolGroup.part`, `SessionDetailModel.askToRemove`/`confirmRemove`/`removing`; `SessionEditTests` (edit tests moved there, on `LiveFixture.finishedSession()`). `DesignedState.sessionEdit`, its picture; compare opened.
- **Defaults (for issue 196):** a field's value is not selected on focus (the demo selects it); a focused field is not scrolled to the middle; Duration's hours wheel stops at 9; the set number column is 14/700 (`cardName`) where the demo's is 14/600; an empty field clears its number, text that is not a number is ignored; Add exercise left out (decision 5).
- **Not verified:** the swipe and the keyboard bar by hand on the simulator or phone (no journey drives them); how the swipe sits with vertical scrolling is a phone check.
- **Left:** Ben's PR change (its own pull request), 9c notes (`v11`), the segment's end, as the seg9d brief lists.

## Ben's PR change, as built (worker `seg9e`, 2026-12-02; pull request 205)

- **Done:** the set that earned an exercise's PR carries the live workout's `RecordTag` beside its value (`SessionExerciseCard.Row.isRecord`, the set `LiveWorkout.Entry.record` names, as the live card's `isRecord`); the card's PR line and its est. 1RM gain are gone (the "+0" nit with them; decision 4 above no longer applies to the card). A PRs section ("PRs", its count at the right) after That day, drawn by `RecordsCard` and `RecordRow` (`Screens/Session/`), the card Workout complete now draws too, from the same `WorkoutComplete.records` (`SessionDetailPage.heading`). `RecordTag.gap` is the 10 pt before the tag. Decided-by-Ben row in `design/README.md`. `session.read` re-recorded; `live.complete` unchanged byte for byte.
- **Defaults (for issue 196):** the PRs section takes Session detail's section spacing (14 above the label, 8 to the card), as That day does; the mock is silent (it still draws the PR line).
- **Left for whoever next touches `Screens/Workout/Live/`:** `ExerciseCardView`'s own `recordGap` (10) repeats `RecordTag.gap`; it was left alone as `livefix4`'s file.

## 9c · what the demo draws (read by `seg9e`, not built)

`v11` is still the next free migration (checked on main and every remote branch, 2026-12-02). The demo (`app/session.dc.html`) holds one workout note (`wnote`) and one note an exercise (`e.note`); an empty one is no note.

- **Read, the workout's:** "Notes" (section label, no count) after That day, only when there is one (`d_hasWnote`): a card (`padding:12px 16px`) holding a row, 8 apart: the lines icon (`M4 6h16M4 12h16M4 18h10`: SF Symbol `text.alignleft`, 2 down) in `#7C7E86` (`textMuted`), then the text `#8F9098` (`textSecondary`) 14 px, line-height 1.45, wrapping. With Ben's PRs section (pull request 205) the order is That day, PRs, Notes? The demo puts Notes right after That day; Ben put PRs "below the recovery". Default to build: That day, PRs, Notes, Exercises (say so in the report).
- **Read, an exercise's:** at its card's foot, after the last set row, only when it has one: a hairline above (`border-top:1px solid #20232A`), `padding:10px 0 4px`, the same icon-and-text row.
- **Edit, the workout's:** "Note" section label (no count) after When's Ends line, before Exercises: a field `min-height:44`, `padding:11px 12px`, radius 10, the icon and the text ("Add a note" in `textMuted` when empty, else `text`), the field look `SessionEditField` already has (`tonalFill`, focused `accentTint` with a 1.5 `accent` ring). A text keyboard; the demo's bar labels it "Session note".
- **Edit, an exercise's:** closing its card, under Add set and the trash: `margin:10px 0`, `padding-top:10px`, a hairline above, the same field. The remove-exercise dialog already says "Its sets and note go with it."
- **The demo's sample notes:** the workout's "Left shoulder a bit tight on pull-ups. Gym was busy, rested longer between rows."; Weighted Pull-up "Grip gave out on the last set. Chalk next time."; Overhead Press "Belt on for all three." The designed states `session.read` and `session.edit` should carry the ones their fixture's exercises allow.
- **Where it goes in code (a sketch):** `WorkoutRecord` gains the notes (the workout's and by exercise) read with the workout; `SessionEdit` carries them and `saveWorkout` writes them in its one transaction (changed in place, an empty text removes the row, an exercise removed takes its note); `Store.removeWorkouts` (`Store+Workouts.swift`, the one place Discard and Delete remove a workout's rows) deletes `workout_note` too, or the foreign key refuses the delete; `SessionDraft` holds them, so `isChanged` counts them; `SessionDetailPage.note`, `SessionExerciseCard.note`. The plan's table: `workout_note` (`id`, `workout_id` REFERENCES with an index, `exercise_id` NULL for the workout's own, `text` non-empty, `created_at`, `updated_at`, `CHECK (updated_at >= created_at)`), STRICT; unique per workout and exercise needs care with NULL (`UNIQUE (workout_id, exercise_id)` lets two NULLs in: use an index on `(workout_id, COALESCE(exercise_id, ''))` or two partial indexes).

## 9c · notes as it stands (worker `seg9f`, 2026-12-02; stopped for context, branch `feat/ios-session-notes` pushed, no pull request yet)

- **Done, Mac-tested (`make fast` green, `make lint` clean, `make build` green):** migration `v11` (still free on main and every remote branch, no open pull requests, 2026-12-02): `workout_note` (`id`, `workout_id` REFERENCES workout, `exercise_id` NULL for the workout's own, `text` with `CHECK (trim(text) <> '')`, `created_at`, `updated_at`, `CHECK (updated_at >= created_at)`), STRICT; one index, `workout_note_one ON (workout_id, COALESCE(exercise_id, ''))`: unique per workout and exercise with a single own note (two NULLs refused), and the `workout_id` index the foreign key wants. `schema.sql`, `WorkoutNoteTableTests` (takes both kinds, one own note, one an exercise, bad exercise id, empty and blank text, bad id/moment, a missing workout, `v11` keeps `v10`'s workouts), `MigrationTests`' list. `WorkoutNotes` (`Training`): `texts: [Exercise.ID?: String]`, nil key the workout's own; `notes[exerciseID]` reads "" for none and setting text of only whitespace removes it (`WorkoutNotesTests`). `WorkoutRecord.notes`, read with what a workout holds (`Store+Notes.swift`, `notes(ofWorkout:)`), carried by `finished(at:)`; `SessionEdit.notes` (from the record), written in `saveWorkout`'s one transaction (`replaceNotes`: changed in place keeping id and `created_at`, `updated_at = MAX(?, created_at)` only when the text changed; every note the edit does not hold goes); `removeWorkouts` deletes `workout_note` (Discard and Delete). `SessionEditStoreTests`: saved and read back, changed in place, a blank one and one not held go, Delete removes them. The lab's fixture gains a note so "every table" still holds (`StoreLabTests`), and the lab's erase reaches it as it reaches every table.
- **Left (the screens and models, then the segment's end):**
  - `SessionDraft`: hold `notes` (from `saved.notes`; `edit.notes = notes`, so `isChanged` counts them); a `note(of:)`/binding for the Note field and each exercise's field; `removeExercise` and `removeSet` taking an exercise's last set both drop its note (the dialog already says "Its sets and note go with it").
  - `SessionDetailPage.note: String?` (the workout's; nil hides the section) and `SessionExerciseCard.note: String?` (nil hides the foot). `SessionExerciseCard.init(_ entry:)` needs the note passed in (`init(_:note:)` from `workout.record.notes[id]`).
  - Read page, as "9c · what the demo draws" above: the Notes section (label "Notes", no count) after PRs, before Exercises (default: That day, PRs, Notes, Exercises; file on issue 196); a card `padding: 12 16` with the row `text.alignleft` in `textMuted`, 8 apart, text `textSecondary` 14, line-height 1.45; an exercise's foot after its last row: hairline (`border`), `padding: 10 0 4`, the same row.
  - Edit form: "Note" label after Ends, before Exercises: a text field (`axis: .vertical`), min height 44, padding 11 12, radius 10, the icon, placeholder "Add a note" (`textMuted`), `SessionEditField`'s look (`tonalFill`, focused `accentTint` with a 1.5 `accent` ring); an exercise's closing its card under Add set and the trash (`margin 10 0`, `padding-top 10`, hairline above).
  - Designed states: `session.read` and `session.edit` fixtures carry the demo's notes their exercises allow (workout's "Left shoulder a bit tight on pull-ups. Gym was busy, rested longer between rows."; Weighted Pull-up "Grip gave out on the last set. Chalk next time."; Overhead Press "Belt on for all three."): write them through `saveWorkout` in `TestSupport/Fixtures.swift`; re-record both pictures, `make compare` both, open them.
  - Model tests in `SessionDetailModelTests`/`SessionEditTests`: the page's note and a card's note present only when written; an edited note saved once by ✓ and read back; undoing a note's change makes `isChanged` false; removing an exercise drops its note.
  - Then the segment's end (roadmap tick, `docs/superpowers/handoff.md`, AGENTS.md "Session detail" gains the notes line and `v11` in "Data"), and seg9e's tidy (one home for "is this the PR set" on `LiveWorkout.Entry`; `RecordTag.gap` in `ExerciseCardView`).
- **Defaults taken (for issue 196):** a note of only whitespace is no note, and is removed on save; a note's text is stored as typed (not trimmed); leading whitespace typed into an empty field is dropped as it is typed (the field binds through `WorkoutNotes`).

## 9c · notes as built (worker `seg9g`, 2026-12-02)

- **Done:** `SessionDraft.notes` (so `isChanged` and ✓ count them; removing an exercise, or swiping its last set, takes its note), `SessionDetailPage.note`, `SessionExerciseCard.note`. The read page's Notes card after the PRs and an exercise's note at its card's foot under a hairline (`SessionNoteLine`: `text.alignleft` in `textMuted`, 8 apart, text in `textSecondary`); the form's Note field after Ends and each exercise's closing its card (`SessionNoteField`: a vertical text field with "Add a note", the numbers' field look, now one modifier `editFieldLook`), both on the keyboard bar's ↑ ↓ (the workout's note first, each card's last). `session.read` and `session.edit` carry the demo's three notes, written through Edit session's own save. Tests in `SessionEditTests` (a note only when written; a note typed is a change until typed back, saved once by ✓; removing an exercise takes its note).
- **Defaults (for issue 196):** order That day, PRs, Notes, Exercises; the text is `field` (14/500) where the demo's is 14/400, which has no token; line height 1.45 as 3.6 pt of line spacing; the note fields are on the keyboard bar's ↑ ↓, the workout's first and each exercise's after its sets; Return in a note is a new line (the demo's field is one `contenteditable`).
- **Not verified:** an exercise's note at its card's foot and in the form is below the pictures' fold (Mac tests hold the values; seen in no picture); typing a note on the simulator or phone.
