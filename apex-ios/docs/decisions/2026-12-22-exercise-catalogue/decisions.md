# Where the exercise catalogue lives: three options, A recommended (2026-12-22)

**Asked:** the 171-exercise list Ben approved ([the exercise list](../2026-12-22-exercise-list/decisions.md), PR #441: Deadlift a main lift, Shoulder Mobility kept) can't be built as the app stands. This page shows how the app should hold a full catalogue before any code changes. Design only: no app code, no migrations.

**Shown:** `page.html`. On claude.ai: https://claude.ai/artifact/HGfpJbrAQXk9uCMbJc5TMb (private to Ben). The mapping of the list's 125 new entries comes from `../2026-12-22-exercise-list/exercises.json`.

- **The six gaps, each confirmed in the code:** built-ins exist only through programs (`ExerciseCatalog`); how a set is counted lives in the plan (`SetWork.Amount`) and a never-done added exercise plans as reps (`WorkoutChange.Plan`); the clock and added weight are code-only (`Exercise.timing`, `Exercise.load`); an added exercise takes weight unless Bodyweight (`Store+Exercises.swift`); equipment (7) and muscles (17) are short, and written into the database's checks (v14, v16); `OldIDs.exercises` maps 46 of the old app's 117 library ids.
- **Options:** A, a library in code (`BuiltInExercises.swift` grows to 171; recommended: no rows, no seed, a rename is a code change and the id stays); B, a bundled JSON file read at launch behind an `ExerciseLibrary` protocol; C, rows seeded into the database by migration (riskiest: every fix is another migration on Ben's data, and duplicates by name must be merged).
- **Properties:** "Counted by" (Reps, Time by 5 s or by 1 s, Distance, A round) and "Weight" (None, Whole load, Added to body) replace `takesWeight`, `timing` and `load`. Equipment 7 → 15 (Smith machine, Trap bar, EZ bar, Landmine, Sled, Medicine ball, Band, Cardio machine). Muscles 17 → 21 (Obliques, Rotator cuff, Shins, Neck). Of the 125: 109 reps, 13 time, 3 distance; 84 whole load, 41 none; 17 use a new equipment word, 10 a new muscle; 7 stay Other; 3 have no muscle on purpose. Six of the existing 46 change equipment (Dips and Weighted Pull-up become Bodyweight with added weight).
- **New exercise and Edit exercise** gain two rows, Counted by and Weight (sketched, not mocked).
- **Renames:** ids never change; History shows today's name; Ben's own Edit exercise name wins; every old-app id mapped in `OldIDs` with a test over the old app's library.
- **Build plan:** 1 the two properties on `Exercise`; 2 one migration rebuilding the added and edit tables (two columns, longer word lists, rows copied with today's behaviour); 3 the form rows and never-done plans; 4 the library of 171; 5 the old ids; 6 a merge of name duplicates, only if pick 6 says so.

**Picks put to Ben (recommended first):** 1 where it lives: A / B / C · 2 muscles: main movers only / main and secondary · 3 Neck under: Back / Shoulders / its own group · 4 bike, rower, air bike start as: Time / Distance · 5 the two form rows: build as sketched / mock first · 6 old records already in APEX (release)?: no, nothing to merge / yes, add the merge · 7 Glute Medius Raise, Rotator Cuff (Luke), Fixed-Elbow Curl: Other until renamed / he says in a note.

**Chosen:** pending.

**Designed and deferred:** B and C kept on the page; secondary muscles; a "was called" line in History; a merge step for name duplicates (built only on pick 6 = yes).
