# The lock screen's log-set button (audit row 18, design 1b option D, "5+"): build plan

fix1, 2026-12-03; accepted by the lead 2026-12-03, built from 2026-12-04. No decision from Ben is needed: the button is designed. Live Activity is in scope.

## The design (docs/decisions/2026-12-01-lock-screen/, page "Layout 5+")

- One button on layout 5's card: **"Log set 3 · 245 × 8"**.
  - It logs the next set as planned and starts the rest, without opening the app. Apple asks for Face ID first.
  - The card grows about 45 pt. The Dynamic Island is unchanged.
- The page's three states:
  1. **"Resting, set 2 just logged":** the button already shows set 3. "Tap once set 3 is done, even with the rest still running: it ends the rest early."
  2. **"Rest finished, doing set 3"** (+0:23): "tap, look at the phone for Face ID, and it is logged."
  3. **"After the tap":** Rest 2:00 counting, "Back Squat 245 lb × 8 · set 4", and the button now "Log set 4 · 245 × 8". "Set 3 is logged as planned and set 4's rest starts. Anything other than the plan, you change in the app."
- Ben, 2026-12-01: "designed and deferred", built without it then. It matters because he doesn't always log after each set, and the card moves on only when a set is logged.

## What exists (main 66a9fe2f)

- **The card is display-only.**
  - `WorkoutActivity` (`Screens/LockScreen/`, the only ActivityKit folder) has `ContentState = WorkoutGlance`.
  - The widget extension (`Widgets/ApexWidgets.swift`, the only WidgetKit file) draws `WorkoutCardView(glance:)`. It opens no database (decision 1).
- **The glance:** `WorkoutGlance.Current` has the exercise's name, the set number, the set count, words, big and dots.
  - It has **no exercise id**, so nothing on the card can say which set to log yet.
- **The app keeps the activity current.**
  - `WorkoutModel.follow()` sends each read's glance through `PresenceGroup` → `LiveActivityPresence` (a `PlugQueue`).
  - Every write rings the store's bell, and the app reads again (`AppModel.refresh`), so a set logged anywhere moves the card.
- **Logging a set in the app:** `LiveWorkoutModel.log(_:set:)`.
  - It guards with `workout.canLog`, writes `storage.logSet(values: row.values, at: now(), in: zone())`, plays the haptic and hands on.
  - The rest is not stored separately; it runs from the logged set's time (`LiveWorkout.latestRest`). So logging the set starts its rest, and ends any rest still running, as the design says.
  - Clocked sets (`entry.isClocked`) go through `tickTimed` instead (a timer), and a set that can't be logged yet opens the editor.
- **Imports:** Screens may not import Store (`gateways.txt`: Store is the app, TestSupport and Tests only). So the intent reaches the store through ScreenModels, never directly.

## What the button logs

- **The next set of the exercise the card shows, at its planned values** (the row's values as the app shows them, which already include his earlier edits to that set): exactly what a tap of the set's tick in the app logs, through the same `log(_:set:)`. One rule, never a second.
- **It logs nothing, silently, when the set the button named is no longer the one to log.** The app logged it meanwhile, the workout ended, it was swapped or skipped, or `canLog` refuses. The intent carries `(exerciseID, set number)`, so a stale tap can never log the set after it.
- **Shown only when that set can be logged by a plain tick.**
  - A clocked set (a timer) or a set the app would open the editor for has no button. The card is then exactly today's card.
  - A round of a circuit: hidden too, by default (NEEDS BEN, see below).
- **After the exercise's last set:** the app holds the card open for the RPE row or the progression prompt (`handOn`). From the lock screen there is no RPE: the set is logged, the RPE is left unrated, and the rating is asked when he next opens the exercise in the app, as for any unrated set today. NEEDS BEN, default taken.
- **What the activity shows after:** nothing new to build. The write rings the bell, and `follow()` sends the next glance.
  - Rest 2:00 counting from the tap; "set 4"; the button "Log set 4 · 245 × 8".
  - Or the next exercise's first set.
  - Or no button and today's card when nothing plain is left.

## The gateway

- **AppIntents is a new framework.** It reaches outside the app (the system runs the intent), so it is imported in one place only:
  - `Screens/LockScreen/`, beside ActivityKit, since the card's button needs the intent type in both the app and the extension.
  - New row: `AppIntents Packages/ApexKit/Sources/Screens/LockScreen/`.
- **`LogSetIntent: LiveActivityIntent`:**
  - parameters: `exerciseID: String` and `set: Int`;
  - `authenticationPolicy = .requiresAuthentication` (Face ID first, as the design says);
  - its `perform()` calls one ScreenModels seam and nothing else.
  - Apple runs a `LiveActivityIntent` in the app's process, launching it in the background if needed. The extension still opens no database.
- **The seam: `CardActions`** (ScreenModels), a main-actor holder the app sets at launch:
  - `logSet(exerciseID:number:) async`, answered by `WorkoutModel.logFromCard(exerciseID:number:)`;
  - with no handler (the app's model not made yet, or a UI test), the tap does nothing and logs it.
  - The app sets it in `ApexApp.init`, which also runs on a background launch for an intent. The phone must prove that (see Phone-only).
- **Test seam:** this keeps ActivityKit, AppIntents and the widget out of every Mac test. The rule is all in `WorkoutModel` / `LiveWorkoutModel`.

## Changes, by layer

### Training and ScreenModels (Mac tests first)

- `WorkoutGlance.Current` gains:
  - `exerciseID: String`;
  - `canLogFromCard: Bool`: not clocked, `canLog` true, and not a circuit round, by default;
  - `button: String`: "Log set 3 · 245 × 8", the design's words, made from the same values as `words`.
  - It's Codable, so the activity's content state changes shape; that's fine, since an activity never outlives an update of the app that started it… except across an app update mid-workout. See Risks.
- `WorkoutModel.logFromCard(exerciseID:number:)` reads first (the app may have been in the background), then calls `live?.log(exerciseID, set: number)` only if `(exerciseID, number)` is still the glance's next set. The existing guards do the rest.
- **Tests:**
  - **the glance:**
    - the button's words in lb and in kg;
    - hidden for a clocked set, for a set the editor would open, and for a circuit round;
    - the id is the exercise shown;
  - **logging from the card:**
    - the named set is logged with its planned values and the rest restarts from the tap (`latestRest.endsAt` = now + rest);
    - a stale tap (already logged, another set next, no live workout, workout ended) logs nothing;
    - a tap mid-rest ends that rest;
    - the last set leaves RPE unrated and the card moves to the next exercise;
    - a superset member hands on as in the app;
    - a failed write is logged and changes nothing (no alert: there is no screen);
  - `CardActions` with no handler does nothing.

### Screens

- `WorkoutCardView` draws the button under the exercise line when `canLogFromCard`, as `Button(intent: LogSetIntent(...))`.
  - The page's look: full-width, the card's tint, 15/600, about 45 pt.
  - The mock wins over the system button's own look (RULES, "The mock wins").
- The island is unchanged.

### App and Widgets

- The app sets `CardActions` to `app.workout.logFromCard`.
- The intent type is listed in the app's App Intents metadata (`AppShortcutsProvider` is not needed). The widget needs nothing beyond drawing the view.

## Pictures

`LockScreenPictureTests` gains three states from the page:
- `lockScreen.logResting`: set 2 logged, rest 1:42, the button for set 3;
- `lockScreen.logRestOver`: +0:23, the button for set 3;
- `lockScreen.logAfter`: rest 2:00, set 4, the button for set 4.

Plus `lockScreen.logClocked`: a clocked next set, with no button.

The existing lock-screen references should not move: the button is absent in them, since no state there is a plain set. If one is a plain set, it gains the button, and that change is named in the re-record commit.

## Mac-tested vs phone-only

- **Mac:**
  - every rule of what is logged and when nothing is;
  - the glance's words and visibility;
  - the card's pictures;
  - the seam with no handler.
- **Phone only:**
  - the Face ID prompt before the tap acts;
  - the intent running with APEX in the background and with APEX killed (a background launch sets `CardActions` in time);
  - the card updating after the tap, and how fast;
  - the rest-over banner moved to the new rest;
  - a tap on a stale card;
  - the Dynamic Island's expanded view.
- Not in a journey: XCUITest can't tap a Live Activity.

## PRs

1. **The rule:**
   - the glance fields, `WorkoutModel.logFromCard` and the `CardActions` seam;
   - Mac tests, and no change on screen.
   - About 250 lines.
2. **The button:**
   - the gateways row, `LogSetIntent`, the card's button, the app wiring;
   - the four pictures and the phone checks.
   - About 200 lines.
   - `make device` and a real tap are part of its definition of done; the report lists what the phone showed.

## NEEDS BEN (defaults taken)

1. The last set of an exercise, logged from the card, leaves its RPE unrated; it is asked in the app later.
2. No button for clocked sets, for sets the app opens the editor for, and for circuit rounds.
3. A failed log from the card shows the app's usual alert ("Could not log the set") the next time the app is opened; the card doesn't move.
4. Nothing is logged from the card while Edit sets is open in the app.

## Risks

- **A Codable change to the activity's state across an app update mid-workout:** iOS ends the old activity when the app updates, and the app starts a fresh one at the next read (`PlugQueue`'s first change after launch always goes). Accepted.
- **Background launch:** if `ApexApp.init` proves too late for an intent on a cold launch, the seam moves to an `AppDependencyManager` dependency registered at launch. That's a phone finding; PR 2 doesn't merge without it.

## As built (PR 1, `feat/ios-lock-screen-log-set`)

What changed from the plan above while building:

- **No `CardActions` seam in PR 1, and no read first.**
  - `LiveWorkoutModel.logFromCard(_:set:)` is the whole rule. The intent in PR 2 reaches it as `app.workout.live`.
  - How the intent finds the app's model (Apple's `AppDependencyManager`, or a seam of ours) is PR 2's choice, made where it is used.
  - No read before the tap: the app's model is kept current by the bell. An app launched for the intent reads as it starts.
- **One field, not two:** `logButton: String?` (nil means no button) in place of `canLogFromCard` and `button`, beside `exerciseID`.
- **A tap carries the button's words too** (`logFromCard(_:set:button:)`), from the second agent's review.
  - Edit sets closes up the numbers when a set goes, and the set editor changes a set's numbers. So a card drawn as "Log set 3 · 245 × 8" could otherwise log a different set 3.
  - The words must match, or nothing is logged.
  - A change of the Weight setting since the card was drawn refuses the tap too. That is the safe side.
- `logFromCard` is `package`: the intent in `Screens/LockScreen` calls it. PR 2 widens it only if the app target must.
- **Which sets get the button:** a set of reps or of meters (`takesReps || takesMeters`) that `canLog` allows.
  - So every timed set is excluded, clocked or not (the Easy Run too), along with circuit rounds (`.round`) and sets with no weight yet.
- **The set count comes from the live rows**, the same `entry.rows` the card's "Set 3 of 4" uses. So Edit sets (bc2aa861) moves the button with it (`theButtonFollowsTheSetsAsEdited`).
- **Refused while Edit sets is open** (`isEditingSets`): the card isn't told when the edit view opens, so the button still shows, and a tap logs nothing.
- **A failed write:** `log`'s usual `write`, so `failure` is set and the alert shows when the app is next opened. It is not tested again here, since `log`'s failure path is covered by the live workout's own tests.
- `SampleGlance` carries the page's words, "Log set 3 · 245 × 8". PR 1 draws nothing new, so no picture changes until PR 2.

## As built (PR 2, `feat/ios-lock-screen-log-set-button`)

- **No `CardActions` seam:** the intent reaches the model through Apple's `AppDependencyManager` (`@Dependency`), the way Apple documents for an intent run on a cold launch. `ApexIntents.answer(with:)` (`App/ApexIntents.swift`: the package lint forbids `.shared`) registers it in `ApexApp.init`, in both branches: with the app, or nil when the database failed (a tap then logs nothing, where an unregistered dependency would trap). No singleton of ours.
- **The gateway:** `LogSetIntent.swift` in `Screens/LockScreen/` is the intent and what a tap reaches (`LogSetTarget`). Apple's build reads intents from a package only through an `AppIntentsPackage` list in each target, so `App/ApexIntents.swift` (the list and the registration) and `Widgets/ApexWidgets.swift` (the list) name AppIntents too; the gateways row lists those two files and the folder.
- **The intent:** `LiveActivityIntent`, `.requiresAuthentication`, `isDiscoverable = false`; parameters exerciseID, set and the button's words. `perform()` may run twice for one tap: the second finds the words changed and logs nothing.
- **The button:** the page's values, two new tokens (`card-log-fill` #EDEEF014, `card-log-padding` 9), `Tokens.Typography.button` (15/700), a capsule the card's width, 12 under the exercise row (the card's own row gap).
- **Pictures:** two new faces, not four. `card.resting` and `card.restOver` already are the page's "Resting, set 2 just logged" and "Rest finished, doing set 3", and now carry the button (re-recorded with `card.set`). New: `card.afterTheTap` (rest 2:00, set 4, "Log set 4 · 245 × 8") and `card.timed` (Copenhagen Plank 0:30, no button). The page's "245 lb × 8 · set 4" is not the card's words; the card keeps its own "245 lb × 8", the set shown by its dots.

- **The tap waits for the card** (the second agent's review): a background launch for the tap may be suspended once the intent returns, and the card and banner are changed through `PlugQueue` tasks. So `WorkoutModel.logFromCard` logs, then awaits `presence.settled()` (new on `WorkoutPresence`, through `PresenceGroup`, `RestTimerSwitch`, `NoticePresence` and `LiveActivityPresence`), and the intent awaits that. Test: `theTapReturnsOnceTheCardHasTheNextSet` (fails without the wait). An `Activity.request` from the background is refused: only an update of the card already showing can happen there, which is the case for a tap.
- Not taken: `nonisolated` on `LogSetIntent` (its `@Parameter` properties refuse it under default main-actor isolation; it compiles and its metadata is extracted as is).

## Hand-off

- 2026-12-04 ~01:00: PR 1 written: glance fields, `logFromCard`, `LockScreenLogSetTests`, area file.
- 2026-12-04 ~02:20: the second agent's review taken (the tap's words, `package`, two tests, docs). 15 tests; make fast (2442 passed), lint, unused and build green. Next: merge main, push, PR, gate. Then PR 2: the gateway row, `LogSetIntent`, the card's button, the pictures, the phone.
- 2026-12-04 ~04:50: PR 1 merged as #327. PR 2 written on feat/ios-lock-screen-log-set-button from origin/main 61d07ac3 (intent, registration, button, tokens, two faces, gateway row, docs); not built yet: rev1's gate lock (#335) from 04:51. Next: xcodegen, make fast/build/lint/unused, record the lock-screen pictures, review, PR, gate, merge, device, phone checks.
- 2026-12-04 ~05:40: PR 2 committed (f68af1b7 code, 032169e9 pictures), PR #336 open. make fast 2177 passed, build, lint, unused green; intent in both targets' App Intents metadata. Second review running. Next: take the review, CI, gate under the lock, merge, make device from origin/main, phone checks, report.
- 2026-12-04 ~05:55: review taken (the tap waits for the card to settle; comments). make fast 2178 passed, build, lint, unused green. Next: push, CI, gate under the lock, merge, make device from origin/main, phone checks, report.
