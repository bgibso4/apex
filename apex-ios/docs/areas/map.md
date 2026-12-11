# Map, in detail

Moved word for word from `apex-ios/AGENTS.md` on 2026-12-02. AGENTS.md is the core every session reads first; read this file when its table "Before you touch X, read Y" sends you here.

Paths are under `apex-ios/` unless they start with `/`, which is the repo root.

```
AGENTS.md                      the single copy of the iOS rules (this file)
CLAUDE.md                      @AGENTS.md plus Claude-only notes
Makefile                       the only entry point
project.yml                    XcodeGen source of the generated (gitignored) Apex.xcodeproj
Package.resolved               the pins for the app's packages (swift-snapshot-testing and what it needs, GRDB)
Signing.xcconfig               team, and each configuration's bundle ID, name and icon: Release is APEX
                               (com.cadre.apex), Debug is APEX Dev (com.cadre.apex.dev): AGENTS.md, "Two apps"
.swiftlint.yml .swift-format .periphery.yml   lint, format and dead-code config
App/ApexApp.swift              @main: reads the launch options, opens the database, builds the AppModel, shows
                               RootScreen, or the failure when the database cannot be opened
App/Assets.xcassets/           the app icons: AppIcon (APEX) and AppIconDev (APEX Dev, marked DEV); the launch
                               screen's LaunchBackground (`field-base`), all it draws (Ben, 2026-12-03)
App/PrivacyInfo.xcprivacy      the privacy manifest TestFlight's upload checks: no tracking, no data collected
App/Info.plist                 only what has no build setting: the launch screen (`UILaunchScreen`); every other key
                               is generated from `project.yml`
Widgets/                       the widget extension (target ApexWidgets): its @main bundle, the lock-screen card's
                               ActivityConfiguration and Dynamic Island; the only place that names WidgetKit. It
                               draws Screens' views from the glance the app hands it and opens no database
Packages/ApexKit/              all logic, one local package (Package.swift)
  Sources/Core/                shared vocabulary (Day, a calendar day, its weekday and the day so many days on;
                               Weekday, and the week that opens on one), the launch options, and arithmetic a view
                               needs tested on the Mac (BarGroups, where the week bars go and which form of a
                               block's name fits; TitleReveal, how much of a pushed screen's two titles shows;
                               TabTitleReveal, how much of a tab's small one and of the line under it; MiniTitle,
                               when the live workout's bar shows its name and progress bar; BarEdge,
                               when a page's bar shows its soft edge; PressHold, how
                               long a press goes on showing; ScaleTap, the step a tap on a scale lands on;
                               PressShowing, whether a card shows its press and since when).
                               Mac-buildable
  Sources/Training/            what a program is: a built-in definition with its blocks of weeks, the day its week
                               opens on, its week's sessions (each with its warm-up protocols and its exercises, an
                               exercise's work in every week, a superset in one place) and its main lifts (each
                               lift's work in every week); what one week asks in a session (Program.planned); a
                               run of it, the times it was paused and the times the day its week opens on was
                               chosen, the week a day falls in, the day each week opens and each session falls
                               on, every session of the run with its day, and its last day (ProgramRun: the one
                               place a run's dates are worked out, pauses and chosen week starts included); a
                               planned weight (PlannedWeight); where a day's recovery is read from (RecoverySource,
                               the gateway a wearable's service plugs in behind, and RecoveryReport); where a
                               logged run goes, with its day's first workout or on its own (CardioFold).
                               Mac-buildable
  Sources/Store/               the database: SQLite on the phone, the source of truth. The only module that knows
                               SQL or GRDB (see "Data"). Mac-buildable
  Sources/ScreenModels/        AppModel and one observable model per screen: all behaviour. Program/ is what a
                               program's two screens share (ProgramContentModel: Weeks, Progression and their
                               sheets, with or without a run; RunProgress, a run on a day). Home/ is Home's cards
                               as values (HomeRun: the line under the wordmark, Today, This week, the Program
                               card). Session/ is a session laid out (SessionPlan: its lists as rows) and a
                               session's preview (SessionPreview). Workout/ is the Workout tab at rest
                               (WorkoutModel: this week, the day picked on its strip). History/ is History
                               (HistoryModel: every finished workout and logged run as rows and groups, the pills,
                               search and filter). CardioLine is a run in words, for every screen that lists one.
                               Mac-buildable
  Sources/TestSupport/         DesignedState, the Swift side of the state catalog, and fixtures (the mocks' sample
                               programs; the sample recovery, SampleRecovery, and the app's one switch for it,
                               RecoverySources; StandInAccount, a wearable's account that reaches nothing).
                               Mac-buildable
  Sources/Whoop/               WHOOP's gateway (segment 16): WhoopAccount, its sign-in, the Worker, the Keychain
                               (KeychainTokenVault) and the v2 readings. Imported by the app and its tests alone.
                               Mac-buildable
  Sources/Screens/             SwiftUI views, one folder per screen. Program/ is the page a program's preview
                               and its overview are both built on (ProgramPage). Session/ draws a session laid out
                               (SessionPlanView) and its preview's page. Workout/ is the Workout tab. iOS-only
  Sources/ScreenModels/Lab/    the device lab's models: LabModel, LabExhibit, LabTrial. Debug builds only
  Sources/Screens/Lab/         the device lab's screens. Debug builds only (see "Device lab")
  Sources/Store/Lab/           what the lab's sample history asks of the database: empty it, and many writes that
                               ring the bell once (Store+Lab). Debug builds only
  Sources/TestSupport/Lab/     the lab's sample history (SampleHistory): weeks of the program it is on written into APEX Dev's
                               database. Debug builds only
  Sources/Screens/LockScreen/  the lock-screen card (issue 153): its views from a WorkoutGlance (WorkoutCardView,
                               the island's IslandMark and IslandNumber, LockScreenPicture for its pictures), and
                               the Live Activity's gateway, the only place that names ActivityKit (WorkoutActivity,
                               LiveActivityPresence, the plug into ScreenModels' WorkoutPresence)
  Sources/Screens/Notifications/  the notifications' gateway, the only place that names UserNotifications
                               (SystemNotifications: the permission, the notices, the taps)
  Sources/Screens/DesignSystem/             components built on the tokens (Card, Eyebrow, the button styles, the
                               sheet (SheetFrame), the page a pushed screen is built on (PushedPage), what plays
                               when a screen arrives (Arrives, risesIn), the fade when a card is replaced
                               (fadesIn), the place of a card that grows open and closes (GrowsOpen), the alert
                               for a write that failed (failureAlert), a pill that is one of several to pick
                               from (PickPill), the page a tab is built on (TabPage), a card with one thing to do
                               (ActionCardView), a program as a column per week (BlockColumns), a day of a week's
                               strip (WeekDayCell), the run dot under a day's circle (RunDot), what a rest day says (RestDayText), a card's eyebrow, title
                               and line (CardHeading), an earned card (Card(kind: .earned)) and its lap of
                               light (edgeLight), a story that plays as a screen arrives (story,
                               storyRow), the tonal button, a bin (BinButton) and Add set (AddSetButton), shared by
                               Edit session and Edit sets, …)
  Sources/Screens/DesignSystem/Generated/   Tokens.swift, generated from design/tokens.json
  Sources/Screens/DesignSystem/Generated/Resources/   the wordmark's font and logo mark, copied from design/export
  Tests/<Module>Tests/         Mac tests, one target per Mac-buildable module
  Tests/StoreTests/schema.sql  the schema every migration adds up to: a test compares
SnapshotTests/                 the pictures (ApexSnapshotTests, hosted in the app): SnapshotHost, CPUImageMatch,
                               one <Screen>PictureTests per screen, __Snapshots__/ (the references, committed)
UITests/                       the journeys (ApexUITests): AppJourneyTests, LabDoorJourneyTests, ExercisesJourneyTests, CalendarJourneyTests, HistoryJourneyTests,
                               LiveWorkoutJourneyTests, StartProgramJourneyTests, WorkoutStripJourneyTests,
                               ProgramOverviewJourneyTests,
                               EndProgramJourneyTests, PauseProgramJourneyTests, Support/ (launchApp, the waits, a
                               fresh launch with today's workout finished)
design/                        Ben's design export and what is made from it (design/README.md)
  export/                      the export as imported; replaced whole by `make design-import`
  tokens.json                  the token source, written from export/APEX README.md (and, for a value the demos
                               use that the README does not name, from the demos: issue 95)
  states.json                  the mock side of the state catalog: state name, demo page, the switches to click
                               and what to tap inside the phone (design/README.md, "Reaching a state")
  mocks/<state>.png            reference images, committed: written by `make mocks`
scripts/design-import.py       an export zip to design/export/
scripts/generate-tokens.swift  design/tokens.json to Generated/Tokens.swift
scripts/render-mocks.py        design/states.json to design/mocks/, through mock-frame.html in headless Chrome
scripts/sim-tests.sh           every simulator test run: affected, retest, gate, steady, record
scripts/mac-turn.sh            a simulator test run's turn on this Mac: one at a time across checkouts, other heavy
                               work waiting for it, and a calm Mac before the tests are timed ("Keeping it fast")
scripts/gate-turn.sh           the gate-turn lock: every target that loads the Mac, and the stop hook, wait for it
scripts/mac-gate.sh            `make gate`: runs every simulator test, then posts the result on the pushed commit
scripts/affected-tests.sh      which test classes a branch's changes can affect, from scripts/test-map.txt
scripts/build-fingerprint.sh   whether the last simulator build still matches the sources (for retest)
scripts/whoop-worker-key.sh    the Apex target's build phase: the Worker's key from the Mac's Keychain (or, for a
                               TestFlight upload, the file WHOOP_WORKER_KEY_PATH names) into the built Info.plist,
                               never the repo
scripts/test-times.py          the time report every simulator run ends with, and the two time limits
scripts/compare-snapshot.swift a state's recorded picture beside its mock
scripts/frames.sh              a contact sheet of frames from a simulator recording
scripts/paired-iphone.sh       the iPhone `make device` installs on when `DEVICE` is not given
scripts/testflight/            the TestFlight upload: plan.sh (whether to), archive.sh (`make testflight-archive`),
                               keychain.sh (the CI certificate), asc.swift (App Store Connect), ExportOptions.plist, tests/
                               (docs/areas/testflight.md)
scripts/ci-main-run.sh         whether a push to main needs CI's full run ("Merging")
scripts/tests/                 bats tests for the scripts above and for the Makefile's recipes, and their fixtures
scripts/pre-commit             lint, only when apex-ios files are staged
scripts/pre-commit-wrapper     the git hook `make setup` installs: runs pre-commit, passes on a branch without it
scripts/test-lint-rules.sh     fixture tests for the custom lint rules (lint-fixtures/, lint-negatives/)
scripts/gateways.txt           every module the app imports, and where it may be imported
scripts/check-gateways.py      fails on an import the table does not allow, and on any re-export (in `make lint`)
scripts/hooks/                 Claude Code hooks (see CLAUDE.md) and their bats tests
docs/                          iOS specs, plans (docs/plans/) and the roadmap (docs/roadmap.md)
  decisions/                   every page of options or review shown to Ben, as he saw it, with what he
                               decided and what was designed and deferred (docs/decisions/README.md)
/.claude/settings.json         the hook wiring
/.github/workflows/ios.yml     CI: the checks job, and main-run, which says whether a push to main runs it
/.github/workflows/ios-testflight.yml  TestFlight: APEX Dev after every merge, APEX on Ben's ask (docs/areas/testflight.md)
/.github/actions/xcode-setup/  CI: Xcode and tool setup (also the TestFlight upload's)
```
