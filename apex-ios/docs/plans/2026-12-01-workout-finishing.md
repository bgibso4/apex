# Segment 6 · The live workout: finishing

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax. Load `principal-engineer` before writing or reviewing code.

**Goal:** PRs in the moment (the PR rule, the tag on a set row and on a closed card, Ben's PR haptic), Workout complete (the screen after Finish, its story, Done back to today ticked), and the progression prompt ("Felt easy. Go to 170 lb?", "Felt hard twice. Drop to 160 lb?") that sets next session's weight.

**Design:** `design/export/app/live.dc.html` (Jump to · Workout complete; the PR tag on `live.exercises`), APEX README ("Workout session, PRs", "progression prompt", "when the progression prompt shows", "Workout complete", "Workout flow" motion), `workout-notes.md` ("PRs during the workout", "The progression prompt", "Workout complete", "Still open"), `motion-decisions.md` w18, w19, w20 (Locked), `home-decisions.md` "App-wide · what counts as a PR", Workout Explorations turn 21 (the drop prompt). Ben's haptics: `design/README.md`, "Decided on the phone".

## The split

Three pull requests, each with its own pictures and Mac tests, in this order (each needs the one before it):

| PR | Branch | What |
|---|---|---|
| **6a · PRs in the moment** | `feat/ios-workout-complete` | The PR rule in `Training`, the history it reads (a storage read, no table), the tag on a set row and on a closed card's row, the PR haptic in place of the set's tap, w18's fade. `live.exercises`' picture gains the tag |
| **6b · Workout complete** | `feat/ios-workout-summary` | The screen Finish lands on, in the Workout tab: the title, the earned card (Time · PRs · Sets · Avg RPE), the PRs section, Done and View session (inert until segment 9). w19's story (the light laps the card's edge, the PRs rise one at a time, a tap skips) and w20 (today's circle ticks after Done). New state `live.complete`; the live journey walks through it |
| **6c · The progression prompt** | `feat/ios-progression-prompt` | Migration `v9` (his answer, stored), the up and down rules in `Training`, the prompt under the RPE row with ✓ ✕ and Undo, the card held open while it shows, and next session's weight starting from his answer |

Added, Swapped and Skipped on Workout complete have no rows until Add exercise, Swap and the skip sheet exist: their sections are never shown (a section shows only when it has rows).

## Rules taken (each a default where the design is silent: NEEDS BEN)

1. **What a PR is** (home-decisions, App-wide 2026-11-07): an est. 1RM above the exercise's best before, or the heaviest weight for 1, 3, 5, 8, 12 or 15 reps; a set counts for every tracked count at or below its reps. One logged working set of weight and reps; a set with no weight, no reps, a time or a distance is never one. Protocols (warm-ups) are not sets and never count.
2. **Est. 1RM is Epley, weight × (1 + reps ÷ 30)**: the design names no formula; this is the old app's (`apex-rn/src/db/metrics.ts`). Unrounded for comparing; shown to the pound. NEEDS BEN.
3. **"Before" is every finished workout of any run**, never the workout in progress: today's sets are judged against history, not against each other. The history is read from `workout_set` (logged sets of finished workouts), as the heaviest weight for each exact rep count per exercise. That one table of numbers answers both kinds: for a rep count the best est. 1RM is its heaviest weight.
4. **A first time sets no PR.** A record needs one to beat: an est. 1RM PR needs a logged set of that exercise before; an N-rep record needs a set of N reps or more before. So an exercise's first session in the new app tags nothing, and until his old history is brought over (segment 11) his first sessions here are measured against this app's history only. The design says nothing of this on screen, so nothing is shown. NEEDS BEN.
5. **One tag per exercise** (the demo; workout-notes "Still open"): of today's logged sets that set a record, the one with the best est. 1RM, the earliest on a tie. It holds the tag from its tick; unticking it or editing it below the record moves or removes the tag at once, since the tag is worked out from what is stored at every read.
6. **What a PR row says on Workout complete** (the demo: "Barbell Row · Est. 1RM PR · 214 lb", "Weighted Pull-up · 5-rep record · 45 lb"): one row per exercise with a tag, its kind the est. 1RM PR when the tagged set made one (the value its est. 1RM), else the largest rep count it set a record for (the value its weight). NEEDS BEN.
7. **Main lifts count**, deloads too: the rule has no exception for either.
8. **The haptic**: a set that is a PR when ticked plays success in place of selection (Ben's pick). A PR made by an edit plays nothing new.

## 6a · PRs in the moment · tasks

- [ ] **1. The rule, Mac tests first** (`Training/PersonalRecords.swift`, `Tests/TrainingTests/PersonalRecordsTests.swift`). `LiftHistory` (an exercise's heaviest pounds by exact reps) and `PersonalRecord` (the set's number and its kind: `.estimatedMax(pounds)` or `.reps(count, pounds)`); `PersonalRecord.of(_ sets: [LoggedSet], history: LiftHistory?) -> PersonalRecord?`. Tests: no history; est. 1RM beaten; rep record only (225 × 6 beats the 5-, 3- and 1-rep but not the est. 1RM); a set at 7 reps counts for 5, not 8; ties go to the earliest; un-logged sets ignored; a set without weight or reps ignored; equal is not a PR.
- [ ] **2. The read** (`WorkoutStorage.liftHistories(of:)`, `Store+Workouts.swift`, store tests). `SELECT exercise_id, reps, MAX(pounds)` over logged sets of finished workouts with pounds and reps above zero, grouped. Tests: the workout in progress is left out; un-logged sets are left out; two workouts give the heavier.
- [ ] **3. Into the live workout.** `LiveWorkout.Entry.record`; the model reads the histories beside the last times (once, at creation, as `last` is); `ExerciseCard.Row.isRecord` and `ExerciseCard.hasRecord`; `log` plays `.personalRecord` when the set it logged is then the entry's record. Model tests through the real store.
- [ ] **4. The tag** (`Screens/DesignSystem/RecordTag.swift`): the demo's pill, 16 high, 5 at the sides, radius full, `moss` on moss at 14%, 10/700 "PR"; tokens for the tint and the size where none exist. Beside the reps of the tagged row (10 to its left), fading in over 180 ms 150 ms after the tick (w18), out at once (100 ms) when it goes; on a closed card's row ahead of the tally, arriving with the row.
- [ ] **5. The picture.** `live.exercises`' sample gains a finished workout of the open exercise so its logged set is a PR, as the mock draws it; re-record on a fresh simulator; `make compare STATE=live.exercises`, open it.
- [ ] **6. Docs:** AGENTS.md ("The Workout tab", "Data": the read), this plan's notes as built.

## 6b and 6c

Each is detailed in this file by the session that takes it, before its first code, from the design references above and these rules:

- **6b:** the summary is a value in `Training` made from the finished `WorkoutRecord` and the session (Time, the PR count, Sets as logged of planned, Avg RPE of the rated exercises), so Session detail (segment 9) reads the same numbers. The screen is the Workout tab's while it shows, held by `WorkoutModel` after Finish, not stored: a kill or Done leaves it. The earned card is a design-system component (README: moss wash and edge). The story's timings become tokens. A new state `live.complete` (taps: "Jump to", "Workout complete" or as the renderer needs), its picture with the story ended.
- **6c:** a table (`v9`, every rule in AGENTS.md "Data"), holding what Ben answered, never what follows from it: the workout, the exercise, up or down, the weight offered, and whether he took it (✓) or not (✕, or the card closed unanswered). Next session's first weight is the taken weight when the exercise's last time has one, else its last time's sets (5A). The step is the exercise's (`Exercise.progressionStep`, 5 lb by default: Edit exercise is not built). Accessories only (not the running program's main lift), never bodyweight, never in a deload. Down reads the last time's sets against the targets its week asked. A set time's prompt is open (workout-notes "Still open"): not built, NEEDS BEN.

## What did not go as planned

### 6a, as built (worker `seg6`, 2026-12-01)

- Built as planned. Tokens added: `color.moss-tag` (moss at 14%, the demo's tag), `type.record-tag` (10/700), `size.record-tag` (16), `motion.duration.record-tag-delay` (0.15) and `motion.animation.record-tag-out` (100 ms ease-out, the demo's removal); the fade in is `quick` (180 ms).
- The fixture's last week gains Weighted Pull-up at 42.5 lb × 8, so the live states' 45 × 5 is the demo's PR (a 5-rep record, under 42.5 × 8's est. 1RM). Six live references changed for the tag on the closed Pull-up and, once logged at 165, Barbell Row; `live.exercises` and `live.allLogged` match their mocks.
- `PersonalRecord` holds the set alone: its kind (est. 1RM PR or an N-rep record) failed Periphery, since nothing in the app reads it until Workout complete names it. 6b brings the kind back with its row (rule 6), on the same function.
- A failed read of the histories is said as the last times' is ("Could not read your last sets"): one read at the workout's opening, one failure title.
- **The review** (a second agent; it ported the rule and the SQL grouping to Python and fuzzed 300,000 random histories against an exact-fraction reading of the rule). Nothing Critical. Important, taken: two equal est. 1RMs could compare as a PR, since a `Double` rounds Epley's division apart (175 × 2 before, 160 × 5 today, both 186⅔); the rule now compares weight × (30 + reps), exact on any weight, with a test. Minors taken: a failed read of the histories alone is tested (`failsHistoriesRead`); the store test proves un-logged sets of a finished workout are left out. Not taken: `LiveWorkout`'s `histories` keeps its default of none, as `last` does (the one production caller passes it; its model tests would fail without it). Noted for Ben: only the tagged set plays success, so a second set that also beat history (but not the first) plays the set's own tap (NEEDS BEN).
- Not seen: the tag's fade (no picture meets motion; the phone judges it), the success haptic on the phone.
