# Focus tags: plan

**Ben picked B (2026-12-04):** grey pills, one per area, under the description on the Programs card and on the preview's top card (`~/projects/apex/apex-ios/build/program-history-mock/t-b-card.png`, `t-b-preview.png`, source `src/t-b-card.html`, `src/t-b-preview.html`; notes Part 2). The quiet line (t-a) is dropped.

## Where the values come from

- The old app, read only and left unchanged: `apex-rn/src/data/functional-athlete-pillars.json` and `pillars-hypertrophy.json` both have `"focus": ["hips", "core", "back"]`. No other program has a focus.
- The native ids: old `functional-athlete-pillars` is native `pillars` (`Training/OldIDs.swift`). `pillars-hypertrophy` keeps its id. Functional Athlete has no focus.

## The pill: reuse `Tag(isQuiet: true)`, no new component

The mock's pill is the same component as History's "Moved" tag, which is what the notes say it copies:

| | Mock (`t-b-card.html`) | `Tag(isQuiet: true)` (`DesignSystem/Tag.swift`) |
|---|---|---|
| Height | 20 | `Metric.height` 20 |
| Side padding | 8 | `Metric.sidePadding` 8 |
| Shape | radius 999 | `Capsule()` |
| Fill | rgba(237,238,240,0.08) | `Tokens.Color.tagFill` (#EDEEF0 at 0x14, which is 8%) |
| Text colour | #8F9098 | `Tokens.Color.textSecondary` |
| Font | 11/700 | `Tokens.Typography.eyebrow` (11, bold) |

- The pills sit in a row: `HStack(spacing: 6)`. The mock also allows them to wrap (`flex-wrap: wrap; gap: 6px`), and `DesignSystem/FlowRows` does that (`FlowRows(spacing: 6)`), so use it. Three short words never wrap on a phone.
- No new tokens. The 6 pt gap and the 10 pt top margin are the mock's layout numbers, kept in each view's `Gap` enum as today's gaps are.
- One small shared view, `FocusTags(tags:)` in DesignSystem (FlowRows of quiet Tags). Both cards use it, so the layout is written once (DRY). It is about 10 lines.

## Where the pills sit

- **Programs card** (`Screens/Programs/ProgramCardView.swift`): the pills go between the description (`card.line`) and `BlockBars`, 10 pt below the line. The line-to-bars gap stays 16 pt from the pills (the mock's bars keep their gap).
- **Preview top card** (`Screens/ProgramPreview/PreviewTopCard.swift`): the pills go between `model.line` and `BlockBars`, 10 pt below the line, and the bars stay 16 pt below the pills.
- With no focus, nothing is drawn and no space is kept. Anchor, Summit and the rest look exactly as today.
- Home's program card is not touched: the mock draws only Programs and the preview.

## Where it lives

- `Training/Program.swift`: a new `public let focus: [String]` beside `goal`, `level` and `line`, in the program's own order, lowercase as the old data has it. It defaults to `[]` in `init`, so other programs and fixtures don't change.
- `Training/BuiltInPrograms.swift`: `focus: ["hips", "core", "back"]` on `pillars` and `pillars-hypertrophy`. The values are hand-copied facts, like the weeks; nothing reads the old JSON at run time.
- `TestSupport/SamplePrograms.swift`: the sample Pillars (the Library demo's card) gets the same `focus`, so `programs.active` draws what t-b-card shows.
- No table and no migration: a program is built in, and the database keeps only its id.
- **The words** live in one place in `ScreenModels`: `Program.focusTags: [String]`, the focus capitalised ("Hips", "Core", "Back", as the mock shows). `ProgramCard.focus` and `ProgramPreviewModel.focus` both read it.

## Pictures that change

- **`programs.active`** (`ProgramsPictureTests`): the Pillars card gains Hips · Core · Back. Its mock (`design/mocks/programs.active.png`, from Ben's `library.dc.html`) doesn't have them.
  - Compare it by eye with `t-b-card.png`, and say so in the PR.
  - Record the departure in `docs/decisions/` (the decision-trail rule): Ben's pick, with t-a and t-b archived.
- **Preview states** (`preview.weeks`, `.progression`, `.lift`, `.block`, `.startAsks`): **no change**. The preview demo is Summit, and Summit has no focus.
  - t-b-preview's "Legs, Back" is sample text the lead put on Summit; t-b-card draws Summit with no pills, so the two mocks disagree.
  - The default is to give Summit no focus.
  - The proof that the preview draws its pills is the Mac test on `ProgramPreviewModel.focus` and the shared `FocusTags` view `programs.active` shows (no `preview.focus` state: see "Where I am").
- Home states: no change.

## Tests first (Mac, `make fast`)

1. `Program.focus` of the built-in programs: Functional Athlete [], both Pillars ["hips", "core", "back"].
2. `ProgramCard` for the sample Pillars carries the tags, and Anchor's carries none.
3. `ProgramPreviewModel` for Pillars Hypertrophy carries them, and Summit's carries none.

## Size and order

- One PR: about 10 files and one picture (`programs.active` re-recorded; `preview.focus` dropped, see "Where I am").
- Steps, in order:
  1. Write the red tests.
  2. Add the type and the values.
  3. Add `FocusTags` and the two views.
  4. Record the pictures and add `states.json`.
  5. Run `make affected`.
  6. Take a gate turn.
- No new journey: the pills are a read-only line in flows that already have journeys.

## NEEDS BEN (plainest defaults)

1. **The preview mock shows Summit with "Legs, Back".** Default: Summit keeps no focus (no real program gives it one, and t-b-card draws it bare). The preview is shown with Pillars in a new state instead.
2. **Pillars' description repeats its focus** ("Functional Athlete with more for hips, core and back"). Default: keep both as written; rewording the description is his call.
3. **Home's program card.** Default: no pills, as in the mock.
4. **Lowercase or capitalised.** Default: capitalised, as the mock draws them (the old app drew them uppercase).

## Where I am

- 1. Decision record committed (docs/decisions/2026-12-04-focus-tags, both READMEs). Next: red tests.
- 2. Red tests written (BuiltInProgramsTests.theirFocusIsTheOldApps, ProgramsModelTests.aCardCarriesItsProgramsFocusAsTags, ProgramPreviewModelTests.itShowsTheProgramsFocusAsTags): red on `make fast`, no member 'focus'. Program.focus, the values, the sample Pillars and `Program.focusTags` (ScreenModels/Programs/Program+FocusTags.swift) written; green run waits on design1's lock.
- Change from the plan: no `preview.focus` state. `states.json` takes a mock by page or picture, and no mock draws Pillars' preview (t-b-preview is Summit with sample text), so the state would have nothing to compare with. The preview's pills are the same `FocusTags` view `programs.active` proves, its model is Mac-tested, and a `make run` screenshot of Pillars' preview goes on the PR.
- 3. Green on `make fast` (exit 0). Found on the way: `Program.replacingExercises` (Training/Program+Exercises.swift) rebuilds a Program with every field by name, so a new defaulted field there falls silently to its default; focus is now carried, and ProgramsModelTests' focus test catches it.
- HOLD (lead, Ben's three-builders rule): pushed here. Next, when the lead says go: write FocusTags (FlowRows(spacing: 6) of Tag(text:, isQuiet: true)) into Screens/DesignSystem/; add `FocusTags(tags: card.focus)` 10 pt under the line in ProgramCardView and PreviewTopCard (bars stay 16 under, only when focus is non-empty); `make build`; re-record programs.active; `make affected`; a `make run` screenshot of Pillars Hypertrophy's preview for the PR; `make unused`; open the PR; gate; merge; closing checklist.
- 4. FocusTags drawn on both cards, make build green, programs.active re-recorded (checked by eye against t-b-card: matches). Next: affected, unused, PR, review, gate.
- 5. PR #348 open (3f149874), affected 51 passed, unused clean; second-agent review running. Next: gate under the lock, merge, make device from origin/main, close.
