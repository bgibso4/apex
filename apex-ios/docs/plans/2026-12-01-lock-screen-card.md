# The lock-screen card and the rest-over banner (segment 5, the last piece)

Worker `seg5f`, 2026-12-01. Ben's picks: issue 153 and its comment; the page he chose on,
`docs/decisions/2026-12-01-lock-screen/page.html` (layout 5); decision 1 of
`docs/specs/2026-11-30-live-workout-decisions.md` for the technology.

**Goal.** While a workout runs, the lock screen and the Dynamic Island show the exercise he is in: the rest
counting down, the next set's weight between sets, "+0:23 · Rest over" once the rest has run out. When a rest ends
with the app not open, one "Rest over" banner names the next set. The log-set button (1b, "5+") is designed and
deferred: not built.

**Two pull requests.** A: the seam, the card and its extension. B: the banner and its permission.

## The shape

- **The seam is `WorkoutPresence`** (`ScreenModels/Workout/Presence/`): `show(WorkoutGlance)` and `end()`. It did
  not exist (5A's plan dropped it as dead code); it comes now with its first plug.
- **`WorkoutGlance`** (`ScreenModels`, a `Codable`, `Hashable` value): all the card and the banner say, decided
  when the app last ran. The session's name, when the workout started, the exercise he is in (its name, the set
  next and how many, that set's words "245 lb × 8", the big number "245", a dot per set) and when the rest ends.
  Made from `LiveWorkoutModel` (`glance`), Mac-tested.
- **The exercise he is in**: the exercise of the set logged last while it has a set left (in a superset, the
  member that opens next), else the first exercise not finished, which is the one the screen opens on. Before any
  set, the first exercise. With every set logged, none.
- **Who tells the seam**: `WorkoutModel.follow()`, the one place that sees a workout appear (Start, or found on
  opening), change (every write reaches it through the bell) and go (Finish, Discard, the run ended): `show` while
  one runs, `end()` when none does. A plug ignores a glance it already shows. Designed states and Mac tests get no
  plug (`NoPresence()` is the default); the app passes the real ones.
- **The card's gateway** (`Screens/LockScreen/`): the only folder that imports `ActivityKit`. `WorkoutActivity`
  (the `ActivityAttributes`; its `ContentState` is the glance) and `LiveActivityPresence` (the plug: requests,
  updates, ends, through one chain in the order asked). The widget itself (`WorkoutCardWidget`: the lock screen and
  the island's three forms) is the extension's, the only place that names `WidgetKit`. The card's
  views (`WorkoutCardView`, the island's pieces) are plain SwiftUI from a glance and a `CardFace` and import
  neither framework, so they have pictures like any screen.
- **The extension** (`Widgets/`, target `ApexWidgets`, bundle id `$(APP_BUNDLE_ID).widgets`): its `@main` bundle
  `ActivityConfiguration` with the island's regions, and an `Info.plist` with the widget extension point. It
  imports `WidgetKit`, `Screens` and SwiftUI (`Widget` is SwiftUI's), as the app's entry does: the lint rule covers
  the package's modules and needs no change. It opens no database (the card reads nothing: the app
  hands it the glance). The app gets `NSSupportsLiveActivities`.
- **`scripts/gateways.txt`**: `ActivityKit` and `WidgetKit` get their place (`Screens/LockScreen/`, and the
  extension, `Widgets/`, alone for `WidgetKit`: the lead, 2026-12-01, one place each); B adds `UserNotifications` on its own line. The Makefile's `SWIFT_DIRS`
  gains `Widgets` so swift-format covers it (more coverage, nothing loosened).
- **Tokens**: the card's colours are the app's (accent, moss, text, text-soft, text-secondary, text-muted,
  ring-planned, card-base, border). Two type tokens come from the page: `lock-numeral` 44/800 (the big number)
  and `lock-meta` 13/400 (the top row); the label is `eyebrow`, the exercise `screen-title`, the set
  `button-secondary`. The top row's APEX is the app's `Wordmark` at a new `wordmark-card` size, 12.

## The card (layout 5)

| Face | Left label · big number | When |
|---|---|---|
| Resting | REST · the countdown, blue | a rest runs |
| A set | SET 3 OF 4 · the next set's weight, white | no rest runs |
| Rest over | REST OVER · "+0:23" counting up, moss | the rest's end has passed |
| All logged | ALL SETS LOGGED · nothing | every set is logged |

Top row: the mark, the session's name, the workout's clock counting up. Right: the exercise, the set's words, a
dot per set (done white, next blue, to come grey). The clocks are the system's self-running timer text from the
glance's moments; the card is told the rest's end as its stale date, and draws Rest over once stale (not
confirmed until the phone: if it does not redraw, the blue countdown goes on counting up past zero). A picture
draws one fixed moment instead of the timer text. Dynamic Island: compact, the logo mark and the card's big number
(the countdown while resting); minimal, the big number; expanded, the card's two rows.

## The banner (B)

- "Rest over", and under it "Back Squat · set 3 · 245 lb × 8", at the rest's end. One identifier, so a new rest
  replaces the last, and a skipped rest, a logged set with no rest, Finish and Discard take it away (pending and
  delivered). Never while the app is open: the notification centre's delegate shows nothing in the foreground.
- No sound flag and not time-sensitive: active, the default, needs no capability.
- **The permission is asked the first time a rest starts** (the lead's default), once: the system asks only while
  undecided.
- The rule (when, what it says, whether to schedule) is a value in `ScreenModels` (`RestOverNotice`), Mac-tested;
  the plug (`Screens/RestBanner/`, the only folder that imports `UserNotifications`) only asks, schedules and
  removes.

## Tasks (A)

1. `WorkoutGlance` and `LiveWorkoutModel.glance`, TDD: each face's words, the exercise he is in (logged last, a
   superset's next member, first unfinished, none), dots, the rest's end, a timed set running.
2. `WorkoutPresence`, `.none`, a recorder in the tests; `WorkoutModel` tells it. Mac tests through the app: Start
   shows; a logged set shows the rest; Skip clears it; un-logging takes it back; Finish and Discard end; the app
   opened on a running workout shows it; none running ends.
3. Tokens, `make generate`. `CardFace` (Mac-tested in `ScreenModels`), `WorkoutCardView` and the island views.
4. The gateway, the extension target, `project.yml`, `gateways.txt`, the app's wiring. `make build`.
5. Pictures: `LockScreenPictureTests`, the four faces and the island's compact form, drawn from fixtures on a
   strip of the lock screen, references recorded; opened beside the page.
6. `make lint`, `make unused`, `make affected`; review; gate; merge.

## Defaults taken (NEEDS BEN)

- Between sets the big number is the next set's weight; a set with no weight shows its own words (8 reps, 0:45,
  250 m). Before any set is logged the card shows the first exercise's set 1.
- With every set logged the card says ALL SETS LOGGED and nothing else until Finish.
- A timed set running shows the set face (its planned time), not a countdown of the set.
- The compact island's right side is the card's big number in its colour, not only a countdown.
- The card is there from Start to Finish or Discard (decision 1a's A), and an app reopened after a phone restart
  starts it again.
- Banner: the permission is asked at the first rest; no sound is asked for beyond the system's default.

## On the phone's list

The card on the lock screen and in the island's three forms; whether it redraws "Rest over" at the stale date
with the app asleep; the timer text counting up past zero; the banner arriving silent with the app closed and
never with it open; the permission prompt at the first rest; the card after a phone restart; that the extension
signs with no new capability.
