# The live workout: what Ben decides before it is built

Written 2026-11-30 by worker `seg5`, for the lead to turn into a page for Ben. Research only: no product code, no package and no setting changed with it.

Segment 5 (the live workout: logging) is next on the roadmap. It cannot start until the choices below are made, because each one is either a technology the rest of the app would be built on, or a part of the data that changes what Ben does in the gym.

How to read it. Every decision stands alone: the question, the options with what Ben would see and what each costs, a recommendation, what is already settled so he is not asked twice, and where the facts come from. A sentence marked **Not confirmed** is one that current documentation did not settle and a phone must.

Twelve decisions. The first four are technology. The next six are the data model. The last two were found while reading and segment 5 cannot be built well without them.

| # | Decision | Recommended |
|---|---|---|
| 1a | What the lock screen card shows | The whole workout, with the rest countdown in the main place while a rest runs |
| 1b | Buttons on the card | None in the first build: a tap opens the workout |
| 1c | When a rest ends with the phone locked | A buzz and a banner (a local notification), judged on the phone against "nothing" |
| 2 | Haptics | Apple's own through SwiftUI; one pass in the device lab before segment 5 is built |
| 3 | How a screen learns that data changed | The store announces a change, and screens on show read again |
| 4 | What survives a closed app or a dead phone | Everything, written as it happens; an old unfinished workout asks what to do |
| 5 | An accessory's first weight | Empty the first time, as designed |
| 6 | What a logged set is | One row and one tick a set, for all three odd shapes |
| 7 | Distances and times | A planned number and a tick now; his mock for the distance column after |
| 8 | The conditioning finisher | A post-workout protocol with one optional tick |
| 9 | Which day a workout counts for | The two meanings as locked; the day is the day it started, where he was |
| 10 | Units and steps | Pounds only; any weight may be logged; the wheel steps by the exercise's own step |
| 11 | How long a rest is | Lengths by kind of exercise, with Ben's numbers |
| 12 | Main lifts with no est. 1RM | The est. 1RM entry comes before, or with, segment 5 |

## Ben's answers (2026-12-01)

Given on the decisions page, in his words where quoted. They win over the recommendations below.

| # | Answer |
|---|---|
| 1a | **Not decided.** "I think we need to see some other options of what this live activity will look like. Like the state of when you're at rest, when you're in the middle of an exercise, when the rest is finished. I'm leaning towards A, but just a different combination and different stuff. Like a different way to show the content, maybe the exercises, the main header and stuff like that." The lead draws more options. |
| 1b | **A. None.** A tap opens the workout. |
| 1c | **Not decided; a variation of B.** "I don't want to be like rest over. Might want to say time for the next set or some other options. Rest over might be good. It might be the best still. But I'd like to see other options for this." The lead draws wordings. |
| 2 | **A. One device-lab pass first.** |
| 3 | **B, by his own description** (he picked no option, and described B): "So you're talking about a push method instead of a pull method. We're just going to send a notification. Anyone who cares is going to subscribe to the notification and will update itself. Correct? I think that makes sense." The lead confirmed that is B. |
| 4 | **B. Write each thing as it happens.** "This is pretty critical ... we should not lose the workout. Ideally, not anything. The time should be up to date and everything." He did not answer the two smaller choices (where the app opens; an old unfinished workout): their recommendations are the defaults, not yet confirmed. |
| 5 | **A. Empty the first time**, and also: a way to enter a starting weight, perhaps on the exercise's page or once at first launch; and his weights brought over from the old app ("this is only gonna need to happen for me once, so I would also ideally like to port over my weights somehow"). |
| 6a | **B. Reps 3, "then 1 box jump" in the target line**, and the program itself corrected to match: "We don't need to have this misalignment. We can just correct the program." |
| 6b | **A. One row a round, a tick and no number.** |
| 6c | **A. One tick for both sides.** For the Copenhagen Plank he suggested, not decided, one timed set of a minute, switching sides at 30 seconds ("we'll have to think about that one"): "We can maybe just do a minute and then I know that at 30 seconds I switch." |
| 7 | **Not decided.** Ben believes a distance mock exists. The export has none in today's style (distance appears only as "3 × 40 m" in a session's list; carries are timed); the earlier round's distance column and interval wheels are described in `logging-decisions.md` and `workout-notes.md` says they "have not been redrawn in today's style". Waiting on him to check Claude Design. |
| 9 | **A. The day it started, where he was.** The two meanings stay as locked. |
| 10 | **Not picked as an option.** He asked: "We have the ability to type in an exact weight, right? Like in addition to the wheel ... If so, I think we should do only multiples of 2.5. We should keep the weight that we programmed, like 63 or whatever. And with the ability to type in a specific weight as well." The design does let a weight be typed (`design/export/APEX README.md`, "Workout session, set editor": "123 swaps the wheels for two fields over the system number pad"), and the lead told him so. The lead's reading, for him to correct: the wheel moves on a 2.5 lb grid (replacing the recommended "exercise's own step, counted from the number there"), typing takes any weight, and a weight off the grid (63) is kept as it is. The unit was not discussed: pounds, as recommended, is the default. |
| 11 | **B, with the proposed numbers:** main lift 3:00 · accessory 2:00 · after a superset's round 1:00 · anything else 1:00. |
| 12 | **B, with a question.** He was unsure what was asked, then said: "We either do this on startup ... or when you start a program and there's a main lift that is not filled in, or to be honest, we can just backfill. Again, this app right now is just for me." His est. 1RMs, like his weights (5), may be brought over once from the old app; how goes to him as options first. |

---

## Technology

### 1. The rest timer on the lock screen: a Live Activity

**What a Live Activity is, in plain words.** A small card the app hands to the phone. The phone shows it on the lock screen and, on his iPhone 16 Pro, in the Dynamic Island (the black pill round the camera). The app is asleep while the phone is locked, so it cannot redraw the card each second. The phone can count a clock down by itself, as long as the app told it the moment the rest ends. So everything the card shows is decided at the moment Ben last tapped something in the app, which is the moment a set is logged and the rest starts. That is enough for a rest timer, and it needs no server.

**What works with no server, and what does not.**

| Works | Why |
|---|---|
| The countdown ticking on the lock screen and in the Dynamic Island | The phone draws a clock that runs between two moments by itself |
| The workout's own clock ("42:10") counting up | Same |
| The exercise and the next set ("Back Squat · Set 3 of 4 · 245 lb × 8") | Known when the set was logged; nothing changes while the phone is locked |
| A button on the card (if he wants one: 1b) | The tap wakes the app for a moment in the background to do the work |
| A buzz when the rest ends (1c) | A notification the app schedules, at the moment the set is logged, for the moment the rest ends. The phone delivers it whether the app is awake or not |

| Does not work | Why |
|---|---|
| The card changing by itself at a later moment the app chooses | The app is asleep. Only a server (push) can wake a card then, and there is no server for this |
| The card playing its own sound at zero | A card's alert sound comes only with an update from the app or a server |

One thing in between: the card can be told a moment after which its content counts as out of date, and it can draw itself differently from then on ("Rest over"). Apple says the card's state changes at that moment. **Not confirmed:** that the phone redraws the card at that moment with the app asleep. If it does not, the countdown simply stops at 0:00.

**How long it may live.** Apple: "A Live Activity can be active for up to eight hours unless its app or a person ends it before this limit." After that it leaves the Dynamic Island and stays on the lock screen up to four more hours. The app ends it the moment the workout is finished or discarded (Apple: "Always end a Live Activity immediately when the task or event ends"). A workout he walks away from keeps its card until he comes back or eight hours pass: the app cannot end it while asleep.

**What it needs in the project.**

- A second small target, a *widget extension*: the mini-program the phone runs to draw the card. It has its own bundle id (under `com.cadre.apex`) and is signed automatically, as the app is.
- One line in the app's settings (`NSSupportsLiveActivities`).
- No app group and no shared database. The card reads nothing: the app hands it all it shows (the limit is 4 KB, far more than a rest timer needs). The database library's own guide warns against two programs opening one database ("Always consider sharing plain files, or any other inter-process communication technique, before sharing an SQLite database"), so the extension never opens `apex.sqlite`.
- No entitlement that Apple's page names for a card the app updates itself (the push capability is for server updates). **Not confirmed** until the first build is signed and run on the phone.
- For 1c's buzz: one permission prompt, once ("APEX would like to send you notifications").
- The card's look needs the design tokens and the wordmark's font inside the extension. Today both are generated into `Screens`. The worker's plan says how the extension reaches them; if that needs a second place where SwiftUI may be imported, it is a change to a lint rule and waits for Ben's yes (`AGENTS.md`, "Hard rules").

**Its gateway.** By the hard rule, the rest of the app never names Apple's Live Activity framework. Picture the socket and the plugs again. The socket is a small protocol of ours that says, in the app's own words, "this is what the workout looks like right now" (the session, the exercise, the next set, the moment the rest ends) and "the workout is over". The workout's model talks only to the socket. One plug is the Live Activity: a single iOS-only folder that imports `ActivityKit` and `WidgetKit`, plus the extension's few lines that start it. In tests another plug simply remembers what it was told, so the rules ("a logged set starts the rest on the card", "skipping it clears it") are proved on the Mac. If Apple replaces Live Activities, or an Apple Watch app is added one day, only a plug changes. `ActivityKit` does not exist on the Mac at all (the SDK marks it unavailable), which is one more reason the model must not touch it. `scripts/gateways.txt` already lists both frameworks as "known to be coming" and gets their one place; a button (1b) adds `AppIntents`, the buzz (1c) adds `UserNotifications`, each with its own line.

**What the design export draws for it: nothing.** Every page of `design/export` was searched for the lock screen, a Live Activity and the Dynamic Island. There is no drawing. There are three written mentions, all saying it is wanted and not designed. So the whole card is for his mock (the list is at the end).

#### 1a. What the card shows, and when it is there

*The question:* when he locks the phone between sets of Back Squat, what is on the lock screen, and is anything there when no rest is running?

| Option | What he sees | Costs | Rules out |
|---|---|---|---|
| **A. The whole workout** | The card is there from Start Workout to Finish. Always: the session's name, the exercise he is on, the next set, the workout's clock. While a rest runs, the countdown takes the main place. A tap opens the workout | The most to draw in his mock (three or four states) | Nothing |
| B. Rest only | The card appears when a rest starts and goes when it ends or the next set is logged. Between rests the lock screen is empty | Appearing and going twenty times a workout is busy, and Apple asks that a card be for something "with a defined beginning and end" | A workout presence on the lock screen |
| C. The countdown alone | "Rest 1:42" and nothing else, from Start to Finish | The least to draw | Seeing what is next without unlocking |

*Recommended: A.* The earlier round asked for "a live workout-in-progress event", and the next set costs nothing to show because it is known the moment the rest starts. One glance at a locked phone then answers both "how long" and "what next".

*The Dynamic Island's three forms* (his phone has it; all three are his to draw): **compact**, two small places either side of the camera while he is in another app (say the mark on the left, the countdown on the right); **minimal**, one tiny place when another app has a card too (the countdown, or a ring); **expanded**, the larger card when he presses and holds (what the lock screen shows, smaller).

#### 1b. Buttons on the card

*The question:* should the card do anything besides open the workout?

| Option | What he does | Costs | Rules out |
|---|---|---|---|
| **A. None** | Taps the card, the app opens on the workout | Nothing | Nothing: a button can be added later without changing the rest |
| B. Skip rest | One button that clears the countdown | A third framework (`AppIntents`) behind the gateway. On a locked phone the system asks for Face ID before it acts | Nothing |
| C. Skip and +30 s | Two buttons | As B. Apple: "prefer limiting it to a single element to help people avoid accidentally tapping the wrong control" | Nothing |
| D. Log the next set as planned | One tap on the lock screen logs set 3 without opening the app | As B, and the app writes to the database while in the background. A tap in a pocket logs a set | Nothing |

*Recommended: A for the first build.* In the app a rest is "information, not a gate": he can log straight through it, so skipping it buys little, and +30 s is not in the in-app design either. D is the one worth coming back to once the plain card has been lived with.

**Not confirmed:** how Face ID feels for a lock-screen button at the gym. Apple's page says the system "doesn't perform actions unless a person authenticates and unlocks their device".

#### 1c. When a rest ends and the phone is locked

*The question:* two minutes after his set, phone face down on the bench: does anything tell him?

| Option | What he feels | Costs | Rules out |
|---|---|---|---|
| A. Nothing | The countdown reaches 0:00 and waits. He looks when he looks | Nothing. It is the in-app rule today ("When it reaches zero nothing happens by itself") | Nothing |
| **B. A buzz and a banner** | The phone buzzes once (and sounds, unless it is on silent) with "Rest over · Back Squat · Set 3 of 4". Cleared if he skips the rest or logs early. It follows his notification settings and his Focus | One permission prompt, once. A second framework (`UserNotifications`) behind its own gateway. In a Focus that silences APEX he gets nothing unless the notification is marked time-sensitive | Nothing |
| C. A real timer alarm | It rings like the Clock app's timer, through silent mode and Focus, and shows the system's alert with a Stop button | Apple's `AlarmKit`, with its own permission. The alert is Apple's design, not ours. Twenty alarms a workout, each needing Stop, in a gym | Our own look at the moment it fires. The earlier round asked for "not an Apple timer" |

*Recommended: B, judged on the phone against A* (a device-lab trial, as the haptics are; there is no Settings screen to hold a switch). The reason for a lock-screen timer is that he is not looking at the phone, so a silent zero does little. It is the same question as the in-app haptic at zero, which he parked for the phone (decision 2), so he should feel both on the same day and may well pick "nothing" for one of them.

**Not confirmed:** whether marking the notification time-sensitive needs a capability on the developer account. Apple's two pages read do not say; a Time Sensitive Notifications capability is believed to exist and likely applies.

**Settled already.**

- "**The live workout's Live Activity is in scope.** "This should be a live activity."" (`2026-11-29-tech-stack-decisions.md`)
- "when the phone locks or the app backgrounds, the rest countdown should keep ticking on the lock screen / home screen as a live workout-in-progress event — not an Apple timer — tappable to jump back into the session. Needed because a 2:00 rest outlives the default screen-sleep." (`logging-decisions.md`, platform notes)
- "Rest starts when a set is logged. It is the program's rest for that exercise, or the exercise's default. Tapping the countdown skips it. When it reaches zero nothing happens by itself." (`workout-notes.md`)
- "When the open card is scrolled out of view the countdown is simply not on screen ... Nothing follows you down the page." and 25b: "The lock screen live activity covers the case where the phone is away" (`workout-notes.md`, `logging-decisions.md`)
- "The rest countdown on the lock screen while the phone is locked or the app is in the background. ... Not designed." (`workout-notes.md`, "Still open")
- "Everything outside the app is reached through a gateway ... The gateway is built with the first use, not later." (`AGENTS.md`, "Hard rules")

**Sources.** Apple, *Displaying live data with Live Activities* (eight hours and four more; the foreground to start; "You can update or end a Live Activity from your app while it runs in the background"; 4 KB; the widget extension; the Info.plist key; the alert; the stale date); *ActivityContent.staleDate*; *Adding interactivity to widgets and Live Activities* and *LiveActivityIntent* (a button's work runs "in the app's process"); *Displaying dynamic dates* (a clock that keeps updating without the app); *Scheduling a notification locally from your app* ("If the delivery of the notification occurs when your app isn't running or in the background, the system interacts with the user for you", and how one is cancelled); *UNNotificationInterruptionLevel*; *AlarmKit* and *Scheduling an alarm with AlarmKit* ("It overrides both a device's focus and silent mode, if necessary"); the Human Interface Guidelines, *Live Activities*. All read on 2026-11-30 through sosumi.ai's copy of developer.apple.com. The `ActivityKit` and SwiftUI interfaces of the iOS 27.2 SDK inside Xcode 27.2 (the start, update and end calls, `staleDate`, the timer text, "unavailable" on macOS). Axiom's `live-activities`, `live-activities-ref` and `alarmkit-ref`. Apple's *SwiftUI-AlarmKit-Integration* guide bundled with Xcode. GRDB 7.12.0's *Sharing a Database* guide.

**Also not confirmed.** That the self-running clock behaves in a Live Activity exactly as in a widget: Apple's page speaks of widgets, and Apple's own alarm sample draws one inside a Live Activity, so it is expected. Whether the card survives the phone restarting (after a dead battery): assumed not, so the app starts it again when the workout is reopened. What Apple's limit on the number of cards at once is (no number is published; a workout needs one). Nothing of this can be judged on the simulator: the card, the island's three forms and the buzz all go on the phone's list.

---

### 2. Haptics during the workout

*The question:* which moments of a workout tap his hand, and with which tap? For example: he ticks set 2 of Barbell Row. Does the phone answer with a light tap, the small tick a picker makes, or nothing?

**What the design names.** Locked for the whole app (2026-11-09): success for finishing a workout and for a new PR; selection for ticking a protocol. Everything else in the workout is a proposal he parked. Counted, that is nine moments:

| # | Moment | The design says | His old app plays |
|---|---|---|---|
| 1 | Finish workout | Success (locked) | Success |
| 2 | A set that is a PR | Success (locked); "whether it replaces or follows the set's own tap is to settle" | Nothing of its own |
| 3 | Ticking a warm-up or post-workout protocol | Selection (locked) | A light tap |
| 4 | Logging a set | Proposed: light impact, or selection | A medium tap |
| 5 | Un-logging a set | Nothing proposed | A light tap |
| 6 | A rest reaching zero, with the app open | Proposed: one firm tap, or nothing | No rest timer exists |
| 7 | Each step of the RPE slider | Proposed: a selection tick, as the check-in slider has | |
| 8 | A timed set: starting, stopping, running out | Proposed, no kind named | |
| 9 | Reorder: picking a row up, dropping it | Proposed, no kind named | A heavy tap on entering reorder |

**The technology, three ways.**

| Option | What it covers | Costs | Rules out |
|---|---|---|---|
| **A. SwiftUI's own** (`sensoryFeedback`) | Every tap in the table: success, warning, error, selection, impacts (light, medium, heavy; rigid, solid, soft; each at any strength from 0 to 1), start and stop. One line on a view, as Change schedule's Save has today | Nothing: no import beyond SwiftUI, so no gateway | A pattern of our own making (a double tap, a rising rumble) |
| B. UIKit's generators | The same system taps as A, and a way to warm the motor up just before a tap | More code for the same feel | Nothing A allows |
| C. Core Haptics | Patterns we compose ourselves, with sound if wanted | A new framework behind its own gateway, and an engine to start and stop | Nothing, but it is weight the nine moments do not need |

*Recommended: A.* Apple's taps carry Apple's meanings ("Use system-provided haptic patterns according to their documented meanings"), which is what the design asks for, and it adds no dependency. Core Haptics only if, on the phone, no system tap suits a moment.

One limit to know: these play for things that happen on the screen in front of him. None of them can buzz a locked phone. That is decision 1c.

**How he picks each one: the device lab, before segment 5 is built.**

| Option | What happens | Costs |
|---|---|---|
| **A. One lab pass first** | A small pull request adds a Haptics exhibit to the device lab: each of the nine moments as the real control (a tick, the slider, ▶ and ■), with two to four taps to switch between, "none" among them. He holds the wordmark on Home, feels them at his desk, says which. The picks go in `design/README.md`, "Decided on the phone", and segment 5 is built with them | A day's work before the segment, and one session of his time |
| B. Build with the proposals, change after | Segment 5 ships with the proposed taps; he judges them in real workouts | Nothing first; each change afterwards is its own small pull request |

*Recommended: A.* It is what he asked for ("right before we start implementing", "do them all at the end", to see "how many haptics we're actually adding into the app"), and the lab exists for exactly this.

**Settled already.**

- "Haptics (app-wide, locked 2026-11-09), Apple's meanings, kept rare: success = saving an edit, saving the check-in, finishing a workout, a new PR · light impact = a set deleted by swipe, Add set, an exercise returning on Undo · selection = ticking a protocol ..." (`APEX README.md`, Motion)
- "**Parked:** every haptic decision for the workout flow, w5 and w6 included. They are decided in one pass on a real phone, right before the build, together with a count of all haptics in the app." (`motion-decisions.md`)
- "Apple's own. Which haptic for which moment is tried in the device lab first" (`roadmap.md`)
- "Use it for anything only a phone can judge: a spring, a timing, a haptic." (`AGENTS.md`, "Device lab")

**Sources.** The SwiftUI interface in the iOS 27.2 SDK (every kind of `SensoryFeedback` listed above, and `sensoryFeedback(_:trigger:)`); Apple, *SensoryFeedback* and *sensoryFeedback(_:trigger:)* (iOS 17 and later); the Human Interface Guidelines, *Playing haptics* (what each tap means; "Avoid overusing haptics"); Apple, *Core Haptics*; Axiom's `haptics`; the old app's `useWorkoutSession.ts`.

**Not confirmed.** Apple's pages do not say whether these taps play with the phone on silent or with System Haptics switched off in Settings (Axiom's reference says that switch must be on). The simulator plays none, so nobody has felt the one haptic the app already has (Save in Change schedule). Whether Reorder's drag plays a tap of the system's own, which would make moment 9 Apple's.

---

### 3. How a screen learns that data changed

*The question, with a picture.* He finishes Monday's workout on the Workout tab. Three other places read the database earlier and are still holding what they read: Home's This week (Monday should turn moss), the Workout tab's own strip (a tick), and the program overview ("1 of 5 done"). How does each find out?

Think of the database as the notice board at the gym, and each screen as someone who copied part of it into a notebook.

**Today:** a screen copies the board when it comes into view, and the app copies everything again when it returns from the background. When one screen changes the board, it tells the others by name ("Home, read again"). That has been enough for six small writes.

| Option | In plain terms | Costs in code | Costs in battery | Rules out |
|---|---|---|---|---|
| A. Read again when shown, and tell the others by hand (as now) | Everyone re-copies the board on walking into the room, and whoever changes it goes and tells the people they can think of | Every new writer must know every reader. Segments 5 to 10 add many writers (a set, a finished workout, an edited session, a swap). One forgotten call is a screen that shows yesterday | None: a read happens only when a screen appears | Nothing, but the wiring grows with every screen |
| **B. The store rings a bell** | When the board changes, a bell rings: "sessions changed". Anyone in the room who cares copies their part again. The writer does not know who is listening | One small piece of our own beside the storage protocols, rung from inside `Store` after every write. Screens keep reading the way they do now: at once, and whole | One read per change for each screen that is listening. Changes come at the speed of a person (a set every minute or two) | Nothing: C can be added behind it later |
| C. The database library's own watching (GRDB's `ValueObservation`) | Each person gives the board's keeper their question once. The keeper hands them a fresh answer whenever the part of the board they asked about changes | Every read gets a second, streaming form in the protocols. By default answers arrive a moment *after* the screen appears, so a screen is no longer whole the instant its model exists: pictures and Mac tests have to be made to wait, or each watch must be started in the library's "immediate" way, on the main thread. The watching itself must be wrapped so GRDB's types do not leak out of `Store` | Re-reads only what changed, and only then. No polling in any option | The simple rule "a model is whole the moment it exists", unless care is taken everywhere |

*Recommended: B.* It removes the hand-wiring that would otherwise grow with every screen, and keeps what the tests and pictures rest on: a read that is whole, immediate, and either a value or a shown failure. The bell is ours, so the database library stays swappable behind its gateway; inside `Store` it can be rung by the library's own notice of a finished write, so no write can forget to ring it.

**What History's long lists (segment 8) will need.** Three things, none of which B closes off: reading a page of sessions at a time instead of all of them; a re-read of the page on show when a session is edited (the bell); and, only if a read ever gets slow enough to feel, moving that read off the main thread, which is where C's streaming form would earn its place. That is best decided with History's real queries in hand. Two years of his training is a few hundred sessions and a few tens of thousands of sets, which a database on a phone lists in milliseconds.

**Settled already.**

- "**Reads and writes are synchronous** on one connection: each is a row or two, and a screen's state is whole the moment its model exists, which a picture needs. Before a screen with long lists, how a screen learns that data changed goes to Ben." (`AGENTS.md`, "Data")
- "**A protocol in front, owned by the domain.** A screen's model never names `Store`." (`AGENTS.md`, "Data")
- "**A failure is shown, never passed off as no data**" (`AGENTS.md`, "Data")
- "The app reads again when its scene becomes active" (hand-off note, segment 1b)

**Sources.** GRDB 7.12.0's own documentation, read through Context7: *ValueObservation* (it notifies after a change to what it read; by default "it notifies fresh values on the main thread, asynchronously"; the `.immediate` way "requires that the observation starts from the main thread"; what it cannot see), *DatabaseRegionObservation* (a notice of a write, without values), *Sharing a Database*. Axiom's `grdb`. The code as it is: `Store.swift` (one connection), `HomeModel.refresh()`, `AppModel.refresh()`.

**Not confirmed.** The battery cost is reasoned, not measured: nothing here was run. No timing exists yet for a real History query.

---

### 4. What survives if the app is closed or the phone dies mid-workout

*The question:* he has logged two sets of Back Squat. The phone runs out of battery, or iOS closes the app while he films a set. What is there when he opens APEX again?

His old app's promise is in its own notes: "Never lose workout state — survive app kills, restore to exact position on relaunch." It writes every set the moment it is ticked.

| Option | What he sees on reopening | Costs | Rules out |
|---|---|---|---|
| A. Save at Finish only | Nothing. The workout is gone | The least code | Resuming. iOS closes sleeping apps for memory all the time |
| **B. Write each thing as it happens** | The workout, exactly as he left it: both sets ticked, the clock right (it is counted from the stored start), a rest still counting if it had not run out. He loses at most a number he was in the middle of typing | A handful of small writes instead of one large one. Each is a row and takes milliseconds | Nothing |
| C. B, and also which card was open and how far the page was scrolled | As B, and the page where his thumb left it | More to store and restore | Nothing. But the design's own arrival rule already puts him on "the first unfinished exercise", which is where he was |

*Recommended: B.* It is what he has today and what "state is sacred" means. C buys nothing the design's arrival rule does not already give.

**What "as it happens" means, tied to the tables.** The tables are the worker's first design (`AGENTS.md`: "Tables are designed with the first screen that stores the data"); this is their outline only, so "survives" has a meaning:

| When he | The app writes |
|---|---|
| Taps Start Workout or Do this today | The workout: which session of which week it is, the moment it started and the time zone he was in. Not yet finished |
| Ticks a set | That set: its weight and reps (or seconds, or meters), the moment, the zone |
| Un-ticks a set | That set is taken back |
| Lets go of the RPE slider, saves a note, swaps, adds, reorders, ticks a protocol | That fact, at once |
| Taps Finish workout | The moment it finished. From here it is a finished workout |
| Confirms Discard workout | Everything of this workout is removed ("Nothing you logged in it will be saved") |

"Finish workout saves the workout" (the design's words) stays true to him: until Finish the workout is in progress and appears nowhere as done. One workout can be in progress at a time, held by the database itself, as "one run not ended" is.

**Two smaller choices that come with B.**

*Where the app opens when a workout is in progress.* The old app opens straight on the workout. The design gives Home a Resume card (that is segment 7).

| Option | What he sees | Costs |
|---|---|---|
| **A. On the Workout tab** | The workout, where he left it | Nothing; Home's Resume card can still come with segment 7 |
| B. On Home, as on any launch | Home, and a tap on the Workout tab | One tap every reopen; until segment 7 Home says nothing of the workout |

Recommended: A, as he is used to.

*An unfinished workout found much later* (the next morning). The design does not say. The old app asks after four hours: Resume, Complete As-Is, or Discard.

| Option | What he sees |
|---|---|
| A. Always the workout, however old | The Workout tab is still last night's workout, its clock at 14 hours, until he finishes or discards it |
| **B. Ask, after four hours** | The system's alert: "Resume workout?", with Resume, Finish as it is (it ends at the last set he logged) and Discard |
| C. Finish it by itself | After some hours it is finished at its last logged set, without asking |

Recommended: B, with the old app's four hours. It needs no mock (a system alert), and it is never wrong without his say.

**Settled already.**

- "A moment that is something Ben did (a workout, a set) also stores the IANA time zone it happened in" (`AGENTS.md`, "Data")
- "Leaving the tab and coming back keeps the workout as it was." and "The clock starts when the workout starts, not at the first logged set, so the warm-up counts." (`workout-notes.md`)
- "Finish workout saves the workout. Done on Workout complete saves nothing and only leaves the screen." and "Discard workout asks first, with the standard confirmation, and saves nothing." (`workout-notes.md`)
- "On arrival the first unfinished exercise is open with set 1 ready" (`workout-notes.md`)
- "Home shows its Resume card." (`workout-notes.md`; the card is `home-decisions.md` 10a)

**Sources.** The old app's `useWorkoutSession.ts` (the restore, the four hours, the three answers) and `CLAUDE.md`; `AGENTS.md`, "Data"; the hand-off note's "For segment 5".

**Not confirmed.** Nothing technical: SQLite keeps a written row through a kill or a dead battery, and the store's tests already close and reopen the file. What the lock-screen card does across a kill is under decision 1.

---

## The data model

### 5. Where an accessory's first weight comes from

*The question:* Monday of week 1 in the new app. Weighted Pull-up, 3 × 8. What is in the weight column before he touches it?

What exists: the design says his own last session's weight, and empty the first time. His old program definitions state a starting weight for 21 of Pillars' 37 exercises that are not main lifts (the rest are bodyweight, timed or distance work, plus Hammer Row and Standing Calf Raises). Those numbers are his and stay out of code. His old app's records hold what he last lifted on everything; bringing them over is segment 11. The old app fills a weight from his last session and, with none, from the definition's starting weight.

| Option | What he types on day one | Costs | Rules out |
|---|---|---|---|
| **A. Empty the first time** (the design) | The first time he meets each weighted exercise: taps the empty weight, sets the wheel, ticks set 1; sets 2 and 3 take it. Sunday 4, Monday 5, Wednesday 6, Thursday 4, Friday 4 weighted rows, of which 22 are different exercises (Farmer's Carry is on Sunday and Wednesday): 22 numbers across week 1, then never again | Nothing: it is designed and has no new rule | Nothing |
| B. He enters starting weights once, at Start program | Nothing in the gym. A list of his 22 exercises at his desk, before day one | A new step with a new screen: his mock, beside the est. 1RM step he already means to draw (decision 12) | Nothing |
| C. Bring the old app's last weights over first | Nothing: every weight is what he last lifted, as today | Segment 11 pulled forward, against tables that would be one day old. Old ids differ from new ones (`lat_pulldown`, `lat-pulldown`), so it is real work, and the roadmap put it after Session detail so the tables would have stopped moving | A settled order of segments |
| D. Starting weights written into the program in code | Nothing | It breaks a rule he set: "What Ben states about himself is data, never code" | That rule |

*Recommended: A.* It costs him about a minute a session in week 1 only, and it is the only option that needs neither a new screen nor a segment out of order. If typing in the gym bothers him, B is the right home for it and joins the est. 1RM mock: the design itself expected that ("onboarding takes starting maxes").

Under every option the first weight for a **main lift** is another matter: it is worked out from his est. 1RM, which the app cannot be given yet. That is decision 12.

**Settled already.**

- "The first time an exercise is ever done there is no weight to fill in: the weight is empty, set 1 can't be ticked until a weight is entered, and the later sets take that weight once set 1 is logged." (`workout-notes.md`)
- "No estimated or derived weights anywhere" (`logging-decisions.md`, Prescription after a swap)
- "Expected to be rare: onboarding takes starting maxes and the program builder should require a weight wherever one is needed, so this is the safety net ... rather than the state new users land in" (`logging-decisions.md`, 25e)
- "His definitions also state a starting weight for an exercise and a 1RM: those are his numbers and are not in code." (`AGENTS.md`, "Data")
- "I do not want this design to be affected by the old database information. We will worry about backfilling all that old data later." (Ben, `2026-11-29-tech-stack-decisions.md`)

**Sources.** `apex-rn/src/data/functional-athlete-pillars.json` (counted by script: 23 weighted rows that are not main lifts in a week, 22 different exercises; 21 of the 37 rows that are not main lifts state a starting weight), `apex-rn/src/utils/progression.ts` (the old order), `PillarsSessions.swift`.

---

### 6. What a logged set is, for the shapes that are not "3 × 8"

*The question:* a normal set is one row, one tick: 3 × 8 at 160 lb is three rows. Three of his exercises do not fit, and today their rows read "4 × 1" and "3 × 1". What is a row, and what does he tap?

**A superset is already settled** and needs nothing from him: one member is open at a time, each member logs its own set, and the set number is the round. Sunday's four-part circuit (SkiErg 250 m, Farmer's Carry 60 m, 10 KB swings, an 80 m sprint) is four ticks a round. What its distance rows look like is decision 7.

#### 6a. A combination: Trap Bar Squat to Box Jump

His definition: 4 sets, "3 trap bar squats + 1 box jump per set", from 225 lb.

| Option | The card | Taps | Costs | Rules out |
|---|---|---|---|---|
| A. One row a set, reps "1" | "4 × 1 · 225 lb", with "3 squats + 1 jump" as a line of words | 4 | The "1" means "one combination" and reads as one rep. A rep record "225 lb × 1" would be recorded that means nothing | Honest rep numbers for it |
| **B. One row a set, reps 3** | "4 × 3 · 225 lb", with "then 1 box jump" in the target line | 4 | The program's code says 3 where his definition says 1: a change to how his program is written down, for his yes | A record of the jump (it is in the name) |
| C. Two exercises joined, like a superset | Trap Bar Squat 4 × 3 at 225 lb, then Box Jump 4 × 1 | 8 | Twice the taps for one movement | "Trap Bar Squat to Box Jump" as one exercise in History |

*Recommended: B.* The loaded part is three reps at 225 lb, so the row says what he lifted and its history means something. It stays one tick a set. B makes the app's copy of his program differ from his definition file on purpose (reps 3 where the file says 1), so the script that compares the two every week gets one written exception.

#### 6b. A circuit of his choosing: Core Circuit

His definition: 3 rounds of "2-3 exercises", picked on the day. In Pillars it is on three days (Sunday, Monday, Wednesday).

| Option | The card | Taps | Costs | Rules out |
|---|---|---|---|---|
| **A. One row a round, a tick and no number** | Rows 1, 2, 3, each with only its tick; "2-3 exercises" in the target line | 3 | A row with no value is not drawn in the design: a small gap (the default is the set number and the tick) | Knowing which core exercises he did |
| B. One tick for the whole thing | A single row, "3 rounds" | 1 | It reads as done or not; a circuit cut short at 2 rounds cannot be told | Rounds |
| C. He names the exercises each time | Add exercise, two or three times, every session | Many | Slow, every day it appears | Nothing |

*Recommended: A.* Three ticks is the least that still records how many rounds he did, and it matches every other card.

#### 6c. Reps or seconds "per side"

His definitions mark eight exercises per side: Bulgarian Split Squat (3 × 8 a side at 63 lb), Hammer Row, Cossack Squat, Step-Out Squat, the Hip IR Lift-off, Landmine Rotation, the One-Foot Lateral Box Jump, and the Copenhagen Plank (30 seconds a side). (Lat Pulldown's "125 per side" is about the machine's weight, not the reps.) Today nothing says so.

| Option | The card | Taps | Costs | Rules out |
|---|---|---|---|---|
| **A. One row a set, both sides in one tick** | "3 × 8 per side · 63 lb". The reps stay 8, never 16. He ticks after both legs | 3 | "Per side" becomes a mark on the exercise in the program | Logging 8 left and 6 right as different numbers |
| B. A row for each side | 1 L, 1 R, 2 L, 2 R ... | 6 | Twice the taps on eight exercises | Nothing |
| C. Say nothing (as now) | "3 × 8 · 63 lb" | 3 | He has to remember which are per side | The app ever knowing |

*Recommended: A.* One tick a set is the rule the whole screen is built on, and "per side" in the target line is the only thing missing.

The Copenhagen Plank is the one hard case under any option: a timed set that has to run twice, once a side. The default until his mock: the set's ▶ runs side one, runs again for side two, and the tick lands after the second. It is on the mock list.

**Settled already.**

- "One member is open at a time. Logging its set for the round closes it and opens the next member ... The set number is the round number." (`workout-notes.md`, Supersets)
- "You can't add a set in a live workout. Sets come from the program." (`workout-notes.md`)
- "Four fixed columns on every kind of exercise: set 30px, load 76px (weight or distance), the value you produce 76px (reps or time), action 44px" (`APEX README.md`)
- "one-tap logging sacred" (`logging-decisions.md`, the charter)
- From the hand-off note: "The rows say "4 × 1" and "3 × 1" today. Notes and per-side marks are not held."

**Sources.** `apex-rn/src/data/functional-athlete-pillars.json` (the notes on each target, read by script), `PillarsSessions.swift`, the Workout Session Demo (searched: it draws no combination, no circuit and no per-side set).

---

### 7. Distances and times

*The question:* Sunday's circuit has a 250 m SkiErg, a 60 m Farmer's Carry with 88 lb kettlebells and an 80 m sprint. Tuesday has a 15 minute Easy Run, a 30 second plank and a 6:30 mobility flow. What does he see and tap for each?

**What the design draws today.**

| Kind | His exercises | Drawn in today's style? |
|---|---|---|
| A set time | Copenhagen Plank 30 s, Hip Mobility Flow 6:30 | Yes, fully: ▶ starts, ■ stops, the clock top right, it logs itself at zero, tap a logged time to correct it |
| A distance alone | SkiErg 250 m, Sprints 80 m | No. The earlier round described a distance column and wheels that snap to real intervals (250, 400, 500, 750, 1000 m). "not redrawn in today's style", and no demo has one |
| A weight and a distance | Farmer's Carry, 88 lb for 60 m | No. The four columns have one place for "weight or distance", and a carry has both |
| A run inside a workout | Easy Run, 15 to 25 minutes | No. The Run tab is still in exploration; he has said a run should be "logged in the session, shown in the Run tab afterwards", with distance, time, pain, type, notes and effort |

| Option | What he sees | Costs | Rules out |
|---|---|---|---|
| **A. A planned number and a tick, now** | A distance row shows its planned meters under a "Meters" heading, and one tap logs it as planned. A carry shows the weight in the load column and the meters in the value column. Tapping a number opens the set editor with the number pad. The run is the timed card: ▶ counts the planned minutes down, ■ logs what he did | Built on parts the design has. The distance wheels with real intervals wait | Nothing: his mock replaces the rows later without touching what was stored |
| B. Build the earlier round's distance design from its words | As A, with the interval wheels, restyled by the worker's own eye | A screen he has not seen, built from a description | Nothing, but it invites a rebuild when his mock differs |
| C. Wait for his mock | Segment 5 logs weights and timed sets only | Sunday, the day his week opens, could not be logged in full | Starting to use the app on a Sunday |

*Recommended: A.* Sunday is the first day of his week and has three distance rows, so they must be loggable from day one; a planned number and a tick is the smallest thing that is true. The run's extra facts (distance, pain, type) wait for the Run tab's design, and nothing stored now gets in their way.

**Settled already.**

- "Units live in the column heading, never in a row. A value derived from others (a pace) goes in the target line, never in a column." (`workout-notes.md`)
- The whole of "Timed sets" in `workout-notes.md`: "Only one set can run at a time ... Only the rest is labelled on the clock. Nothing says "hold", since timed work can be a carry."
- "distance snaps to real intervals (250 / 400 / 500 / 750 / 1000 m) ... Distance defaults to All sets scope" (`logging-decisions.md`, Wheel steps: the earlier round)
- "Distance exercises (their column, and wheels that snap to real intervals) were designed in the earlier round and have not been redrawn in today's style." (`workout-notes.md`, "Still open")
- "A logged row is a generic activity (name, start time, duration, distance), not a run." (`workout-notes.md`)
- Held today as meters and seconds (`SetWork.Amount`), whatever the screen later shows.

**Sources.** `PillarsSessions.swift`, `apex-rn/src/data/functional-athlete-pillars.json` (each exercise's fields in the old app: distance for the SkiErg and sprints, weight and distance for the carry, a duration for the run), `run-decisions.md`, the Workout Session and Workout Landing demos (searched: the landing page previews "3 × 40 m"; the live workout draws no distance row).

**Not confirmed.** Whether he wants a running clock for a 15 minute run at all, or would rather tick it when he is back. A timed set that reaches zero while the phone is locked is logged when he next opens the app, at its full time.

---

### 8. His conditioning finisher

*The question:* three days of Pillars end with a line of text in his definitions: Monday "5-8 min: KB Swings, Row, or Assault Bike", Wednesday "5-8 min: Jump Rope, Assault Bike, or Row", Thursday "Row". (Functional Athlete has four.) The new app holds none of it. His old app shows it as a tickable line and says "+ finisher" on Home's card.

| Option | What he sees | Costs | Rules out |
|---|---|---|---|
| **A. A post-workout protocol** | Those days gain a Post-workout tab with one row: "Conditioning finisher", the line under it, a round tick. Optional: it never blocks Finish or changes its colour. Ticked or not is recorded | By the locked rule ("every tab ends in Continue except the last"), Finish workout moves to that tab on those days: one more tap to finish. The Workout tab's preview gains a Post-workout list on those days | Nothing |
| B. A row at the end of the exercises | "Conditioning finisher", one set, one tick | It counts as an exercise ("7 exercises"), keeps Finish from turning blue, and is listed in "exercises not logged" every time he skips it | A clean finish on the days he skips it, which he says is most days |
| C. A line of words only | The text at the foot of the exercises. No tick, nothing recorded | Nothing | Knowing later whether he did it |
| D. Nothing (as now) | Not shown | Nothing | The finisher |

*Recommended: A.* It is exactly what a protocol already is in the app ("a name, its minutes and a detail in words"), and it is optional by design, which suits how he treats it. If one more tap to finish three days a week is too much, C.

**Settled already.**

- "Warm-up and Post-workout ticks are optional. They never block Continue or Finish workout and never change Finish workout's colour." (`workout-notes.md`)
- "Every tab ends in Continue except the last, which ends in Finish workout. A part the session doesn't have gets no tab" (`APEX README.md`)
- Ben, 2026-11-23: in practice he usually skips the post-workout protocols ("not very good at doing them"), but a separate tab could be good (`workout-decisions.md`)
- "The circuit IS the conditioning — no finisher." (his own note on Pillars' Sunday)

**Sources.** The three definition files in `apex-rn/src/data/` (`conditioning_finisher`), `apex-rn/src/hooks/useWorkoutSession.ts` and `TodayCard.tsx` (how the old app shows it), the hand-off note.

---

### 9. Which day a workout counts for

**What the design decided.** Two meanings, on purpose (Ben, 2026-11-21 and 2026-11-24):

- **On the Workout tab**, where he chooses what to do, a circle is that day's planned session. It is ticked once that session is done, whatever day he did it, and dashed when its day has passed and it is not done.
- **On Home's This week and on Calendar**, which are the record, a day is marked when a workout was done on that date.

**Where the two disagree in front of him.** He misses Monday's Upper Strength and does it on Tuesday with Do this today. Tuesday's own Run + Hips is not done. On Wednesday:

| | Monday | Tuesday |
|---|---|---|
| Workout tab's strip | Ticked (its session is done; the card says "Done Tue, Aug 18") | Dashed (its session is not) |
| Home's This week | Dashed, "Not logged" (nothing was done that date) | Moss (he trained that date) |

One tab apart, the same week reads opposite ways. He accepted exactly this ("Calendar = what did I do that day; Workout tab = I'm about to train, which workout should I do"). The same happens ahead of time: Thursday's session done on Tuesday ticks Thursday on the strip and Tuesday on Home. And two workouts on one date are two ticks on the strip and one moss day on Home.

So every workout is stored with two days: the day it was planned for, and the moment it was really started with its time zone. That much is settled and needs nothing from him.

*What is left to decide: the edge of a day.* He starts a workout at 11:40 pm and finishes at 12:30 am. Or he trains in Honolulu and looks at the app back home.

| Option | Which date it is on Home and Calendar | Costs | Rules out |
|---|---|---|---|
| **A. The day it started, where he was** | The evening's date, for good, wherever he later is | Nothing: both are stored | Nothing |
| B. The day it finished | The next morning's date | A workout in progress has no date until Finish | Showing a running workout on today |
| C. The day it started, by the phone's time zone now | It can move a day when he travels | Nothing | One fixed answer to "which day" |

*Recommended: A.* It is the reason he asked for the time zone to be stored ("I would want it to record the correct time zone"), and a workout belongs to the evening he walked into the gym.

And one confirmation, since he will now see it for real: keep the two meanings as locked (recommended), or, having seen them side by side, make one meaning hold everywhere.

**Settled already.**

- "Week circles have two meanings, by purpose (owner 2026-11-21). On the Workout tab, where you choose what to do, a circle is that day's planned session: ticked once that session is done, whatever day it was done on ... On Calendar and Home's This week card, which are the record, a day is ticked when a workout was done on that date ... Home's card is a snapshot of Calendar and must always match it." (`APEX README.md`)
- "A past day with a planned session and nothing logged on it reads as missed there (dashed ring, the session's name, "Not logged") even when that session was done on another day" (`APEX README.md`, of Home and Calendar)
- "A session has a planned day and, once logged, a real date. "Done" belongs to the session, not the day." (`workout-notes.md`)
- "Catching up moves nothing ... Nothing crosses into another week." and "More than one session can be logged on a day." (`workout-notes.md`)
- "the app can show the time it was where he was, and "which day did this count for" has one answer" (`AGENTS.md`, "Data")
- In the code today: "`WeekDayCell` draws both strips today, so the two meanings are two values of `mark`, not two views." (hand-off note)

**Sources.** `workout-decisions.md` turn 6 and the owner's notes after it, `APEX README.md`, `home-decisions.md` (the Locked table), `AGENTS.md` ("Home", "The Workout tab").

---

### 10. Units and steps

*The question:* what unit a weight is in, what the weight wheel moves by, and whether he may log 88 lb when the app plans in fives.

**The facts.** A main lift's planned weight is rounded to the nearest 5 lb, a half going up, "so the number exists in plates". The database stores pounds. The design gives every exercise its own progression step (2.5, 5 or 10 lb, 5 by default), set in Edit exercise, which is a later segment. And his own starting weights are not all on a grid: 88 lb kettlebells (they are 40 kg), 63 lb for the split squat, 125 a side on the Hammer machine. The design's own sample prompt reads "242.5 lb".

| Part | Options | Recommended |
|---|---|---|
| **The unit** | A. Pounds only, for now. B. Build the pounds or kilograms setting now | **A.** Settings is not designed; a weight is stored in pounds either way, and a setting later changes only what is shown |
| **May a logged weight be off the 5 lb grid** | A. Any weight, to half a pound. B. Multiples of 2.5 only. C. Multiples of 5 only | **A.** B and C cannot hold his 88 or 63. What he logs is stored as he entered it and never rounded. Only the app's own planned weights stay on fives |
| **What the weight wheel moves by** | A. The exercise's own step, counted from the number already there (63, 68, 73), with the number pad for anything else. B. 2.5 lb from zero. C. 1 lb. D. 5 lb from zero | **A.** It is the rule the time wheels already follow ("counted from the value already logged and never rounded onto a grid"), so opening the wheel never changes a number. Until Edit exercise exists, every step is the default 5 lb |

One default worth saying out loud: a weight is what he calls it. "125 per side" on the Hammer machine is logged as 125, and the app never doubles anything.

**Settled already.**

- "Units | App-wide setting (Settings), uniform everywhere. Distance mi/km, load lb/kg follow it; designs must never hardcode a unit. Mocks use mi + lb as the sample setting" (`calendar-decisions.md`)
- "Units live in the column label, never per row." (`logging-decisions.md`)
- "Progression step (owner 2026-11-25, Exercise turn 35b: segmented 2.5 · 5 · 10 lb, 5 lb by default, seconds for a timed exercise, 5 · 10 · 15 sec, 5 sec by default; what the workout's Felt easy adds and Felt hard takes off)" (`APEX README.md`)
- "Rounded to the nearest 5 lb so the number exists in plates." (`logging-decisions.md`, 18a)
- "`PlannedWeight.pounds(percent:of:)`: to the nearest 5 lb, a half going up." (hand-off note); "`estimated_max`: one row per lift, in pounds" (`AGENTS.md`)
- For time: "The wheels count from the value already logged and never round it onto a grid, so opening the editor can't change a recorded time." (`workout-notes.md`)

**Sources.** `PlannedWeight.swift`, `schema.sql`, `apex-rn/src/data/functional-athlete-pillars.json` (his starting weights, read and not copied), `apex-rn/src/db/weightAdjustments.ts` (the old app's step: 5).

**Not confirmed.** The design states no step for the weight wheel anywhere; the recommendation carries the time wheels' rule over.

---

## Found while reading: two more

### 11. How long a rest is

*The question:* he ticks a set of Back Squat and the countdown starts. From what number?

The design says: "the program's rest for that exercise, or the exercise's default." Neither exists. His three programs state no rest length for anything; the one word on rest is Sunday's circuit, "minimal rest". Edit exercise has no rest field (its fields are Name, Body part, Equipment, Lift type, Progression step, Note). His old app has no rest timer at all, so this is new to him. The demo counts 2:00 on a weighted exercise and 1:00 after a superset's round. Without a number the rest timer, and the card of decision 1, have nothing to count.

| Option | What he gets | Costs | Rules out |
|---|---|---|---|
| A. One length for everything | 2:00 after every set | Nothing | A longer rest for a heavy squat than for curls |
| **B. Lengths by kind, as part of the program** | For example: a main lift 3:00, an accessory 2:00, after a superset's round 1:00, power and core work 1:00. He names the numbers | A few numbers written with his programs. They are the program's, not facts about him, so they sit with the program as its sets and reps do | Nothing: C can come later |
| C. A rest for each exercise, which he can change | B's numbers as the start, and a Rest field in Edit exercise | A field that is not in the design: his mock, in a later segment | Nothing |
| D. No countdown where no rest is stated | Rests only where he has given one | Nothing | The lock-screen card for most of his sets |

*Recommended: B now.* It needs four or five numbers from him and no new screen, and the countdown then suits the set he just did. C is its natural later step.

What is needed from him: the numbers. Proposed, to change freely: main lift 3:00 · accessory 2:00 · after a superset's round 1:00 · anything else 1:00.

**Settled already.**

- "Rest starts when a set is logged. It is the program's rest for that exercise, or the exercise's default." (`workout-notes.md`)
- "Rest after a timed set is prescribed like any other rest. The app never works a rest out from how long you held." (`workout-notes.md`)
- "Rest is 2:00 on the weighted card and 1:00 on the superset" (`motion-decisions.md`, of the demo)
- "after the last member of a round, rest counts down in the superset's header" (`workout-notes.md`)

**Sources.** The three definition files (searched by script: no rest in any exercise, target or definition), `apex-rn/src/hooks/useWorkoutSession.ts` (no rest timer), `APEX README.md` (Edit exercise's fields).

---

### 12. Main lifts with no est. 1RM

*The question:* Sunday, week 1. Back Squat, 4 × 8 at 75%. Seventy-five percent of what?

The app plans a main lift's weight from his est. 1RM. The table for it exists and is empty, and nothing in the app can write to it: entering one waits for his mock (roadmap, "Waiting on design"; he said at Start, "you've never done this workout before. What do you think your 1 rep max is?", or a small onboarding). Until then, by the design's own fallback, a main lift in the live workout shows its percentage and an empty weight. He would do the arithmetic himself for six lifts, and again every week, because the percentage changes each week and last week's weight is no longer right. Working weights out from his maxes is the first thing his old app's notes say it is for.

| Option | What he sees on a main lift | Costs | Rules out |
|---|---|---|---|
| A. Build segment 5 without it | "75%" and an empty weight; he works it out and types it, every week | Nothing now | The app doing its main job until the mock arrives |
| **B. His est. 1RM mock first** | "4 × 8 · 235 lb" and under it "75%", filled in, one tap to log | His mock, and a small segment before 5 or as its first part | Nothing |
| C. A stand-in with no new screen | The first time he taps a main lift's empty weight, the set editor's own wheel asks for that lift's est. 1RM once; every week's weight follows from it | A use of the wheel sheet he has not drawn. It is replaced when his mock arrives | Nothing, but it is a screen behaviour he did not design |
| D. Work it out from his first logged sets | Week 1 by hand, then the app estimates | It breaks the design's rule that no weight is ever estimated, and a week of sets at RPE 6 to 7 gives a low figure | That rule |

*Recommended: B, and C only if the mock cannot come before segment 5 starts.* Six numbers, entered once, turn every main lift in the program into a one-tap set, which is what the whole logging screen is built round.

**Settled already.**

- "**What Ben states about himself is data, never code.** An est. 1RM lives in `estimated_max` ... A lift with no row has no est. 1RM, and its plan reads in percentages. The app has no way to write one yet (issue 111)." (`AGENTS.md`, "Data")
- "No e1RM exists yet, so a percentage program falls back to the same card" (`logging-decisions.md`, 25e)
- "The card states the target in the unit the program used: a weight if the program gives a weight, a percentage if it gives a percentage." (`workout-notes.md`)
- Roadmap, "Waiting on design": "Entering an est. 1RM for a main lift that has none ... Until then such a lift reads in percentages; the table exists (`estimated_max`) and nothing in the app writes it"
- Later, also his (2026-11-29): a testing week for a lift whose 1RM he does not know.

**Sources.** `AGENTS.md`, `roadmap.md`, the hand-off note ("until then every main lift reads in percentages in the real app"), `Store+EstimatedMaxes.swift`.

---

## What segment 5 needs from his mocks

What the export does not hold. He can draw these while the technology is being agreed.

1. **The lock screen card**, in each state: a rest running; between sets with no rest running; the rest over; a timed set running (a plank, a run).
2. **The Dynamic Island**, three forms: compact (two small places either side of the camera), minimal (one tiny place), expanded (press and hold).
3. **Entering an est. 1RM** for a main lift that has none: at Start, or a small onboarding (decision 12). Already on his list; it matters most to day one.
4. **A distance row** in today's style: a distance alone (SkiErg 250 m), a weight with a distance (Farmer's Carry, 88 lb for 60 m), their column headings, and how a distance is corrected (the earlier round's wheels on real intervals, or the number pad).
5. **A run inside a workout** (Easy Run, 15 minutes): the timed card, or a card of its own, and what he enters when it is over (distance, pain, type).
6. **A per-side set**: how "per side" reads on the card, and a timed hold that runs once a side (Copenhagen Plank).
7. **A row with no number**: a round of Core Circuit, which is a tick and nothing to its left.
8. **A combination set** (Trap Bar Squat to Box Jump): where "then 1 box jump" sits, if not in the target line.
9. **Any sign on the other tabs that a workout is running**, beyond Home's Resume card. The notes list it as still open; the default is nothing.
10. If he picks 5B: **starting weights at Start program**, beside the est. 1RM step.

Needing no mock, only his word: the rest lengths (decision 11); the words of the "rest over" notification (decision 1c); the haptics, in the lab (decision 2).

## What could not be confirmed from current documentation

Gathered from the decisions above, for the lead:

- That a Live Activity redraws itself at its stale date with the app asleep, so the card can say "Rest over" by itself. Apple states the state changes; it does not state the redraw.
- That the self-running countdown behaves in a Live Activity as Apple documents it for widgets. Apple's own alarm sample does this, so it is expected.
- That a Live Activity updated only by the app needs no entitlement. Apple's page names only the Info.plist key; the SDK does have an "unentitled" error.
- Whether a time-sensitive notification needs a capability on the developer account.
- Whether a Live Activity survives the phone restarting.
- How many Live Activities the system allows at once (Apple publishes no number).
- How Face ID feels for a button on a locked phone's card.
- Whether SwiftUI's haptics play on silent, or with System Haptics off.
- The battery cost of option 3B: reasoned, not measured.
- Apple's pages were read through sosumi.ai's copy on 2026-11-30, not on developer.apple.com itself. The SDK facts are from Xcode 27.2's iOS 27.2 SDK on this Mac.
- Nothing here was built or run. Everything about the lock screen, the Dynamic Island, the buzz and the haptics goes on the phone's list the day it exists.

## For the plan, not for Ben

Things the worker of segment 5 decides, noted so they are not lost:

- **The segment will want splitting.** A natural cut: logging itself (the tables, the session, sets, rest, RPE, Finish, Discard, resuming, the Workout tab's done states); then the lock-screen card with its extension target; then Swap, Add exercise and Reorder.
- **Swap and Add exercise need a list of exercises** before All exercises (segment 14) exists: the 46 built-in ones, with his definitions' `alternatives` as Swap's Suggested.
- **Detail opens Exercise detail**, which is segment 13: until then the pill has nowhere to go.
- **The lock-screen card's views can have pictures** like any screen, drawn as plain views; the lock screen itself cannot be reached by a journey.
- **Still open in the design's own notes**, each needing a default: a superset's rest when the next round is logged before it ends; a running timed set when he leaves its card for Detail; whether a set time gets a drop prompt.
- **With session records, two notes from earlier segments come due:** "the session left off" becomes the first not done (`ProgramRun+Weeks.swift`), and a workout and a pause on one day need an order.
