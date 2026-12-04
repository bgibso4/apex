# Audit small gaps: one pull request (rows 10, 15, 16, the programs.md fix, the Privacy row, the picks-page record)

From `build/audit/completeness.md` rows 9, 10, 15, 16 and its doc fix (`pass2-features.md` items 6, 7, 11, 12).
Paths are under `apex-ios/Packages/ApexKit/` unless they start with `apex-ios/`. TDD: each test below is written
first, seen failing in `make fast`, then the change. Order: 7 (done) → 6 → 5 → 4 → 3 → 2, smallest first.

## Decisions (lead, 2026-12-03)

- **Row 9 is out of this PR.** It is its own pull request, built last: `docs/plans/2026-12-03-timed-progression.md` when its turn comes (kept in build/docs1 until then).
- **Row 10:** the measure-and-hold is opt-in for this one destination. Every other pushed screen's behaviour stays byte-for-byte as it is, with a test that says so. If that can't be done, row 10 gets its own pull request.
- **Row 16:**
  - The new token goes into `design/tokens.json` the way `design/README.md` says a token decided after the export is added, citing g1.
  - A simulator recording of the slide goes in build/docs1/ for Ben's page.
- **Order:** 5 → 4 → 3 → 2, smallest first; row 10 last, since it alone may split out.
- **Added after Ben's picks-page answers (lead, 2026-12-03):** Settings' Privacy policy row is hidden until he gives an address (Task 6); Cardio focus stays as it is; the picks page's decision record goes in this pull request (Task 7).

## Task 2 · Row 10: Exercise detail's rows open Session detail at that exercise

Design (locked): `design/export/APEX README.md:92` and `:96`: "already scrolled to the exercise. No highlight on
arrival: position is the cue." The Rep records page's History rows the same. So no decision; the area file's
"(at its top, NEEDS BEN)" (`apex-ios/docs/areas/exercise-detail.md:11`) is answered by the README.

Changes:
- `Sources/ScreenModels/Exercise/ExerciseDetailModel.swift:49,115-121,146,149` — `openSession` becomes
  `(UUID, Exercise.ID) -> Void`; `open(_ session:)` and `open(_ record:)` pass `exercise.id`.
- The three tabs that push it: `Sources/ScreenModels/Home/HomeModel.swift:189,204`,
  `Sources/ScreenModels/Progress/ProgressModel.swift:119,131`, `Sources/ScreenModels/Workout/WorkoutModel.swift:147,169`
  — `openSession(_ id: UUID, at exercise: Exercise.ID? = nil)` sets the new model value before the push.
- `Sources/ScreenModels/Session/Detail/SessionDetailModel.swift` — `public var focus: Exercise.ID?`: the card the
  page opens at; nil from History, Calendar, Workout complete. Kept only when a card of that id is on the page.
- `Sources/Screens/DesignSystem/PushedPage.swift:23-29,81-82,126-133` — an optional rest target: the page rests
  with that view's top at the content top instead of at `rest`. Measured, not `scrollTo(id:)`: the file's own
  comment (`:120-125`) says iOS 27.0 honours neither a starting `ScrollPosition` nor `scrollPosition(id:)`, and
  it already re-asserts a measured `rest` until the page is moved. So: a modifier on the target view reports its
  minY in the scroll view's named space; `rest` becomes that y (clamped to the content's end); the same
  `position.scrollTo(y:)` loop holds it. One concept added to one file; every other page is unchanged.
- `Sources/Screens/Session/Detail/SessionDetailScreen.swift:155-165` — the card whose `id == model.focus` takes
  the modifier.
- `apex-ios/docs/areas/exercise-detail.md:11` and `session-detail.md` "Its ways in" updated.

Tests first:
- `Tests/ScreenModelsTests/ExerciseDetailModelTests.swift:126` `aRowOpensItsSession` → also expects the exercise
  id; new `aRepRecordOpensItsSessionAtTheExercise`.
- `Tests/ScreenModelsTests/ProgressModelTests.swift` `aSessionRowFromExerciseDetailOpensSessionDetailAtThatExercise`
  (tile → detail → `open(row)` → `path.last` is `.sessionDetail(d)` with `d.focus == squat.id`);
  same on Home in `SessionDetailWiringTests.swift` (`fromHomesExerciseDetailItOpensAtTheExercise`) and
  `historysRowOpensAtTheTop` (`focus == nil`).
- `Tests/ScreenModelsTests/SessionDetailModelTests.swift` `aFocusTheWorkoutDoesNotHoldIsNone`.

Pictures: none change; every `session-*` state opens from History with no focus. The scroll itself has no
designed state (the mock renderer cannot reach a scrolled page): checked by `make run` on the simulator,
Progress › a lift › a session row, screenshot opened and listed in the hand-off.

Risk: `PushedPage` is on every pushed page. Its rest loop is fragile by its own account (`:117-125`); the
target path must not run when no target is given, and every `PushedPage` picture must stay byte-equal.

## Task 3 · Row 15: a past block's sheet shows its So far

What So far means for a finished block: the same three metrics over the whole block (README `:81`: Sessions done
÷ planned · Avg RPE of the block's RPEs · PRs set in the block): "23 / 25", its average, its PRs; at the label's
right `RunProgress.line(ofBlock:)`'s "Ended Nov 2" (`Sources/ScreenModels/Program/RunProgress.swift:300-308`,
already written for a past block). A block ahead still has none; the preview still has none (README `:87`).

Changes:
- `Sources/ScreenModels/Program/BlockSoFar.swift:1-4,24-27` — `guard let current = progress.block, index <= current`
  in place of `progress.block == index`; doc comments say "a block the run has reached".
- `Sources/ScreenModels/Program/BlockPlan.swift:37-39` unchanged (the note moves into So far when it shows).

Tests first (`Tests/ScreenModelsTests/BlockSoFarTests.swift`): `aBlockBehindSaysItsWholeSessionsRPEAndPRs`
(run in block 2, block 1's So far: "N / M", note "Ended …", `plan.note == nil`); `aBlockAheadHasNone` (`:55`) kept.

Pictures: none expected. `overview.block` taps Hypertrophy, the block the designed run is in
(`design/states.json:17`); `preview.block` has no run. Risk: a run with no week (`progress.block == nil`: paused
undated, or past its end) shows no So far for any block, as today; noted, not changed.

## Task 4 · Row 16: the segmented control's highlight slides (Settings motion g1)

g1 (`design/export/APEX README.md:89`, "Motion", Motion Explorations turn 8, owner 2026-12-02): "the thumb
sliding to the tapped side (250ms, no bounce) as the labels' colours fade". Nothing in "Decided on the phone"
overrides it. No token holds 250 ms: add `"segment-slide": { "curve": "spring", "duration": 0.25, "bounce": 0 }`
to `apex-ios/design/tokens.json:135-162` (motion.animation), `make generate`; list it in `design/README.md`'s
tokens row if it names demo-sourced values.

Change, one file: `Sources/Screens/DesignSystem/SegmentSwitch.swift:17-40` — one lit `Capsule` with
`matchedGeometryEffect(id:in:)` on a `@Namespace` (drawn behind the chosen label), and
`.animation(Tokens.Motion.segmentSlide, value: selection)` on the `HStack` only, so the parent's own content
change (ProgramPage's `SideSlide`, Progress's period turn) keeps its own motion and is not swept into this one.
The label colour fades in the same animation. Update `apex-ios/docs/areas/settings.md:8` and add a line to
`pushed-screens-and-motion.md`.

Who uses it (the audit says seven; it is nine screens, eleven uses, plus the lab's Charts exhibit):
Settings (`SettingsScreen.swift:82`: `settings.general`, `settings.kilograms`) · Progress (`ProgressScreen.swift:86`:
all six `progress.*`) · Exercise detail (`ExerciseDetailScreen.swift:98`: all nine `exercise.*`) · Edit and New
exercise form (`ExerciseFormFields.swift:46,51`: `exercise.edit`, `exercises.newMatches`) · Program overview and
preview (`ProgramPage.swift:20`: `overview.weeks`, `.progression`, `.progressionKilograms`, `.paused`;
`preview.weeks`, `.progression`, `.startAsks`; the sheet states behind it) · Log run (`LogRunSheet.swift:61`:
`run.log`, `run.logPast`, `run.edit`) · Run trends (`RunTrendsScreen.swift:49`: `run.trends`) · Set editor and
time editor (`SetEditorSheet.swift:42,45`: `live.setEditor`, `live.timeEditor`) · the live workout's parts
(`LiveWorkoutView.swift:47`: every `live.*` but `complete`).

Pictures: none should change. With `-UITest` animations are off and the lit capsule is drawn where it rests;
the capsule's frame is the same as today's background. If any moves by a pixel (the matched capsule laid out
once behind the row rather than per label), look at it before recording, and name it in the commit.

Test first: no Mac test can hold a SwiftUI animation (Screens is iOS-only). The token gets its line in the
generated-tokens test if one asserts the motion list (`scripts/tests/`, check). Proof is the device lab or
`make run`: tap Weight lb | kg in Settings, record with `simctl io recordVideo`, frames opened and listed.
Ben judges the feel on the phone (`needs-ben` only if it reads slow).

Risk: `.animation(_:value:)` placed too high would animate the screens' content swaps; keep it on the track.

## Task 5 · The doc fix

`apex-ios/docs/areas/programs.md:13` — replace "Not built: the block sheet's So far (Sessions, Avg RPE, PRs: a
block's PRs need each workout judged against what came before it)." with what is built: So far on the sheet of
a block the run has reached (`BlockSoFar`), Sessions done ÷ planned, Avg RPE, PRs, "Week 3 of 5" or "Ended Nov 2"
at its label's right; none for a block ahead or on a preview. Lands with Task 3.

## Task 6 · Settings' Privacy policy row is hidden

Ben, 2026-12-03 (picks page, pick 8): "Hide it until you give an address for the privacy policy." Cardio focus
(pick 7) stays as it is: no change.

- `Sources/Screens/Settings/SettingsScreen.swift:127`: the About group loses the `Privacy policy` row and keeps
  Version. One line says why, with his words and the date, so it comes back when the address is known.
- Proof: the row is a view with no logic behind it, so there is no unit test to write first. The proof is
  `SettingsPictureTests`: the change makes it fail against the old references (seen failing), then they are
  re-recorded on a shut-down simulator and the new pictures, About with Version only, are opened and listed. The compare with the mock (`make compare STATE=settings.general`)
  now differs in About on purpose.
- `apex-ios/docs/areas/settings.md:7`: Privacy policy moves out of "What waits, drawn but not wired" into one
  line: hidden until Ben gives the policy's address (picks page, 2026-12-03); the mock draws it.

## Task 7 · The picks page's decision record (docs only, done)

`apex-ios/docs/decisions/2026-12-03-picks-page/decisions.md` is the lead's answers file copied byte for byte (his
words verbatim, then the table). `apex-ios/docs/decisions/README.md` gains its row: what was shown (the lead's
picks page, https://claude.ai/artifact/7qEe2VFwMc5RdzANSaxxmx, private to Ben: the day circle's options and the audit's questions) and what is still open.

## Done for this pull request

`make build`, `make fast`, `make lint`, `make affected` (Live, Session, Settings (Tasks 4 and 6), Progress, Exercise, Exercises,
Overview, Preview, Run picture classes and the journeys the map names). Hand-off lists the simulator screenshots
and frames opened for Tasks 2 and 4, and the recording of the slide (Task 4) copied to build/docs1/.

## Where I am

- 2026-12-03: plan committed (a296f7d4). Tasks 6 and 7 added from Ben's picks-page answers; Task 7's record
  committed (docs only). Builds held until the lead's go; next on the go: Task 6, then 5 → 4 → 3 → 2.
- 2026-12-03 22:40: build go. Merged origin/main (1276638e). Committed: Task 3 (3b8dc020; the history is
  also read for a block behind, `ProgramContentModel.entries(forBlock:)`, which the plan missed), Task 2
  (ad12b3b2), Task 4 (fd6cbb08), Task 6 (ae2b8af9). Red seen for 2 (compile) and 3 (`soFar` nil); `make fast`
  1957 green; `make build` green; `make affected` 26 picture classes green, none re-recorded: About is below
  Settings' picture, so Task 6 changes no reference. Next: simulator proof (slide, About, Session at exercise),
  `make unused`, review, push, PR.
- 2026-12-03 23:45: simulator proof in build/docs1/small-gaps-proof/ (the slide's frames, About with Version alone,
  Session detail at Back Squat). It showed the PRs card sharp under the bar, fixed in 0ff3d3f5 (the edge shows
  while held at a target) and seen soft (session-at-exercise-2.png). Review: `focus` now cleared by Edit session
  (test first); a test for a Rep records row. Not written: `aFocusTheWorkoutDoesNotHoldIsNone` (the view marks a
  card only when one has that id, so the model keeps no check). The test that other pushed pages are unchanged is
  the 26 picture classes. `make unused` clean. Next: push, PR, gate.
