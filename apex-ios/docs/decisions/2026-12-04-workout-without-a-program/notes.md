# A workout without a program, and a new exercise from inside the picker

All pictures are 390 × 844 at 3×, taken the way the add-set mock was: Ben's own demo page opened in headless
Chrome, taken to the state, saved as static HTML (`src/frozen/`), then only the new piece changed by a small script
(`src/tools/build.py`). Nothing under `design/` or the app was touched. The day is set on Thu, Oct 22, after
Pillars finished (the Workout demo's no-program card says "Pillars finished Oct 18").

## Part 1. A workout without a program

**1-way-in.png.** The Workout tab with no program, as it is today: "Log a workout without a program" is the quiet
line under Choose a program. Home's No Active Program card is the same card.
When it shows (code: `ActionCard.swift`, `HomeModel.secondary`, `WorkoutModel.content`): with no program running
(none ever, or the last one ended or finished) and while a program is paused, on Home and on the Workout tab. Not on
a rest day of a running program: the rest-day card has no button at all, and not under Up next. Today a tap does
nothing.

**2a-empty-title-workout.png (recommended) and 2b-empty-title-date.png.** Right after the tap: the live workout
screen with nothing in it. The header keeps its usual shape: the eyebrow where the program and week go says
"Without a program" (his own words on the control), the title, the bar (empty), "0 exercises · 0:08". No Warm-up ·
Exercises · Post-workout tabs: nothing is planned for either protocol, so the switch would hold two empty tabs. One
card says "No exercises yet / Add them as you go. Each one starts from what you did last time." with a blue Add
exercise inside it. The ••• menu still has Add exercise too.

**3-picker.png.** The existing Add exercise sheet over the empty workout, one row picked. The only change: with
nothing in the workout yet, Do it next and Add to end mean the same thing, so one blue "Add" capsule floats where
the pair goes. Once one exercise is in, the pair comes back (as in n-a-saved.png).

**4a-with-exercises-add-set.png (recommended) and 4b-with-exercises-edit-sets.png.** Three exercises in: Bench
done (3/3), Landmine Press open, Lat Pulldown waiting. Landmine Press has never been done, so it arrives with one
empty set: the set number, a dim "–" for weight and reps, and the blue ring of the next set; its line says "No
history yet" where a planned card says its target. Tapping the "–" opens the set editor as any weight does. 4a has
Add set always at the card's foot, above Detail · Swap · Note. 4b keeps today's rule: Add set appears only after
••• › Edit sets (the menu shown open). The end button is Finish workout, since there is only one part.

**5-history-row.png.** A group of its own above Pillars, labelled "Without a program", drawn exactly as a run's
group. Its row: "Workout", "3 exercises · 10 sets · 1 PR", the date at the right. "10 sets", not "10 of 10": with
no plan there is nothing to be "of".

**6-session-detail.png.** Session detail's top card: "Without a program" where "Pillars · Week 3 · Hypertrophy"
goes, "Workout" as the title, Sets "10" with no "/ 21". The cards below have no Target line. The bar's title stays
the date, as every Session detail.

### The choices

**Title of the workout.**
- A. "Workout" (2a). Drawback: every such workout is called the same, so History tells them apart only by date
  and their second line.
- B. The date (2b). Drawback: it repeats what Session detail's bar and History's right column already say, and
  in History the row would read "Thu, Oct 22 ... Thu, Oct 22".
- **Recommend A.** The date is already everywhere around it; "Workout" reads cleanly beside named sessions.

**Empty state.**
- A. The card with Add exercise inside it (2a). Drawback: one extra tap before the picker.
- B. Skip the empty screen: the tap opens the workout with the Add exercise sheet already up (that is 3-picker.png
  over 2a). Drawback: closing the sheet without adding drops him on an empty screen anyway, so A's card is needed
  either way.
- **Recommend A**, and open the sheet straight away only if he finds the extra tap annoying on the phone.

**Add set always visible here, or only through Edit sets.**
- A. Always at the card's foot in a workout with no program (4a). Drawback: one 48px row taller per open card, and
  the card differs from a program's card.
- B. Only through ••• › Edit sets, as with a program (4b). Drawback: in this workout every set after the first is
  one he adds himself, so he would open the menu for nearly every exercise. Two taps far from the card, every time.
- **Recommend A.** With a program the sets are planned and adding one is rare, so hiding it is right there. Here it
  is the main way sets come into being.

### Smaller calls the mock made (his to overrule)
- No "Added" tag on the cards: in this workout every exercise is added, so the tag would say nothing.
- An exercise done before arrives with last time's sets, as Add exercise already does ("3 sets of 5 at 135 lb, from
  last time"). Only a never-done exercise starts with one empty set.
- History pills: Upper and Lower are a session's kind, which only a program states, so this row shows under All,
  PRs and the search, not under Upper or Lower.
- While a program is paused, a workout done that day would still sit in its own "Without a program" group, at its
  date, which splits the run's group in two. The other way is to keep it inside the run's card with a grey
  "Without a program" tag (as Moved). Not drawn; worth a word from him.

## Part 2. A new exercise from inside the picker, with no sheet on a sheet

In every option the form never opens as a second sheet. It is the same New exercise form All exercises has
(`ExerciseFormFields`, already one view shared by New exercise and Edit exercise), shown inside the picker's own
sheet.

**Option A. A "New exercise" row, the form in the same sheet.**
- n-a-list.png: a "New exercise" row sits at the top of the list, under the search, with a blue plus and a chevron.
- n-a-form.png: tapping it swaps the sheet's content for the form, like a push inside the sheet: the ✕ becomes a
  back chevron to the list, the title "New exercise", ✓ top right (grey until there is a name, as today).
- n-a-saved.png: ✓ saves and slides back to the list with the new exercise first, already picked, tagged "New",
  "1 set, no history yet"; Do it next and Add to end float as for any pick. From Swap, ✓ swaps at once (Swap is
  one tap anyway).
- Drawback: the row costs 58px at the top of a list he mostly uses to pick existing exercises, and the name he
  may already have typed in the search is typed again.

**Option B. "Create ‘<typed name>’" when the search finds nothing.**
- n-b-row.png: type "Landmine Press", nothing matches, and the one row reads Create "Landmine Press" / "Name only.
  Add its muscles and equipment later." One tap makes it and picks it.
- Drawback: the exercise starts with no muscles, no equipment and the default lift type, so History's body-part
  filter and the picker's filter miss it until he fills them in under All exercises. And nothing shows the way in
  until he types.

**Option C (recommended). The search row opens the form, name already in it.**
- n-c-row.png: the same no-match search shows New exercise "Landmine Press" ›. Tapping it opens the form in the
  sheet as in n-a-form.png, the name already filled and ✓ already blue, so a quick ✓ saves with just the name, and
  the muscles are one glance away if he wants them. Saving returns to the list picked, as n-a-saved.png.
- Drawback: like B, the way in only appears once he types. That is also why it is quiet: he always searches before
  he decides an exercise is missing.
- **Recommend C**, with A's row kept out. It costs no room in the list, it reuses the typed name, it keeps the full
  form one tap away without forcing it, and nothing is ever stacked.

## What the design rules say (the lines leaned on)

- APEX README line 120, live workout header and menu: "every tab has the same header (program and week, the session
  name, progress bar, exercise count and clock) ... Add exercise · Reorder, then Finish workout · Discard workout".
  Kept the header's shape and put "Without a program" in the program-and-week place.
- Line 132, Add exercise: "the standard large sheet with a close button ... Two equal 50px capsules then float over
  the list, Do it next (blue) and Add to end (glass) ... The sheet closes and you are on the Exercises tab at the new
  card, which carries an Added tag and no target line." Used for the picker, the picked row, "no target line"; the
  one-capsule case and the dropped Added tag are the mock's calls.
- Line 126, card buttons: Detail · Swap · Note "reviewed again ... the three equal pills stay". Add set sits above
  them and does not touch them.
- Line 80, All exercises: "New exercise (the +) is Edit exercise's sheet, empty, with ✓ grey until there is a name".
  The form inside the picker is that sheet's body, unchanged. Its "Already in your list" and the exact-name ask
  ("Bench Press already exists") would carry over as they are.
- Line 82, Program actions: Home after ending shows "Choose a program, Log a workout without a program"; paused,
  "Log a workout without a program under the button", and "the days before it are free (rest days, or a workout
  logged without the program)". Where the way in shows, and that such a workout does not touch the paused run.
- Line 139, Workout complete: its top card is Session detail's (program line, session name ...). So Workout complete
  for this workout reads the same as 6-session-detail.png: "Without a program", "Workout".
- Line 154, haptics: Add set already has its light impact.
- design/README.md line 27: "A sheet is not see-through". Every sheet here is drawn solid.
- design/README.md line 44: Continue and Finish workout are pinned above the tab bar in the app. The demo draws the
  button at the end of the content, so the pictures do too.
- design/README.md line 38: every ••• item has an icon; Edit sets got a pencil in 4b.
- docs/areas/history.md: "A group is a run". A workout with no run needs a group of its own, which is why 5 adds one.

## Not drawn

- The pinned Finish workout above the tab bar (the app has it, the demo does not draw it).
- Workout complete for this workout (it is Session detail's top card, so 6 shows it).
- Calendar: a done day is moss whatever its program (design/README.md line 49), so nothing changes there except the
  day card's title, "Workout".
- Home and the Workout tab while this workout runs (the resume card would say "Workout").
- The keyboard in n-b and n-c, and the "Already in your list" matches in the form.
- Swap inside this workout: it works, but its subtitle "<exercise> stays in the program" has no program to name.
  Likely just dropped here.
- The paused-program version of the way in (the paused card with the same line under Resume program).

## The data-model question

Today a workout cannot exist without a program run. In `Store/Migrations.swift`, migration v6, the `workout` table
has `run_id TEXT NOT NULL REFERENCES program_run (id)`, `week INTEGER NOT NULL CHECK (week >= 1)` and
`session_id TEXT NOT NULL` (non-empty), with a unique index on `(run_id, week, session_id)`; no later migration
(through v20) changes those columns. So this feature needs a migration that rebuilds `workout` with all three
nullable together (all or none), the unique index made partial (only where `run_id` is set), and every read that
`JOIN`s `program_run` (`Store+Workouts`, `Store+SessionDetail`, `Store+History`, `Store+ExerciseHistory`,
`Store+Pains`) made to keep such a workout. Its exercises already fit: `workout_change` rows with `replaces` NULL
are adds and carry their planned sets (v20). Questions whose answer changes the model: does a workout without a
program ever belong to a run (one done while a program is paused), or always to none; and does it need a name of
its own later, or is "Workout" enough for good. Nothing was changed.
