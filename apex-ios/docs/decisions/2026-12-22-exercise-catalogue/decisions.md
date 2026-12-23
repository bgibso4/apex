# Where the exercise catalogue lives: three options, A recommended (2026-12-22)

**Asked:** the 171-exercise list Ben approved ([the exercise list](../2026-12-22-exercise-list/decisions.md), PR #441: Deadlift a main lift, Shoulder Mobility kept) can't be built as the app stands. This page shows how the app should hold a full catalogue before any code changes. Design only: no app code, no migrations.

**Shown:** `page.html`. On claude.ai: https://claude.ai/artifact/HGfpJbrAQXk9uCMbJc5TMb (private to Ben). The mapping of the list's 125 new entries comes from `../2026-12-22-exercise-list/exercises.json`.

- **The six gaps, each confirmed in the code:** built-ins exist only through programs (`ExerciseCatalog`); how a set is counted lives in the plan (`SetWork.Amount`) and a never-done added exercise plans as reps (`WorkoutChange.Plan`); the clock and added weight are code-only (`Exercise.timing`, `Exercise.load`); an added exercise takes weight unless Bodyweight (`Store+Exercises.swift`); equipment (7) and muscles (17) are short, and written into the database's checks (v14, v16); `OldIDs.exercises` maps the 46 of his programs, 38 of the old library's 116 ids.
- **Options:** A, a library in code (`BuiltInExercises.swift` grows to 171; recommended: no rows, no seed, a rename is a code change and the id stays); B, a bundled JSON file read at launch behind an `ExerciseLibrary` protocol; C, rows seeded into the database by migration (riskiest: every fix is another migration on Ben's data, and duplicates by name must be merged).
- **Properties:** "Counted by" (Reps, Time by 5 s or by 1 s, Distance, A round) and "Weight" (None, Whole load, Added to body) replace `takesWeight`, `timing` and `load`. Equipment 7 → 15 (Smith machine, Trap bar, EZ bar, Landmine, Sled, Medicine ball, Band, Cardio machine). Muscles 17 → 21 (Obliques, Rotator cuff, Shins, Neck). Of the 125: 109 reps, 13 time, 3 distance; 84 whole load, 41 none; 17 use a new equipment word, 10 a new muscle; 7 stay Other; 3 have no muscle on purpose. Seven of the existing 46 change equipment (Dips and Weighted Pull-up become Bodyweight with added weight).
- **Easy Run** keeps its planned time and a tick, no clock, until its redesign: the one exception to "Time runs the clock".
- **New exercise and Edit exercise** gain two rows, Counted by and Weight (sketched, not mocked). On a built-in they start empty ("as the library says"); Ben's value wins over the library, a program's plan wins for its planned sets. Progression step follows Counted by (pounds with weight, 5/10/15 s for Time without, none otherwise) and resets when Counted by changes: worker's calls.
- **Renames:** ids never change; History shows today's name; Ben's own Edit exercise name wins; every old-app id mapped in `OldIDs` with a test over the old app's library.
- **Build plan:** 1 the two properties on `Exercise`; 2 one migration rebuilding `exercise`, `exercise_muscle`, `exercise_edit`, `exercise_edit_muscle` (two columns, longer word lists, the 15 s step; added rows get today's behaviour, edit rows get empty columns so built-ins keep their own); 3 the form rows and never-done plans; 4 the library of 171; 5 the old app's import (every old id mapped; exercises it still adds get Counted by and Weight from the old library's input fields); 6 a merge of name duplicates, only if pick 6 says so.

**Picks put to Ben (recommended first):** 1 where it lives: A / B / C · 2 muscles: main movers only / main and secondary · 3 Neck under: Back / Shoulders / its own group · 4 bike, rower, air bike start as: Time / Distance · 5 the two form rows: build as sketched / mock first · 6 old records already in APEX (release)?: no, nothing to merge / yes, add the merge · 7 Glute Medius Raise, Rotator Cuff (Luke), Fixed-Elbow Curl: Other until renamed / he says in a note.

**Chosen** (Ben, 2026-12-23, through the lead):

1. **A, a library in code.** First "not convinced"; after the lead explained it: "library it is".
2. **Main and secondary muscles**, but lists group an exercise by its main muscle only.
3. **Neck under Back.**
4. **Distance** for bike, rower and air bike, with his note: "I actually think it depends on session... is there a way to pick one or change it?" Confirmed: a default per exercise, plus switching how it is counted for one workout. Mocked in [the exercise form page](../2026-12-23-exercise-form/decisions.md).
5. **"Show me a mock first"**: the form's rows, in [the exercise form page](../2026-12-23-exercise-form/decisions.md). Pending.
6. **Yes**, the old records need a merge, but an investigation of them comes first (a separate job). Pending.
7. Glute Medius Raise is a side-lying leg raise under Glutes ("I don't know what it is... just go with that"); Rotator Cuff (Luke) is rotator cuff work under Shoulders; Fixed-Elbow Curl is biceps, elbow braced.

**Designed and deferred:** B and C kept on the page; a "was called" line in History; a merge step for name duplicates (built only on pick 6 = yes).
