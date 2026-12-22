# The exercise list: what the app has, what the old sheet adds, what is proposed (2026-12-22)

**Asked:** Ben, 2026-12-22: "there is a lot of exercises missing from my exercise list... cross reference the existing exercise list and look to create a more comprehensive list. Take inventory first and create a claude artifact that clearly groups (probably by muscle group) each existing exercise in the app and the new ones we'd be adding." Then, while it was being made: "We probably want to use better names than the ones that i have listed in that sheet too. some of them are very short form."

**Shown:** `page.html`. The claude.ai link goes here once the lead has put it on the picks page. `exercises.json` is the same list, machine-readable, for the job that builds it (each exercise's name, status, group, equipment, tracking kind, the app's muscles, its old names and its gaps; the sheet's 108 entries and what each became).

- **In the app today: 46**, all built in because a program holds them (`Training/BuiltInExercises.swift`; `ExerciseCatalog` collects them from the programs). 15 of their names are short forms, and a clearer one is proposed for each (DB Curls to Bicep Curl (Dumbbell), KB Swings (Heavy) to Kettlebell Swing (Heavy), Lateral Raises to Lateral Raise (Dumbbell) …). An id never changes, so old records still match.
- **From Ben's old sheet: 108 entries.** 27 are already in the app (Bench is Bench Press, OHP is Overhead Press, Tri Pushdowns is Tricep Pushdown, a Run is a run); **78 exercises are missing** (a few entries are one exercise twice: Bike, Speed Rope and Sprints under both Warm Up and Cardio; Med Ball Slams and Medicine Ball Throw Downs). Each gets a full name in one style (the movement, then the equipment where there are variants; Single-Arm and Single-Leg in front), with his name beside it. Judgement calls are noted on the page: Pullups taken as the Weighted Pull-up and BW Pullups as a Pull-up; KT Swings as the app's one kettlebell swing; One Handed Farmers Carry as a Suitcase Carry; Hack Squat - Front as a Reverse Hack Squat; Low Ab Crunch as a Reverse Crunch; Rotator Cuff - Luke kept as he wrote it. Three whose movement the sheet does not make clear keep a name close to his (DB Row - Overhead, Lateral Cable Ex, Fixed Elbow Curl).
- **Proposed new: 47** common ones a strength and hybrid athlete does (Front Squat, Trap Bar Deadlift, Chin-up, Plank, Pallof Press, Sled Pull, Wall Ball, Couch Stretch …). **171 in all.**
- **Groups:** the sheet's (Chest, Back, Quads, Hamstrings, Glutes & Hips, Shoulders, Arms, Abs & Core, Calves, Conditioning & Cardio, Warm-up & Mobility). The app's body parts are fewer (Legs, Back, Chest, Shoulders, Arms, Core); each exercise carries the app's muscles, so its body part follows. Side Plank moved from his Hamstrings/Glutes to Core.
- **What the app can't hold well yet (flagged, no schema proposed):**
  1. No place for a built-in exercise that no program uses: built-ins are only what the programs hold. The build job decides first: a library list in code that the catalogue adds, or rows written into `exercise`.
  2. Tracking kind (reps, seconds, meters) lives in a program's plan, not on the exercise. New exercise has no field for it, and Add exercise plans a never-done one as reps. 16 entries are timed or by distance (holds, carries, sleds, cardio machines).
  3. The live card's clock and added weight ("+29 lb") are code-only; an added exercise has neither.
  4. An added exercise asks for a weight unless its equipment is Bodyweight: 12 entries take no weight but have other equipment.
  5. Equipment has no Smith machine, landmine, trap bar, sled, EZ bar, medicine ball, band, jump rope or cardio machine (22 entries filed under Other or Machine); muscles have no neck, rotator cuff, obliques or shins.
  6. The import of old records matches by old id, else by name: a renamed built-in (Pec Dec to Pec Deck) would come in twice unless its old id is mapped in `OldIDs.exercises`. Each entry keeps its old names for that.

**Chosen:** pending.

**Designed and deferred:** nothing yet; the list is built in a later job once Ben has agreed it (no app code and no catalogue change in this one).
