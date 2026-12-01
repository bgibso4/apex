# APEX native

A personal strength training app for iPhone. iOS 27 minimum, SwiftUI. One user. Run every command as `make -C apex-ios <target>` from the repo root.

## Map

Paths are under `apex-ios/` unless they start with `/`, which is the repo root.

```
AGENTS.md                      the single copy of the iOS rules (this file)
CLAUDE.md                      @AGENTS.md plus Claude-only notes
Makefile                       the only entry point
project.yml                    XcodeGen source of the generated (gitignored) Apex.xcodeproj
Package.resolved               the pins for the app's packages (swift-snapshot-testing and what it needs, GRDB)
Signing.xcconfig               team and bundle ID
.swiftlint.yml .swift-format .periphery.yml   lint, format and dead-code config
App/ApexApp.swift              @main: reads the launch options, opens the database, builds the AppModel, shows
                               RootScreen, or the failure when the database cannot be opened
Packages/ApexKit/              all logic, one local package (Package.swift)
  Sources/Core/                shared vocabulary (Day, a calendar day, its weekday and the day so many days on;
                               Weekday, and the week that opens on one), the launch options, and arithmetic a view
                               needs tested on the Mac (BarGroups, where the week bars go and which form of a
                               block's name fits; TitleReveal, how much of a pushed screen's two titles shows;
                               TabTitleReveal, how much of a tab's small one and of the line under it; PressHold, how
                               long a press goes on showing; PressShowing, whether a card shows its press and since
                               when).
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
                               the gateway a wearable's service plugs in behind, and RecoveryReport).
                               Mac-buildable
  Sources/Store/               the database: SQLite on the phone, the source of truth. The only module that knows
                               SQL or GRDB (see "Data"). Mac-buildable
  Sources/ScreenModels/        AppModel and one observable model per screen: all behaviour. Program/ is what a
                               program's two screens share (ProgramContentModel: Weeks, Progression and their
                               sheets, with or without a run; RunProgress, a run on a day). Home/ is Home's cards
                               as values (HomeRun: the line under the wordmark, Today, This week, the Program
                               card). Session/ is a session laid out (SessionPlan: its lists as rows) and a
                               session's preview (SessionPreview). Workout/ is the Workout tab at rest
                               (WorkoutModel: this week, the day picked on its strip). Mac-buildable
  Sources/TestSupport/         DesignedState, the Swift side of the state catalog, and fixtures (the mocks' sample
                               programs; the sample recovery, SampleRecovery, and the app's one switch for it,
                               RecoverySources). Mac-buildable
  Sources/Screens/             SwiftUI views, one folder per screen. Program/ is the page a program's preview
                               and its overview are both built on (ProgramPage). Session/ draws a session laid out
                               (SessionPlanView) and its preview's page. Workout/ is the Workout tab. iOS-only
  Sources/ScreenModels/Lab/    the device lab's models: LabModel, LabExhibit, LabTrial. Debug builds only
  Sources/Screens/Lab/         the device lab's screens. Debug builds only (see "Device lab")
  Sources/Screens/DesignSystem/             components built on the tokens (Card, Eyebrow, the button styles, the
                               sheet (SheetFrame), the page a pushed screen is built on (PushedPage), what plays
                               when a screen arrives (Arrives, risesIn), the fade when a card is replaced
                               (fadesIn), the place of a card that grows open and closes (GrowsOpen), the alert
                               for a write that failed (failureAlert), a pill that is one of several to pick
                               from (PickPill), the page a tab is built on (TabPage), a card with one thing to do
                               (ActionCardView), a program as a column per week (BlockColumns), a day of a week's
                               strip (WeekDayCell), what a rest day says (RestDayText), a card's eyebrow, title
                               and line (CardHeading), the tonal button, …)
  Sources/Screens/DesignSystem/Generated/   Tokens.swift, generated from design/tokens.json
  Sources/Screens/DesignSystem/Generated/Resources/   the wordmark's font and logo mark, copied from design/export
  Tests/<Module>Tests/         Mac tests, one target per Mac-buildable module
  Tests/StoreTests/schema.sql  the schema every migration adds up to: a test compares
SnapshotTests/                 the pictures (ApexSnapshotTests, hosted in the app): SnapshotHost, CPUImageMatch,
                               one <Screen>PictureTests per screen, __Snapshots__/ (the references, committed)
UITests/                       the journeys (ApexUITests): AppJourneyTests, StartProgramJourneyTests,
                               ProgramOverviewJourneyTests, EndProgramJourneyTests, PauseProgramJourneyTests,
                               Support/ (launchApp, the waits)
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
scripts/mac-turn.sh            a simulator test run's turn on this Mac: one at a time across checkouts, and a calm
                               Mac before the tests are timed ("Keeping it fast")
scripts/mac-gate.sh            `make gate`: runs every simulator test, then posts the result on the pushed commit
scripts/affected-tests.sh      which test classes a branch's changes can affect, from scripts/test-map.txt
scripts/build-fingerprint.sh   whether the last simulator build still matches the sources (for retest)
scripts/test-times.py          the time report every simulator run ends with, and the two time limits
scripts/compare-snapshot.swift a state's recorded picture beside its mock
scripts/frames.sh              a contact sheet of frames from a simulator recording
scripts/paired-iphone.sh       the iPhone `make device` installs on when `DEVICE` is not given
scripts/tests/                 bats tests for the scripts above and for the Makefile's recipes, and their fixtures
scripts/pre-commit             lint, only when apex-ios files are staged
scripts/pre-commit-wrapper     the git hook `make setup` installs: runs pre-commit, passes on a branch without it
scripts/test-lint-rules.sh     fixture tests for the custom lint rules (lint-fixtures/, lint-negatives/)
scripts/gateways.txt           every module the app imports, and where it may be imported
scripts/check-gateways.py      fails on an import the table does not allow, and on any re-export (in `make lint`)
scripts/hooks/                 Claude Code hooks (see CLAUDE.md) and their bats tests
docs/                          iOS specs, plans (docs/plans/) and the roadmap (docs/roadmap.md)
/.claude/settings.json         the hook wiring
/.github/workflows/ios.yml     CI: the checks job
/.github/actions/xcode-setup/  CI: Xcode and tool setup
```

## Commands

`make` is the only entry point. Run `make setup` once per checkout.

| Command | Does |
|---|---|
| `make setup` | check tools, install the git pre-commit hook, create this checkout's simulator, generate the project |
| `make generate` | writes `Generated/Tokens.swift` from `design/tokens.json`, copies the wordmark's font and logo mark into `Generated/Resources/`, then writes `Apex.xcodeproj` from `project.yml` (XcodeGen) with the pins from `Package.resolved` |
| `make build` | build the app for this checkout's simulator (`APEX <checkout folder> iPhone 17`: an iPhone 17 on iOS 27.0, created on demand; `SIM_DEVICE=` overrides) |
| `make fast` | Mac tests, no simulator. The loop agents live in |
| `make retest ONLY="<Target/Class[/test]> …"` | runs the named simulator tests with no build. Refuses when the sources changed since the last build |
| `make affected` | builds once, then runs the simulator test classes the branch's changes touch (`scripts/test-map.txt`; `BASE=<ref>`, default `origin/main`) |
| `make gate` | builds once, runs every simulator test, then posts the result on GitHub as the commit status `mac-gate`: success for a green run, a failure otherwise. It posts only when the working tree is clean and HEAD is the head of its branch on the remote, so push first; otherwise it posts nothing and its last line says why (`scripts/mac-gate.sh`). It takes no variables: what is given on its command line does not reach the test run, which is always every test on the pinned simulator. On Ben's Mac only |
| `make gate-tests` | the gate's run alone: builds once and runs every simulator test, posting nothing |
| `make steady ONLY="<Target/Class[/test]>"` | builds once, then runs the named tests `RUNS` times in a row (default 10), stopping at the first run that is not green, with each run's test time. What a new journey passes before it merges. Every run's result bundle is kept, `.build/results/steady-1.xcresult` to `steady-<RUNS>.xcresult`, until the next `steady` starts: when one run in ten is slow, its bundle says which step stalled (`xcrun xcresulttool get log --path <bundle> --type action --compact`) |
| `make boot` | boots this checkout's simulator and returns when it has finished booting. Every simulator test run calls it itself, after its build |
| `make snapshots-record` | rewrites each picture's reference that fails or is missing (`ONLY=` narrows it). It exits non-zero, as the library reports recording as a failure: run `retest` after it |
| `make compare STATE=<name>` | writes `build/compare/<name>.png`: the state's recorded picture on the left, its mock on the right |
| `make frames STATE=<name>` | records the app launching into the state and writes `build/frames/<name>.png`, 10 frames a second for `DURATION` seconds (default 2). Needs `ffmpeg` |
| `make lint` | SwiftLint and swift-format, both strict, and the gateway check (`scripts/check-gateways.py`) |
| `make format` | apply swift-format |
| `make unused` | Periphery dead-code scan, over a build of its own in this checkout (`.build/unused/`) |
| `make test-lint` | fixture tests for the SwiftLint custom rules |
| `make test-hooks` | bats tests for the hook scripts and the pre-commit script |
| `make test-scripts` | bats tests for the scripts in `scripts/`, and for the Makefile's recipes. The mock renderer's tests need Google Chrome and run only on a branch that changed the renderer |
| `make ci-checks` | everything CI's `checks` job runs: generate, a check that the committed generated files match, the test-map check, lint, hook tests, script tests, lint-rule tests, the Mac tests, Periphery. Periphery's build is CI's clean build: the app and its simulator tests, for the simulator, from a fresh copy |
| `make design-import ZIP=<path>` | replaces `design/export/` from a new export, lists what changed against git, runs `mocks` |
| `make mocks` | renders `design/mocks/<state>.png` for every state in `design/states.json` (`STATE=<name>` for one). Needs Google Chrome and the network; never runs in CI |
| `make run` | build, install and launch on this checkout's simulator. `STATE=<name>` opens it in a designed state |
| `make device` | build, install and launch on the iPhone paired with this Mac (`DEVICE=<name, UDID or serial>` picks one of several). `STATE=<name>` opens it in that state, as `make run` does |

Every simulator test run waits its turn on the Mac ("Keeping it fast"), ends with a time report and what the Mac read just before the tests, and appends a line to `.build/test-runs.log`: when, the target, what ran, build seconds, test seconds, exit status, seconds waited for its turn, seconds waited for a calm Mac, and the reading. CI runs none of them and boots no simulator: they run on Ben's Mac, and `make gate` puts the result on the pull request ("Merging").

A package's version changes where it is declared: `project.yml` for what the app or its tests take (swift-snapshot-testing), `Packages/ApexKit/Package.swift` for what a module takes (GRDB). Then `make generate`, resolve once without the Makefile's `XCB_FLAGS` (`xcodebuild -resolvePackageDependencies -project Apex.xcodeproj -scheme Fast -derivedDataPath .build/DerivedData`), copy `Apex.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` over `Package.resolved` and commit it.

## Module dependencies

| Module | Depends on |
|---|---|
| `Core` | nothing |
| `Training` | `Core` |
| `Store` | `Core`, `Training`, GRDB |
| `ScreenModels` | `Core`, `Training` |
| `TestSupport` | `Core`, `Training`, `Store`, `ScreenModels` |
| `Screens` | `Core`, `ScreenModels`, `TestSupport` |

A module exists only once it has code. `Screens` takes `TestSupport` for its previews, and the app for `-State`; a Release build ignores that flag.

`ScreenModels` and `Store` never depend on each other: both depend on `Training`, which defines the storage protocols (see "Data"). `scripts/gateways.txt` holds both directions.

## Data

Ben's rules, decided on 2026-11-29 (`docs/specs/2026-11-29-tech-stack-decisions.md`). Every later segment follows them without being told.

- **The database** is SQLite on the phone, `apex.sqlite` in Application Support, and it is the source of truth. The library is GRDB, and `Store` is its gateway ("Hard rules"): only `Sources/Store/` and `Tests/StoreTests/` import it or write SQL.
- **The old app never shapes a table.** No table, column, name or id is chosen because the React Native app had it. Bringing its records over is a later segment, and it fits them to these tables.
- **Tables are designed with the first screen that stores the data**, never ahead of it. The schema today is `Tests/StoreTests/schema.sql`. The built-in programs are code (`Program.builtIn`), not rows; the database keeps a program's id, its name in lowercase with hyphens, which stays when a name changes.
- **A program's sessions are code, as the program is.** Each session of a built-in program holds its warm-up protocols, its exercises in order and its post-workout protocols (`Program.Session.slots`: an exercise, or a superset), and every exercise its work in each week of the program: sets of reps, seconds or meters (`SetWork`), or, for a main lift, nothing of its own, since its work is the program's `MainLift`'s. `Program.planned(_:inWeek:)` answers what a week asks, with the RPE it states: the week's for a main lift (`Program.Week.mainLiftRPE`), the block's for an accessory, none in a deload. Ben's three programs are written from his definitions (`apex-rn/src/data/*.json`, read only) and were compared with them by script, every exercise in every week. **His conditioning finisher is a session's post-workout protocol** (Ben, 2026-11-30, issue 138: "The finisher should be the post-workout protocol"): the line his definition writes, split at its first ": " into how long, the row's right ("5-8 min"), and what to do, its name ("KB Swings, Row, or Assault Bike"); a line with no time is its name alone ("Row"), with nothing at its right (`TrainingProtocol.finisher`). A day whose notes say there is no finisher has none. Checked by script against his definitions, ten lines. An exercise is known by an id, its name in lowercase with hyphens (`Exercise`), which the tables of the Workout segments will keep. His definitions also state a starting weight for an exercise and a 1RM: those are his numbers and are not in code.
- **What Ben states about himself is data, never code.** An est. 1RM lives in `estimated_max`: one row per lift, in pounds, keyed by the lift's id (its name in lowercase with hyphens, `back-squat`, as a program's is), changed in place. None of his numbers is written into `Training`, a migration or a fixture of his own programs; the designed states use the demo's sample numbers on the demo's sample program. A lift with no row has no est. 1RM, and its plan reads in percentages. The app has no way to write one yet (issue 111).
- **A protocol in front, owned by the domain.** A screen's model never names `Store`. It takes a small protocol named for what its area needs (`ProgramsStorage`), defined in `Training`; `Store` implements it beside that table's SQL (`Store+ProgramRuns.swift`). In `Training`, not beside the model, because a storage user that is not a screen (a backup, an import) needs a home for its contract too, and the database must not depend on the screens.
- **Ids.** Every record the user creates has a UUID, made by the app when the row is written, so records can be brought together from a backup or another device without two claiming one id. Stored as lowercase text, `0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b`: text reads the same in any tool and in a backup, and one case means one spelling. A column that points at another record has the same shape and declares `REFERENCES` to it (GRDB keeps foreign keys on), with an index.
- **A moment** (a workout started, a set logged, a row made or changed) is stored in UTC in one format, `2026-08-20T14:03:27.123Z`, to the nearest millisecond. One width, so text order is time order. It becomes local time only on the screen.
- **A moment that is something Ben did** (a workout, a set) also stores the IANA time zone it happened in, `Pacific/Honolulu`, in a column beside it: the app can show the time it was where he was, and "which day did this count for" has one answer. No table has one yet; the first that does adds the column and its check.
- **A calendar day in a plan** (a program starts on Monday 3 August) is not a moment and has no time zone. It is a date, `2026-08-03` (`Day.iso`). Storing it as a moment is the off-by-one-day bug. The day a run started and the day it ended are dates too (`started_on`, `ended_on`): the app shows the day ("Ended Aug 20"), never a time, and the stored day is the one answer to "which day did this count for". Tapping Start has no moment of its own beyond the row's `created_at`.
- **Every table of user data has `created_at` and `updated_at`**, with `CHECK (updated_at >= created_at)`: a restore into a phone holding newer data needs them to tell which copy of a row is newer. A change writes `updated_at = MAX(?, created_at)` with the store's clock (`Store.now`, which a test replaces), so a clock that was ahead when the row was made never gets a later change refused.
- **A clock is not an order.** "Newest" is by `created_at`, then by id so the answer is the same every time; never by the order rows went in, which means nothing once two copies of the data meet. Two rows in one millisecond have no newest, and a phone whose clock was set back makes an "older" row. Nothing that must be right may rest on it: the run the app is on is the one that has not ended (`ended_on IS NULL`), and an index (`program_run_current`) refuses a second such row. Starting a program ends the run before it in the same transaction (`Store.startRun`).
- **A run ends on a day, and never before its first.** End program and the next program starting end a run through one statement (`Store+ProgramRuns.swift`), which writes `ended_on = MAX(?, started_on)`: the day End was tapped is the run's last day, and a phone whose date went back since the run began ends it on its first. The write holds this, not a `CHECK`: a check on a table that exists is a rebuild of the table, and the store is the only writer. The first other writer of `ended_on` (bringing the old records over) adds the check. Ending is final: the program picked again is a new run. The run that ended last (`lastEndedRun()`) is by `ended_on`, then `created_at`, then id; it names a program on Home, and nothing rests on it.
- **A pause is what Ben did, never what follows from it.** `program_pause` holds a row for each time a run was paused: the run (`run_id`), the day he paused and, once he has, the day he resumed (`paused_on`, `resumed_on`: dates, for the reason a run's first and last day are). Where the run's sessions land afterwards is worked out from those two days, in `ProgramRun`, and never stored: the rule can then change (a session recorded as done, in the Workout segments, moves "the session he left off") without a row changing. A run has one pause not yet resumed at most (`program_pause_open`). The writes hold the order of the days, so a phone whose date went back never has one refused: a pause begins no earlier than its run's first day and that run's last resume, and a resume no earlier than its pause (that one is also a `CHECK`, the table being new). Pausing a paused run, or resuming one that is not paused, changes nothing. **A run ended while paused keeps its pause as it was**, not resumed: he paused, then ended, and the row says so; ending a run never touches `program_pause`. `currentRun()` reads the run and its pauses in one read.
- **The day a run's week opens on is what Ben chose, never what follows from it.** `program_week_start` holds a row for each time he chose it: the run (`run_id`), the day of the week (`weekday`, its English name in lowercase, `wednesday`) and the day he chose it (`chosen_on`, a date, so "which week was he in" has one answer). Which weeks then open on that day is worked out in `ProgramRun` and never stored. A day has one choice (`program_week_start_day`): saved again that day, the row is changed in place, so which of two came last never rests on a clock. The write holds the order of the days, as a pause's does: a choice is dated no earlier than its run's first day, that run's last choice and its last resume. With no run nothing is written, ending or pausing a run never touches the table, and a new run starts with no choice: its week is its program's again. `currentRun()` reads the run, its pauses and its choices in one read.
- **Every value goes into SQL through `Stored`** (`Stored.id`, `Stored.instant`, `Stored.weekday`, `Day.iso`), in a `WHERE` as much as in an `INSERT`. GRDB given a bare `UUID` or `Date` writes its own format: the table refuses it on an insert, but a lookup, an update or a delete then matches nothing, without an error.
- **Tables are `STRICT`,** and a text column with a shape has a `CHECK` built from the one pattern in `Sources/Store/Stored.swift`. What a check cannot see (a day no calendar has) is reported when it is read (`StoreError.notADay`), never replaced by a guess. A table's statements are written out as SQL in an extension of `Store` named for it; there are no record types.
- **A migration is SQL text**, registered in `Sources/Store/Migrations.swift` as `v1`, `v2`, … and run once, in order. To add one: register `vN`; update `schema.sql` (`MigrationTests` compares); add a test that builds the schema before it (`migrator.migrate(queue, upTo: "v<N-1>")`), adds rows, migrates and checks them; add tests that the table refuses each bad shape.
- **A merged migration is never edited**, nor a pattern in `Stored.swift` that one has used: a database somewhere has already run it, records it by name, and will never run it again. Only this rule and review hold it.
- **A migration reaches the phone only from `main`**, for the same reason: an unmerged `vN` marks the phone's file with that name for good. Two branches that each add the next migration settle the name before either merges.
- **A database a newer build has migrated is refused** (`StoreError.newerSchema`) and left untouched: every checkout's build has one bundle ID.
- **A failure is shown, never passed off as no data** (the phone has no console). A model that reads from storage holds `Loaded<Value>`: what it read, or `.failed(StorageFailure)` with the reason, and nothing in between. A read that fails, or that returns what this build cannot place (a run of a program it does not have), takes what was shown off the screen and puts the failure there (`StorageFailedView`). One exception, on purpose: the run that ended last, when it is of a program this build does not have, leaves Home's line out and is logged (`ProgramsModel.named`). Ben is no longer on that program, and a failure there would take Home and its "Choose a program" away for a line of context. The same goes for a write: one that fails is never passed off as done. A database that cannot be opened is shown at launch, and the app does not stop. A second exception, on purpose: the Recovery card. A recovery source that cannot be read is logged and the card left out (`HomeModel.recovery`): it is context from outside the app, and Home's own cards are not taken away for it. When Whoop's source exists, whether a failed read says so on the card is Ben's (an expired sign-in would otherwise only make the card go).
- **Reads and writes are synchronous** on one connection: each is a row or two, and a screen's state is whole the moment its model exists, which a picture needs. Before a screen with long lists, how a screen learns that data changed goes to Ben.

## Launch flags

Debug builds only; a Release build ignores them. Parsed in `Core/Launch/LaunchOptions.swift`.

| Flag | Does |
|---|---|
| `-UITest` | no animations (UIKit's are switched off, and what arrives with motion is in place from the start: "Pushed screens and motion"), and the database is `uitest.sqlite`, the UI tests' own, beside the real `apex.sqlite`: a UI test never opens Ben's data |
| `-FreshData` | with `-UITest` only: that database is removed before it is opened, so the app starts from nothing. Alone it does nothing: no flag removes the real database |
| `-State <name>` | opens the app in a designed state (`make run STATE=`), or with the device lab open at an exhibit (`lab.motion`). An unknown name stops the app with a message listing the known ones |

## Import line

Only `Screens` imports SwiftUI or UIKit. Every other module builds for macOS, so its tests run in `make fast`. Two checks hold the line:

- The `no_ui_imports_in_mac_modules` lint rule rejects either import, in any spelling, in every module but `Screens`. It goes by path and names no modules, so a new module is covered from its first file.
- The Mac slice (`make fast`, also in CI) compiles for macOS every module the `Fast` scheme's tests reach, so UIKit or an iOS-only API fails to build. SwiftUI compiles on macOS: only the lint rule catches that one.

A new test target must be added to the `Fast` scheme in `project.yml` (`ScreensTests` is the one exception: it runs on the simulator). `make fast` fails until it is.

## Where tests go

- **Mac tests prove behaviour:** every rule, state change and edge case, through the screen models and domain logic. They run in `make fast`, in milliseconds each.
- **Pictures prove appearance:** one image per designed state, on the simulator. About 0.9 s each.
- **Journeys prove wiring:** the real app, launched, with a real database on disk, moving between screens, killed and restored. There are five: `AppJourneyTests` (the tabs, the Workout tab's No Active Program card and its way to Programs on Home, a preview's Progression and a lift's sheet, the device lab; about 10 s, of which the lab's way in is 1.4 s), `StartProgramJourneyTests` (start a program, find Home's line, Today and This week for it, walk the Workout tab's strip to another day and back, kill the app, find it active, reach Programs through the overview's menu and start another through the alert; about 15 s, two launches), `ProgramOverviewJourneyTests` (start a program, open its overview from Home's card, open a week, open a session's preview from its row and come back, read Progression and a lift's sheet, change its schedule through the menu and the sheet and find week 2 a day later, Browse programs and back; about 13 s) `EndProgramJourneyTests` (start a program, end it from the overview's menu through the system's dialog, find Home saying which ended, kill the app, find it still ended; about 13 s, two launches) and `PauseProgramJourneyTests` (start a program, pause it from the menu through the dialog, resume it from the menu, pause it again, kill the app, find Home's paused card, resume it there; about 16 s, two launches). A journey asserts nothing that depends on the day it runs: on a Saturday Ben's programs rest, so Today is found by its identifier (`home.today`), never by a session's name or Start Workout.

A behaviour is tested through its screen model on the Mac, never by a journey.

Storage is never faked: a model's tests use the real store in memory (`Store(.inMemory)`), and a designed state reads its records back from one (`TestSupport/Fixtures.swift`). Another conformer of a storage protocol is written only for what the real store cannot be made to do (a read or a write that fails): `Tests/ScreenModelsTests/FailingStorage.swift`, the real store until it is told to fail. Every model that reads has a Mac test that a failing read gives `.failed` and not its empty state, and a journey fails when it sees "Could not read your data". The failure's screen is not a designed state, so it has no picture.

Journeys are welcome (Ben, issue 101: "quite powerful tests"). The rules that keep them steady:

- One journey for each real flow, and one launch walks the whole flow: a launch is about half of a journey's time.
- A journey starts from a known database: its first launch passes `-FreshData` (`launchApp(["-FreshData"])`). The simulator keeps the UI tests' database from run to run, so a journey that writes would otherwise meet its own rows the second time, and one that expects no data would meet another journey's. A launch after a kill passes no flag: that is what proves the data was written.
- A new journey passes ten times in a row on the Mac before it merges: `make steady ONLY=ApexUITests/<Class>`, with the ten times in the pull request.
- A flaky journey is a bug, fixed that day. It is never re-run until it passes. (A run that went ahead on a busy Mac and failed only on time limits is another matter, and may be repeated once: "Keeping it fast".)

Which run, when. Wall time on Ben's Mac on 2026-11-29. The first row was measured with 9 tests and other work on the Mac (load 4 to 8); the others with 11 tests, three runs each, and nothing else running:

| When | Run | Took |
|---|---|---|
| Fixing one test | `make retest ONLY=…` | 5 to 7 s for a picture class, 14 to 15 s for the journey |
| End of a task | `make affected` | 36 to 40 s when the changes touch everything, as they did when this was measured |
| A new journey | `make steady ONLY=…` | 3 min for ten runs of the 12 s journey |
| Before a merge, after the push | `make gate` | 34 to 35 s then: build 3 s, tests 30 s, of which 23 s is test time. With 14 tests (2026-11-30): 65 to 67 s, build 3 to 5 s, tests 62 s, of which 55 s is test time. With 15 tests (segment 2c, the same day): 84 to 86 s, build 3 to 5 s, tests 81 s, of which 72 s is test time. It posts `mac-gate` on the pushed commit |
| On a pull request, and on a push to `main` | CI: `checks` | 3 min 45 s to 5 min (five runs with 8 tests, before the store's Mac tests arrived, and with the mock renderer's tests running: 16 to 33 s less on a branch that leaves the renderer alone) |

The first run in a new checkout builds everything and boots a simulator that has never run: 90 s, measured once. Every simulator run also pays 2 s for the Mac's reading, more when it waits for its turn or for a calm Mac ("Keeping it fast"); the times above were measured before that.

Simulator tests are XCTest classes; Mac tests use Swift Testing. A UI test launches with `launchApp()` (`-UITest`) and waits for a condition with `appears(within:)`, `disappears(within:)` or `satisfies(_:within:)`, never for a fixed time.

## Designed states

A state Ben designed has one name, such as `home.noProgram`. `design/states.json` maps the name to its demo page and what reaches it: `clicks`, the demo's switches outside the phone, then `taps`, what a finger would tap inside it (a tab, a row that opens a sheet, the ••• button), each by the text it shows or, for a control that shows none, by what it draws (`design/README.md`, "Reaching a state"). `make mocks` writes `design/mocks/<name>.png`: 390 × 844 points at 3×, with the demo's CSS animations at their end. The simulator is 402 × 874 points, so mock and app are compared side by side, never pixel-matched.

The Swift side is `DesignedState` in `TestSupport`: one case per state, with the same name, that builds the `AppModel` the mock shows. That one value drives `make run STATE=`, the state's picture and its preview. To add a state:

1. Add it to `design/states.json` and run `make mocks`.
2. Add the `DesignedState` case and its `appModel()`. `make fast` fails until the state has a mock image and its screen has a picture test class.
3. A new screen adds `SnapshotTests/<Screen>PictureTests.swift`, one test that calls `SnapshotHost.assertStates(ofScreen:)`, and its rows in `scripts/test-map.txt`. A new state on an existing screen needs no test change.
4. `make snapshots-record`, then `make retest ONLY=ApexSnapshotTests/<Screen>PictureTests`, then `make compare STATE=<name>` and open the image.

A reference is `SnapshotTests/__Snapshots__/<Screen>PictureTests/state.<name>.png`, with the dot in the name written as a hyphen. A changed reference is named in its commit with the reason. Record a reference on a freshly booted simulator (`xcrun simctl shutdown "<simulator>"`, then `make snapshots-record`): fresh simulators draw the same picture byte for byte. A picture is compared at a perceptual precision of 0.98, through `CPUImageMatch` first (its file says why), with the app's animations off, which also holds still what would arrive with motion ("Pushed screens and motion"). The picture is of the whole window, so a sheet the state has open is in it.

## A program's two screens

A program that is not the active one opens its preview; the active one opens its overview. The design calls the preview "the overview in a preview state" (overview-decisions, turn 11), and the code holds that: one piece shows a program's Weeks, its Progression and the sheets they open, and each screen adds only what is its own.

- **`ProgramContentModel`** (`ScreenModels/Program/`) is that piece, and `ProgramPage` (`Screens/Program/`) draws it under the top card a screen gives it. `ProgramPreviewModel` adds its top card and Start; `ProgramOverviewModel` adds the run's top card and the menu. Something both screens show is built once, there.
- **With a run, or with none.** Every value the content shows is made from the program and an optional `RunProgress`: a run on a day. With none it reads as a preview (plain bars, "4 sessions", a lift's whole plan). With one, a week says "This week" or the day it opens, a session carries its date, a lift says this week's work, a block where it stands. A new fact about a run (a pause, a changed week) belongs in `RunProgress` and `ProgramRun`, never in a view.
- **A run's dates have one home:** `ProgramRun.week(on:of:)`, `firstDay(ofWeek:of:)`, `lastDay(of:)` and `sessions(inWeek:of:)` in `Training`, all read from one list of the run's weeks (`ProgramRun+Weeks.swift`). It is made in steps. First as the day the run started has it: week 1 is that day and the six after it, each session on its weekday inside those seven days. Then each pause he came back from, in the order they began, moves what it holds by whole weeks (overview-decisions, turn 19: the session left off, the first planned on or after the day of the pause, comes back on its own weekday the first time that comes round on or after the day of the resume; every session from it on moves the same whole weeks, and so does the opening of every week that had not opened; a week that had opened stays opened and lasts until the next one opens). A later rule about a run's dates changes the first step, and the others stand on whatever it gives them. The one that was open is settled (issue 113; Ben, 2026-11-30): a program starts only on the day its week opens, chosen in the Start step, so no run will begin in the middle of its program's week. Nothing is built for it: until that step has its mocks Start begins today (roadmap, "Waiting on design"), and a run started mid-week still has its weeks from that weekday.
- **A chosen week start is a step in that list too** (overview-decisions, turn 21; `ProgramRun+Weeks.swift`). A choice of weekday leaves the week in progress on the day it was made as it is, and opens the next on the first such weekday on or after the day it would have, never on or before the day of the choice; every later week and session moves by the same days, so each session keeps its place in its week, and the week in progress is the long one, by up to six days. Chosen again in the same week, the last choice replaces the one before it, however many came before (a week keeps how many days such choices have moved its opening, `daysChosen`, and the next choice is counted from the day it would have opened without them); only a choice made inside the days an earlier one added can make the week longer than that, since no week opens in the past. With no week after the one in progress, nothing moves. Choices and pauses are applied in the order they happened, each on what the earlier ones left; a choice made while the run was paused counts as made on the day of the pause and comes before it, so a session left off in a later week comes back on its new weekday; one made on the day of the resume comes after it (the days cannot say which came first, and so the week he came back to stays, as the sheet said). A session's place in the week is counted from the weekday the run's weeks open on (`sessionsByPlace(of:)`), which is the weekday the run started on until one is chosen.
- **The week as a screen lists it is the run's** (`ProgramRun.week(of:)`): seven days from the day last chosen, each with its sessions. The overview's day tiles and Change schedule's Your week are both made from it, and the sheet shows a choice before it is saved by asking the same of `run.choosing(_:on:)`, so what the sheet says is what Save does. Until a day is chosen the list starts on the program's day, wherever in that week the run began (a start in the middle of the week ends with the Start step: issue 113, decided).
- **A day can be not known yet.** While a run is paused, every session from the one left off and the opening of every later week has no day until he resumes, so those functions answer `nil`, and `ScheduledSession.day` is optional. Every value a screen shows of such a day has its wording: "—" for a session's day, a week's first day and Ends (`RunProgress.undated`), a block's row falling back to its weeks ("Weeks 6–9"), a block's sheet leaving its dates out. Never a date worked out as if the pause ended today. A paused run stays in the week it was paused in, whatever the day.
- **What is behind a run is grey by the calendar.** No table records a session as done until the Workout segments, so nothing in the overview says done: no ✓, no "2 of 5 done", no session counts, no So far. A week, a session or a lift's row whose day has passed is drawn in the mock's grey.
- **The overview's menu acts on the run.** End program asks in the system's confirmation dialog and ends the run on the day of the tap (`ProgramOverviewModel.askToEnd()`, `confirmEnd()`). Home then reads again, and an overview whose run is no longer the app's leaves the path (`HomeModel.refresh()`): until the Program summary exists, that is where End lands. The dialog is attached to the menu's button: iOS 27 draws it as a bubble pointing at what it is attached to, with no Cancel, and a tap outside cancels. A write that fails is said in the system's alert (`failureAlert`), and the run stays the app's. Pause program is above it in the menu's first group, asked in a second dialog on the same button (a title and one button: the README gives it no message), and reads Resume program while the run is paused; Resume asks nothing. Paused or resumed, the overview stays and is shown the run as Home's read found it (`HomeModel.refresh()`, `ProgramOverviewModel.show(_:)`): only Home's read gives an overview its run. A paused overview opens with the paused card over its top card (`PausedCard`, `GrowsOpen`). The overview's three writes, the sheet's Save and the preview's Start share one catch (`StorageFailure.writing`). Change schedule is first in the menu's first group, while a week follows the one the run is in: it opens a sheet as tall as its content (`ChangeScheduleModel`, `ChangeScheduleSheet`: seven day pills, Your week, the line that says when the choice starts, Save). Save writes the choice on the day of the tap, closes the sheet and plays the success haptic (`sensoryFeedback`, one line on the screen, keyed by `scheduleSaves`); with the day the weeks already open on picked it writes nothing, and only then, with the week the run is in open on that day, does the line read "Your week starts on Monday now." An open sheet closes when the day moves into the run's last week. A write that fails is said in the alert over the sheet, which stays. While the run is paused the line has no date.
- **The day changes under an open overview.** `HomeModel.refresh()`, which the app calls when it comes back from the background, reaches an overview on the path.
- **A session's row opens its preview** (overview-decisions turn 6; the page is calendar-decisions turn 8a's). A row has an id, its week and its place in that week (`SessionLine.ID`), and `ProgramContentModel.open(session:)` hands whoever holds the pushed screens a `SessionPreview`: a value, not a model, since the page does nothing. Home pushes it (`HomeDestination.session`). With a run it is the session on its day ("Fri, Aug 21", and "Today · …" on the day); with none, and for a session a pause leaves undated, it is named by its week ("Week 4"). The session is laid out by `SessionPlan` (`ScreenModels/Session/`), which makes the rows once for this page and for the Workout tab: a main lift says its sets and reps, its weight when it has an est. 1RM, and under them its percentage and the week's RPE cap; an accessory its sets and reps and its block's cap, with no weight until a session is recorded (the design fills it from his last session and never estimates one); a superset is one group, with its rounds on the label when its members share their sets. No length is shown beside a session in a week's list, on the preview or the overview (Ben, 2026-11-30). An estimated length on the Today cards (Home's and the Workout tab's, "6 exercises · about 55 min" in their mocks) is open, not ruled out (Ben, 2026-11-30: "I don't want to rule it out completely. It just requires a lot more for the program to also account for"): no program states or estimates one, so none is shown and none is made up. The warm-up's "about 13 min" stays. A preview open across midnight still says the day it was opened for.

## Home

Home with a program active shows the run, not the program (`HomeRun`, `ScreenModels/Home/`; home-decisions, the Locked table). `HomeModel` makes it from the run on the day of Programs' one read (`ProgramsModel.activeProgress`), so Home and the active program's card in Programs are of one read and one day.

- **Every day on Home is the run's.** `RunProgress.planned` holds the run's sessions by the day each lands on (one past an open pause is on none), from the one list of the run's weeks (`ProgramRun.sessions(inWeek:of:)`, week by week, so each session knows its week). Today is what is dated today; a day of This week is ringed when a session is dated on it, and dashed when that day is behind today. Never `Program.sessions`' weekdays: after a pause or a changed week they are no longer the days he trains. The run's sessions by day have one home, `RunProgress.planned` (each with its week of the program), and so do the seven days a week's strip shows (`RunProgress.calendarWeek`) and the line under a tab's title (`RunProgress.subheader`): Home and the Workout tab read all three.
- **Today's place holds one of four cards** (`TodayCard`), and what a card's buttons do is the model's to say (`HomeModel.primary(of:)`, `secondary(of:)`), so a Mac test holds each wiring. A paused run: the paused card, whatever the day (`PausedCard`'s words, with "Log a workout without a program" under Resume program). A run past its last week: Up next, the way to Programs (the celebration card above it is segment 7's). A session dated today: its name, how many exercises it lists ("6 exercises"; a length waits until a program can state one, as above), Start Workout and Preview session, which both open the Workout tab on today as the demo wires them (`AppModel` gives Home the way; starting a session is the Workout segments'). Otherwise a rest day, with the next session as its footnote ("Tomorrow · …", or "Sat, Aug 22 · …"), on the app's card like the others (Ben, 2026-11-30; Home Explorations 32b draws it flat). The four with a button are one value and one view (`ActionCard`, `ActionCardView`); No Active Program is that card too.
- **This week is the calendar's week**, seven days from the weekday the overview's tiles start on (`ProgramRun.week(of:)`'s first). Not the run's week, which a changed week start or a pause can make longer than seven days: the card is a snapshot of Calendar. Today is ringed in blue, planned or not; a planned day ahead has a hollow ring; a planned day behind today has the mock's dashed ring (Ben, 2026-11-30: "the days behind are ringed gray like days ahead. That shouldn't be true"). **A planned day behind today with nothing logged has one home, `RunProgress.isNotLogged(plannedOn:)`:** until segment 5 records a session that is every planned day behind today, and This week, the Workout tab's strip and its day card's "Not logged" all read it. Segment 5 adds "and none was logged" there.
- **The Program card is headed by its program's name** ("PILLARS"), where the demo writes "Program" (Ben, 2026-11-30: `design/README.md`, "Decided by Ben"). At its right is where the run is ("Week 3 of 11", "Paused · Week 3 of 11") and, once the run is past its last week, how long the program ran and when ("11 weeks · Aug 3 – Oct 18", the line of the design's card for a finished program, Home Explorations 13f): `HomeRun.programNote`. That is all a finished run gains until segment 7's celebration card: the line under the wordmark says "Pillars · Complete", Up next stands in Today's place, and every column is the calendar's grey.
- **Nothing on Home says done.** No moss day on This week, no moss and no part-filled column on the Program card, and no Adherence · PRs · Sessions row, until the Workout segments record a session: a week behind the run is the overview's grey, by the calendar (`WeekBar.Fill.color`, shared with `BlockBars`).
- **The Recovery card is read through a gateway** (`RecoverySource`, in `Training`, in the app's own terms with nothing of Whoop's in it: a day's score and the days before it, the 30-day average, sleep and strain; Ben, 2026-11-30: "set it up properly such that the interface that this recovery data goes to ... rather than a gateway that connects to whoop, it just connects to like a static file"). `HomeModel(programs:path:recovery:)` reads it for today with each read of Home (`HomeModel.recovery`, a `RecoveryCard`) and draws it under Today in every state of Home, as the demo does (Locked: "Identical 6a in every Home state"). **A Debug build reads the sample, a Release build nothing** (`RecoverySources.app(isDebugBuild:)`, the one switch, in `ApexApp`): the demo's numbers (78%, 68%, 84%, 6.2), never Ben's, named "Sample" where the demo writes "Whoop", so nothing on his phone passes for his recovery. Whoop's source arrives with segment 16 behind the same protocol, and the switch then gives it to both builds. **No number, no card:** with no source, a source that fails (logged) or one with no score for today, Home leaves the card out; the design has no form without one. A bar is as tall as its score's share of 100, true to scale. The card opens nothing yet (its tap opens the source's app: segment 16). Its bars are in place from the start: the demo grows them after the cards rise (motion-decisions m9, Locked), and they are left still after Ben found bars growing on a list slow (issue 117), until he says which (NEEDS BEN).
- **Left out until it has data or a design:** the Check-in card (segment 7), a tap on This week (Calendar, segment 10), This week and the ended program's card with no program active.
- **Home's Resume is the overview's write** (`ProgramsModel.resume()`, `ProgramsStorage.resumeRun(on:)`), on the day of the tap, asked nothing first. A write that fails is said in `failureAlert` and the paused card stays. That alert is the root's (`RootScreen`), since the Workout tab's paused card resumes through the same model: a failure is said on whichever tab he is.
- **A rest day and Up next have no picture:** the Home Demo has no switch for either (they are drawn in Home Explorations, 32b and 13f), so neither is a designed state. Their Mac tests are `HomeRunTests`. When the demo gains the switches, each is one line in `design/states.json` and one case.

## The Workout tab

The Workout tab at rest shows this week and the day picked on it (`WorkoutModel`, `ScreenModels/Workout/`; workout-decisions, "Workout tab at rest: where it stands"; workout-notes, "The Workout tab at rest"). While a workout runs the tab is the workout (segment 5); this is what it is the rest of the time.

- **It shows the run Programs' one read found**, as Home does (`AppModel` gives both tabs one `ProgramsModel`), and reads the est. 1RMs beside it for the main lifts' weights. A failed read of the run is shown in the tab's place. So is a failed read of the est. 1RMs when the tab would show a week; the cards that read none (No Active Program, the paused card, Up next) are shown whatever that read did. The tab reads again when it appears, through the app (`AppModel.refresh()`): the read is one for every tab.
- **This week only.** The strip is the calendar's seven days Home's This week shows (`RunProgress.calendarWeek`), inside the day card above a hairline (3c). Every day can be picked, rest days included; a day that is not one of the seven is not shown. Other weeks are Calendar's. A pick lasts the day it was made and is of the run it was made in: the next day, or with another program started, the tab opens on today again, and Home's Start Workout and Preview session always put it on today. A pick does not scroll the page back to its top, as the demo does.
- **The day card follows the session's state** (`WorkoutDayCard`): today's own session has Start Workout, any other session of this week has Do this today, a rest day is the quiet card with what comes next as its footnote (today's only). Under the card the session is laid out by `SessionPlan`, the same rows a session's preview shows; a rest day has nothing under it.
- **Nothing is done yet, and a session behind today is not logged.** No table records a session until segment 5, so the strip has no moss tick, no day says "Done", there is no View session and no What you did, and nothing is listed under Logged today. A session of this week whose day is behind today has the dashed ring and its card says "Monday, Aug 17 · Not logged", with Do this today, as the demo's missed day (`RunProgress.isNotLogged(plannedOn:)`, the one place that says so, which Home's This week reads too; Ben, 2026-11-30). Segment 5 adds the done mark to `WeekStripDay.Mark`, the done card to `WorkoutDayCard`, and "none was logged" to that function; the design's rule for this tab is that a circle is that day's session, ticked whatever day it was done on (workout-decisions turn 6a), which is not Home's rule.
- **Start Workout and Do this today start nothing yet** (`WorkoutModel.start()`): the buttons are drawn and a tap does nothing until segment 5 gives them the live workout.
- **With no day to show, the tab shows the card Home shows** (`WorkoutContent.Body.card`): No Active Program with no program (workout-decisions turn 9g), the paused card while the run is paused (nothing is due, whatever the day), Up next once it is past its last week. Which one is `TodayCard`'s own rule. What the card's button does is the app's wiring (`AppModel`): Choose a program selects Home and opens Programs, which is pushed over Home; Resume program is Home's write.
- **Its title is 28/800 on its own row** under the bar, small and centred in the bar once scrolled (`TabPage`; workout-decisions turns 22 and 23), with the line Home has under its wordmark, which shows under the small title too once it has scrolled away. Nothing rises in when the tab arrives. What changes with the picked day slides in from the side it lies on (`slidesIn`, on views that stay whatever the day, so lists that follow a rest day slide too), and the strip's marker slides to it, quicker than the content (`motion.animation.day-marker`, 170 ms against the side slide's 260: Ben, 2026-11-30). One arrival is not known: Home's Start Workout, tapped with another day picked on the tab, changes the picked day as the tab is selected, and the slide may play as it arrives (on the device list).
- **A day of a strip is drawn once** (`WeekDayCell`, design system): Home's This week and this strip differ only in which letter is lit, today's or the picked day's.

## Pushed screens and motion

- **A pushed screen is built on `PushedPage`** (`Screens/DesignSystem/`): the scroll view, the small title in the bar (17/700), the large one (28/800) that a pull down brings in, the content-top, the section's gap its content stops above what is pinned under the page (the tab bar, the preview's Start), and the bar's soft edge. A screen gives it a title and its content with the content's own side padding; it never sets a navigation title or a content-top itself. The one exception is a view shown in the page's place that does not scroll (Programs' failure view), which sets the system's inline title on itself. How much of each title shows is `Core.TitleReveal`, the demos' own arithmetic. The page is kept at rest, the large title just out of sight, until it is first moved (a finger, or a tap on the status bar), and until then its titles are drawn as at rest. A scroll view cannot be told where to start, a request made while it arrives can be lost, and its reports cannot be counted: read `follow` in its file before changing any of it.
- **What plays when a screen arrives goes through `Arrives`.** It tells its content it has not arrived until it first appears, so the motion plays once a visit (a push, not a return), and with the app's animations off it has arrived from the start. SwiftUI's own animations run whatever UIKit's switch says, so an arrival built any other way is caught mid-way by a picture: when `Arrives` did not ask that switch, four pictures failed. `risesIn(order:)` and the week bars (`BlockBars`) are built on it.
- **The week bars grow only on a program's own screen** (Ben, 2026-11-30): `BlockBars(growsIn: true)` on the preview's and the overview's top card. On a card in a list (Programs, Home) they are in place from the start. Motion belongs to the screen that is about the thing, not to a list of it.
- **The week bars are true to scale** (Ben, 2026-11-30): every week's bar has one width, and a block's name never sets one (`Core.BarGroups`).
- **A block's name is under its own bars or not drawn** (Ben, 2026-11-30, issue 131), wherever a program is drawn as its weeks (`BlockBars`, `BlockColumns`). For each block: its full name, starting under its first bar, when that is no wider than the block; else its short form, in the same place, when that fits; else nothing. Never cut, never past the block's end, never under another block's bars. A short form is the program's to state, by hand, for each block (`Program.Block.shortName`: Hyp, Str, Rlz in Ben's), and is never made from the name; a block with none goes from its name to no name. The view measures each form and `Core.BarGroups.names(widths:)` chooses, so the rule has Mac tests; `BlockNames` draws the form chosen whole and the others not at all.
- **Motion that answers a tap** (a switch's slide, a week opening, a card pressing in) runs under `-UITest` too: no picture meets it, and a journey waits it out.
- **A card that opens something shows its press for a least time** (`CardPressStyle`, `Core.PressHold`, `motion.duration.press-hold`; Ben, 2026-11-30). A tap inside a scroll view is pressed and let go in the same millisecond (measured on the simulator), so the style holds the press itself, counted from when the press began to show, and the tap's action never waits. The wait is a task the style keeps, not the view's own `.task`: that one is stopped when a push takes the screen out of sight, and the card stayed pressed in. **Why a quick tap still showed nothing on the phone** (Ben's second review, 2026-11-30; measured on the simulator with a log of every frame the press drew): iOS says a quick tap inside a scroll view is pressed only as the finger lifts, in the same millisecond as the release and as the push, so the press began when the push did; its first frame was drawn about 100 to 330 ms later, behind the push's own work, and the snappy spring had reached about 98.1% when the 150 ms ran out, while the pushed screen slid over the card. A hold showed it because iOS says a held card is pressed after about 150 ms, before any push. What could make it seen is in the lab's Card press exhibit (`lab.press`): how deep, how long, snapping in, a dim, and showing the press when the finger lands (`FingerProbe`, a touch probe that recognizes nothing). `CardPressStyle()` is the tokens' until Ben picks.
- **A card that replaces another fades in** (`fadesIn(on:)`, 240 ms): Home's top card, when `HomeModel.topCard` changes. That value says which card is on top (no program, Today in a program by its id, the paused card, Up next, a failed read) and does not change with the day alone: a workout day and a rest day are the same card. A new state of Home's top card is a new case there, or it will not fade. It does not play when the screen first appears, so no picture meets it. The modifier sits on one view that holds whichever card it is: a card that is inserted has no change to answer.
- **A tab is built on `TabPage`** (`Screens/DesignSystem/`): the large title in the page on its 52 pt row (Home's is the wordmark) with the line under it (`subheader`: where the run is), the small one at the bar's centre once the large one has scrolled under it, the same line under the small one once the page's own has scrolled away too (Ben, 2026-11-30; it is never read twice), the bar's soft edge, and a section's gap under the last card. The two fades are `Core.TabTitleReveal`, the Home demo's arithmetic. A screen gives the page its title, its small title, the line and its content; it sets no title row and draws no line of its own. Home's small wordmark is 20 pt (`size.wordmark-small`; the README's is 17). The title and its line rise in as one when the page is told it has not arrived (`hasArrived`: Home's). It reads where the page is at every scroll report and again when the page comes to rest, since a report can be lost. The bar is set inline: left on automatic, a bar with something at its centre keeps a row for the system's large title, and the page starts 52 pt lower. The small title is in the accessibility tree while it is clear: a journey finds the large wordmark inside the scroll view.
- **Home's cards rise in when Home arrives** (the wordmark and its line, Today, This week, Program; home-decisions turn 30). Once a launch: Home is one `Arrives`, and each card rises on its word (`rises(order:when:)`). A card with an arrival of its own (`risesIn(order:)`) would rise again whenever it was inserted, as This week and Program are when a program is started; on a change of state only the top card moves, with its fade. The Program card's columns are in place from the start, as every bar off a program's own screen is.
- **A card that comes and goes at the top of a page grows open** (`GrowsOpen`, `Screens/DesignSystem/`): the overview's paused card. Its height opens and closes over 350 ms, the card fading in after and out before, and what is under it moves with it without being animated itself, so what changes there in the same moment (the week's bar, Ends) changes at once. It is a layout whose own number is animated, and it keeps the last card it showed, unseen, to draw while it closes: a `Transition` grew open and then went in no time on removal, with the app's animations on or off. It is still in a picture: nothing plays until its item changes.
- **Every value is a token.** A timing, a distance or a scale is in `design/tokens.json` under `motion`; a delay is written from tokens (`Tokens.Motion.rise.delay(…)`).
- **Watching a motion on the simulator.** `make frames STATE=<state>` with the simulator's slow animations on shows an arrival, under the app's own launch zoom. A recording made while a UI test drives the app dropped every frame of a push on a busy Mac, and a UI test's `tap()` returns only when the push has ended, so its own screenshots start too late. How a motion feels is judged on the phone ("Device lab").

## Device lab

A screen in Debug builds where Ben tries a few values of one token on his phone and says which he wants (issue 96). Use it for anything only a phone can judge: a spring, a timing, a haptic.

- **Opening it.** `make device STATE=lab.motion` installs the app and opens the lab at the Motion exhibit (`make run STATE=lab.motion` on the simulator). On the phone, away from the Mac: press and hold the APEX wordmark on Home. Swipe the sheet down to close it.
- **What is in it.** The lab lists its exhibits (`LabExhibit`). An exhibit shows real moments from the design and a control over one `LabTrial` or more: the values to try, starting on the token's own (or, for what has no token, on what the app ships). Motion (`lab.motion`): a row's snap back. Card press (`lab.press`): Programs' cards in a list that scrolls, each pushing its real screen, pressed with the values on trial. Every other value is the tokens'.
- **Adding a device check.** A new kind of thing is a `LabExhibit` case and its screen in `Screens/Lab/`. A new value on an exhibit is a `LabTrial` with its candidates in `ScreenModels/Lab/LabTrial.swift`, never numbers in a view. To animate with a tried value, the token generator gives every spring `Tokens.Motion.<name>Bounce` and `Tokens.Motion.<name>(bounce:)` in Debug builds; another kind of value needs the same from `scripts/generate-tokens.swift`.
- **Debug only.** Every file in `Sources/ScreenModels/Lab/` and `Sources/Screens/Lab/` is wrapped whole in `#if DEBUG` (`LabDebugOnlyTests` checks each file's first and last line), and each use outside sits in an `#if DEBUG` block, which nothing checks. No Release build runs in CI: after changing the lab's wiring, build Release once (`xcodebuild build -configuration Release … CODE_SIGNING_ALLOWED=NO`).
- **Not a designed state.** The lab has no mock, so no `DesignedState` case, no picture and nothing in `design/states.json`. Its logic has Mac tests. One journey step holds its way in by hand.
- **When Ben has picked:** change the number in `design/tokens.json`, `make generate`, add a row to `design/README.md` under "Decided on the phone", and close the issue that asked.

**Installing on the phone** (first done on 2026-11-27, Ben's iPhone 16 Pro, over the local network). Signing is automatic (`Signing.xcconfig`, `-allowProvisioningUpdates`) and that day nothing was asked of a person: the phone was already paired with this Mac, and the app opened without a prompt. On a phone that is new to this Mac or to this developer account, a person has to: plug it in, unlock it and tap Trust; turn on Developer Mode (Settings › Privacy & Security); and, if the app will not open, trust the developer under Settings › General › VPN & Device Management. The phone must be unlocked for the launch.

## Keeping it fast

- Time is judged on Ben's Mac, per test (issue 101). There the same test takes the same time from run to run: the journey took 7.8 to 10.4 s in ten runs in a row with other work on the Mac, and 7.0 to 7.3 s in 8 of 10 before it opened Programs. CI's runners do not: the same journey took 8 to 36 s there, and once 132.8 s. So CI runs no simulator test and judges no time.
- Two limits, in `scripts/test-times.py`: a journey may take 20 s; a picture test 2 s for each state it draws, counted as the reference images of its class, so the limit is on a screen's average state and one slow state can hide among quick ones. Today the five journeys take about 10 s, 15 s, 13 s, 13 s and 16 s; the Home picture class about 2.7 s for three states, Programs' 1 s for one, the preview's 3.7 s for four, the overview's about 5.5 s for six, a session's preview about 1 s for one, and the Workout tab's about 3.6 s for four.
- Every simulator run prints the report: the total, how many passed, and the five slowest tests with their limits. The total has no limit; it is printed so that growth is seen.
- A run is never green when no test ran, a test did not pass or was skipped, or a test is over its limit. That holds for every run, and `make gate` then posts a failure.
- Over a limit: speed the test up, split a journey that walks two flows, or move the behaviour to a Mac test. Changing a limit needs Ben.
- Keep the simulator booted: a test run boots it after its build and leaves it running, because a run that finds it shut down takes longer (about 10 s on Ben's Mac).
- **A simulator test run waits its turn** (Ben, 2026-11-30; `scripts/mac-turn.sh`). Several checkouts work on this Mac at once, and a build or a test run beside a timed run makes its tests slower through no fault of the code. So build, run `make fast` and start a simulator run whenever you like, in any checkout, and never arrange turns by hand:
  - **One simulator test run at a time on the Mac**, across every checkout, for every target that runs simulator tests (`affected`, `retest`, `gate`, `gate-tests`, `steady`, `snapshots-record`). A second one waits before its `xcodebuild` build and says whom it waits for every 15 s: `mac-turn: waiting for another simulator test run to end (gate in <checkout>, pid 123 since 07:59:27) · 15 s so far`. It waits for as long as that run lives, with no cap: the lock is held only by a live process. Killing the pid the line names frees the lock, and so does that run dying any other way; an `xcodebuild` it leaves running is then seen by the next run's wait for calm.
  - **Then it waits for a calm Mac**, after its own build and boot and just before its tests (before each run of a `steady`): the CPU 60% idle or more, and no other `xcodebuild` running. It reads over 2 s, so a run on a calm Mac pays 2 s; while it waits it reads every 5 s and says what it read.
  - **After 120 s it goes ahead** and says the Mac was busy. Nothing else changes: a test over its limit is still not green, because the limits are Ben's.
  - **A run marked BUSY that failed only on time limits may be run again, once** (Ben, 2026-11-30, asked "may a test run that was marked BUSY and failed only on a time limit be repeated once?": "Yes"). All of these must hold: the run went ahead marked BUSY, that is, the cap on the wait for calm was reached; every test passed; and its only failures are tests over their time limit. The time report then ends with `BUSY and only over time limits: this run may be repeated once (Ben, 2026-11-30). A repeat is never repeated.` Nothing repeats it by itself: the worker decides, runs the same target again, and reports both runs with their `mac before the run:` lines. `make gate` posts the repeat's result on the same commit, as it posts any run's. Never run again: a test that failed for any other reason, a run not marked BUSY, and the repeat itself, whatever it says. The script does not know a run is a repeat (its log holds no commit), so the line is printed for any run that qualifies; the count of one is the worker's to keep. The limits do not change.
  - **The reading is printed under the time report and logged**, so no one notes `uptime` by hand: `mac before the run: CPU 85% idle, load 2.10 · calm`, or `… · calm after a wait of 35 s`, or `… · BUSY: not calm after a wait of 120 s`. Quote that line beside any time you report. The load average is in it for comparison with older notes and is not judged.
  - **What it cannot see:** a build or a `make fast` that starts in another checkout after the tests have begun. `make build` and `make fast` wait for nothing, on purpose. Nor does what a simulator target does before its script starts: `make generate` (the token generator and XcodeGen, a few seconds) runs at once in a checkout that is about to wait. `make affected` works out what to run twice, once before its turn and once when it has it, and says so both times. A slow test in a run that began calm may still be the Mac's.
  - **The numbers are Ben's to change** (`CALM_IDLE`, `CALM_CAP` and the two reading lengths, at the top of the script). Measured on his Mac on 2026-11-30, an M4 with ten cores, reading every 2 s for forty minutes while three checkouts worked:
    - On a quiet Mac (no `xcodebuild`, load under 5; Ben at it, dictating) the CPU was 64% idle or more in 95% of 217 readings, 86% at the middle.
    - A simulator's first boot and run in a new checkout left it 0% idle for two and a half minutes, twice. Every reading was under 60%.
    - The CPU alone misses about half of the rest. While another checkout only built, 66% of readings were under 60%; during its `make fast`, 52%; during its warm test run, 43%, with 70% idle at the middle: a warm run leaves the CPU as idle as a quiet Mac does. A `make fast` sat at 71 to 87% idle for its first ten seconds, then at 0%. The slowest journey, started at 69% idle beside two other checkouts' `xcodebuild`, took 24.4 s. So a running `xcodebuild` is read too.
    - The load average answers too slowly to judge by: 2 s after a warm run ended the CPU was 80% idle and the load 41; after a cold run the CPU was back over 60% in 46 s and the load under 5 in four minutes.
    - What the wait buys, on the same code that morning, with two other checkouts building and testing: the slowest journey (15.1 s on a quiet Mac) took 24.4, 21.8, 19.7 and 17.7 s in four runs that did not wait, two of them over the limit; in two whole gates that waited 58 s and 35 s for another checkout's `xcodebuild` it took 16.1 and 15.9 s, and the gates 72.6 and 73.1 s of test time against 72.0 s on a quiet Mac.
    - The cap is 120 s because one command in another checkout is over by then (a warm `make ci-checks` is 69 to 98 s); a longer wait holds up every run queued behind it.

## Definition of done

**A task is done** when:
1. the app builds (`make build`),
2. `make fast` passes,
3. lint and format are clean (`make lint`),
4. for a task that touches a screen, `make affected` is green,
5. for anything visual, the hand-off lists the image paths the agent actually opened. For a designed state that includes its `make compare` image.

**A branch is done** when `checks` is green on its pull request, `mac-gate` is green on its head commit, and the second agent's review has passed.

Anything not checked is stated plainly in the hand-off ("didn't verify X because Y").

## Merging

A pull request merges without Ben when all of these hold:

1. Both results are green on the pull request's head commit: `checks`, from CI, and `mac-gate`, from Ben's Mac. Neither is re-run until it passes by luck. The one exception is Ben's, of 2026-11-30: a simulator run that went ahead marked BUSY and failed only on time limits may be run again, once ("Keeping it fast" has the conditions). A pull request that shows only one of them is not green.
2. The second agent's review has passed.
3. The hand-off lists the images the agent opened, and states plainly anything it didn't verify.

It merges with a merge commit and the branch is deleted. While CI runs, the next segment may start on top of the open branch.

`mac-gate` is the simulator tests' result. `make gate` posts it, on Ben's Mac, for the commit that was pushed: push, then run the gate. A later push needs the gate again, since the result belongs to one commit. A session that is not on Ben's Mac cannot post it: its pull request waits until a session on the Mac has checked out that commit and run the gate. Nothing in GitHub's settings requires either result; this rule is what holds a merge.

What still waits for Ben:

- Any change to lint config, hook config, test tolerances or the time limits. That pull request stays open until he says yes.
- Anything that touches production: the Worker, its database, secrets.
- Force-pushes and anything that rewrites `main`. Never done.

## When the mock doesn't cover it

Build what the design rules imply and keep going. A worker lists the gap, with the default it took, under NEEDS BEN in its report to the lead; the lead files the GitHub issue labelled `needs-ben`. The same goes for anything only Ben can judge, such as how a motion feels on the phone. Work never waits on the answer.

## Hard rules

- Lint config, hook config, test tolerances and the time limits change only with Ben's OK. Never widen a threshold to make something pass.
- `mac-gate` is posted by `make gate` and by nothing else. Never post a commit status by any other means, and never run the gate with a stand-in for one of its tools. This rule is what holds: Ben's token can post from any shell, and the Bash guard (`scripts/hooks/guard-status-post.sh`) only blocks the plain command in Claude Code.
- Never hand-edit the generated `.xcodeproj` or any `Generated/` file; change the source (`project.yml`, `design/tokens.json`) and `make generate`.
- Colours, type and animations only from the generated tokens; lint rejects raw ones in `Screens` outside `DesignSystem/`. Spacing and radii too: no bare layout number where a token exists, and a measurement with no token is a named private constant that cites its design source.
- `design/export/` is never edited by hand; `design/export/APEX README.md` is the design system and `_ds/` is stale. `design/export/CLAUDE.md` came with the export: its design rules hold here, its instructions for recording decisions are for the design tool and are not followed in this repo.
- Only options stamped Locked count; the highest turn wins; where a demo and a Motion tile differ the tile is right. What Ben has said since wins over all of them, Locked included: read `design/README.md`, "Decided by Ben" (a week opens on the day its program says, Sunday for his) and "Decided on the phone" (before building any motion).
- No shadows.
- Never bypass git hooks: no `--no-verify`, no `git commit -n` (or any short-flag cluster containing `n`), no `-c core.hooksPath=…`. The Bash guard blocks these, and any Bash command whose non-message text contains them. If the pre-commit hook fails, fix the cause; never skip it.
- Every new piece of logic gets unit tests; every bug fix gets a regression test.
- iPhone, portrait, dark only, English only. No `#available` branches (iOS 27 minimum).
- No accessibility work: no VoiceOver labels, Reduce Motion paths, Dynamic Type handling or audits. An accessibility identifier is added only where a journey needs one.
- One pull request touches one side. Nothing under `apex-rn/` changes in an iOS pull request.
- Swift 6 language mode, Approachable Concurrency. Banned: `Task.detached`, `@unchecked Sendable`, disabling concurrency checking.
- `package` access between package modules; `public` only for what the app or tests use.
- User-facing copy uses middots (" · ") and never em dashes.
- Log with `os.Logger` (subsystem `com.cadre.apex`, category = module); never `print()`. `try?` only with a comment saying why.
- One primary type per file. Inject collaborators; no singletons. Protocols only at real seams.
- **Everything outside the app is reached through a gateway** (Ben, 2026-11-29: "This is foundational"). A third-party package, or a framework that reaches a system outside the app (the database library, iCloud, Cloudflare, Whoop, crash reporting, a charts library, the Live Activity framework), is imported in exactly one module or folder. That place puts a protocol or a component of our own in front of it, and the rest of the app uses only that: nothing else imports the dependency or names its types. The reason: what is plugged in behind the gateway (another database, another server, another library) can then change without the rest of the code changing, and its logic never leaks into the app. The gateway is built with the first use, not later. SwiftUI is the exception, and stays inside `Screens`.
  - The check denies by default: `scripts/gateways.txt` lists every module the app's Swift imports, and `make lint` (`scripts/check-gateways.py`) fails on an import of anything it does not list. A module is `free` (the Swift and Apple basics any module may use, our own modules, and SwiftUI and UIKit, which `no_ui_imports_in_mac_modules` holds to `Screens`), or held to the places on its line (a gateway; the test frameworks in tests; `Store` itself, which only the app, the fixtures and the tests import), or listed with `-`: known to be coming, and not importable until its place is named. A framework that reaches outside the app is never `free`. A re-export (`@_exported import`) fails anywhere.
  - What the check cannot see, and review must: a dependency's type handed on through its gateway's own public or `package` API (a gateway's tests reach its internals with `@testable import`); anything a `free` module holds, so a system reached through Foundation (a server through `URLSession`, `UserDefaults`, iCloud's key-value store) has no import to hold; an import written to hide (behind a block comment, in backticks); a folder that is a symbolic link; the tools under `scripts/`, which are not the app; a module wrongly listed as `free`.
- Third-party packages are pinned with `exact:`.
- Periphery suppressions are per declaration (`// periphery:ignore - <reason>`), never file- or config-wide.

## Read next

- The approved design: `docs/superpowers/specs/2026-11-27-ios-agentic-foundations-design.html` (repo root)
- Where the work stands: `docs/superpowers/handoff.md` (repo root)
- The design folder, and what to do when a new export arrives: `design/README.md`
