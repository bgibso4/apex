# Day circle, round 2: every mark on a day, in all three places

Ben rejected round 1's A. A blue dot under a day is too close to the grey run dot that sits in the same place. He also asked how the Workout tab's white bar works with the run dot.

## How to read the pictures

There is one picture per view: `<option>-home.png`, `<option>-workout.png` and `<option>-calendar.png`. There are also three `now-*.png` pictures, which show the app as it is built today.

Each picture holds the same week twice:

- **Top (morning):** today is Wed 18. Its run is logged and its session is not done yet. On the Workout tab and in Calendar, Sun 15 is picked: a rest day with a run.
- **Bottom (evening):** today is done, run and all, and today is the picked day.

So every picture shows the four hard days: today done, picked and with a run; another done day with a run (Tue 17); today not done with a run; and a picked rest day with a run. Calendar adds the week before, so you can see how a month of done days looks.

Each picture is 380 pt wide at 3×, with no caption inside it.

## Now (`now-*.png`)

- **The circles:** today done is drawn as a moss disc with the blue ring painted on its edge. This is the clash Ben saw.
- **No run marks yet:** the app draws no run mark anywhere. Calendar keeps an empty row for the dot ("until cardio is logged"). Home and the Workout strip have no room for one.
- **The bar:** on the Workout tab, the bar sits 6 pt under the circle.

## What the design export draws

| Place | Export source | Today done | Run dot | Picked day |
|---|---|---|---|---|
| Home | Home Explorations 13c | Blue ring and tint kept, with a moss tick inside (= option C) | Not drawn (silent) | Nothing is picked |
| Workout tab | Workout demo | Moss disc with the blue ring **outside** it and a 2 pt gap: `0 0 0 2px card, 0 0 0 4px blue` (= option A) | Not drawn (silent) | White bar, not shown with a run |
| Calendar | Calendar demo | Never drawn: the demo always draws today as "today" (silent) | Grey 4 pt dot, 3 pt under the circle | White ring, 2 pt outside |

The app's inside-edge ring matches neither export picture. The export never draws a run on This week or on the Workout strip.

## The run dot and the bar (options A, B and C)

- **One rule everywhere:** the run dot always sits right under the circle, in the Calendar's own row (3 pt gap, 7 pt row).
- **Home:** This week gains that row, 7 pt taller.
- **Workout tab:** the bar moves below the dot row. A picked day with a run shows the dot, then the bar under it, and the two do not touch.
- **What that costs:** the strip grows by about 4 pt, and the bar still slides along its own line.

## The options

**A. The Workout demo's ring, everywhere.**
- Today done is the moss disc with the blue ring outside it and a gap between them, so the blue never touches the moss.
- This is the export's own answer, on the Workout tab.
- Drawback: in Calendar, today picked and done wears two rings outside it, blue and then white. That is three layers on one day, and the white ring reaches the run dot.

**B. Today is told by its letter, so a done day is always just moss.**
- Today not done keeps its blue ring.
- Once done, today is a moss disc like every other done day.
- Its weekday letter is blue on Home and on the Workout tab, and its column letter is blue in Calendar.
- On the Workout tab, the picked day's letter stays white and the bar stays.
- Drawback: in Calendar, once today is done and another day is picked, only the blue W above its column says which day is today.

**C. Home Explorations 13c, everywhere (round 1's D).**
- Today keeps its blue ring and tint all day.
- Once done, the tick (Home and Workout) or the date (Calendar) turns moss.
- This is the export's own Home answer.
- Drawback: today done is a dark circle, while yesterday is a solid moss disc, so it reads as less done. That is the "doesn't show up that well" Ben described.

**D. B, and the bar becomes the Calendar's ring.**
- The same as B on Home and in Calendar: `D-home.png` and `D-calendar.png` are drawn identically to B's.
- On the Workout tab, the white bar is dropped and the picked day wears the Calendar's white ring instead.
- Under the circle, all three views then hold only the run dot: one mark for "picked" and one place for "run".
- Drawback: it undoes the decided bar and its slide (`motion.animation.day-marker`, quickened at Ben's request on 2026-11-30).

## Recommendation

**B.** It is the quietest. Blue only ever means "today, not done yet", and moss always means done, so the two never meet on one circle. Every done day looks the same, which is what Calendar's "Decided by Ben" rule already says. The run dot gets one place in all three views, and the bar keeps its decided slide. If Ben wants one picked mark everywhere, D is B with the bar swapped for the ring.

## Not verified, and how these were made

- **Not the app:** no build and no simulator. These are HTML drawings using the app's measures and tokens (WeekDayCell, WeekStrip, CalendarDayCell and DayRing) and the demos' colours, rendered with headless Chrome by `tooling/draw.py` and `tooling/shoot.sh`.
- **Approximations:**
  - The tick is an SVG drawn to look like the app's SF Symbol.
  - Today's tint is the app's 10%, where the demos use 14%.
- **Home:** drawn without the rest of the This week card.
- **Calendar:** drawn without the program and block labels.
- **Motion:** not covered, neither the tick's pop nor the bar's slide.

## For whoever builds Ben's pick (lead, 2026-12-03)

- With A, B or C: add the run dot's row to Home's This week (WeekDayCell, 3 pt gap and a 7 pt row, as CalendarDayCell), and move the Workout strip's bar below that row (WeekStrip).
- Put the finding "the export draws today done two ways (Home Explorations 13c: blue ring with a moss tick; the Workout demo: a moss disc with the blue ring outside it and a 2 pt gap), and the app matches neither" in `design/README.md` under "Decided by Ben", with his pick.
