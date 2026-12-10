# APEX native

A personal strength training app for iPhone. iOS 27 minimum, SwiftUI. One user. Run every command as `make -C apex-ios <target>` from the repo root.

## Before you touch X, read Y

This file is the core: every session reads it. The rules of each screen and layer are in an area file under `docs/areas/`, moved there word for word. Read the row for the screen or layer you change, and no other. A note that names a section of AGENTS.md no longer here ("Data", "Home") means the file in its row.

| Before you touch | Read | Was | Size |
|---|---|---|---|
| The store: any change to the store, a migration or a query | `docs/areas/data.md` | "Data" | 20.5 KB |
| A program's preview or its overview | `docs/areas/programs.md` | "A program's two screens" | 10.4 KB |
| Home | `docs/areas/home.md` | "Home" | 12.0 KB |
| The Workout tab, the live workout, Workout complete, the lock-screen card and Dynamic Island, the rest-over banner | `docs/areas/workout-tab.md` | "The Workout tab" | 17.6 KB |
| History | `docs/areas/history.md` | "History" | 2.3 KB |
| Calendar | `docs/areas/calendar.md` | "Calendar" | 3.3 KB |
| Session detail | `docs/areas/session-detail.md` | "Session detail" | 4.4 KB |
| Program summary | `docs/areas/program-summary.md` | "Program summary" | 4.8 KB |
| The Program review | `docs/areas/program-review.md` | new | 3.1 KB |
| The Progress tab | `docs/areas/progress.md` | "Progress" | 3.8 KB |
| Exercise detail | `docs/areas/exercise-detail.md` | "Exercise detail" | 9.9 KB |
| All exercises | `docs/areas/all-exercises.md` | "All exercises" | 2.6 KB |
| Settings | `docs/areas/settings.md` | new | 2.2 KB |
| The backup: copies in iCloud Drive, when they are made, keeping, restore | `docs/areas/backup.md` | new | 3.6 KB |
| A pushed screen, a tab's page (`TabPage`), a card, its press or anything that grows open, or any motion | `docs/areas/pushed-screens-and-motion.md` | "Pushed screens and motion" | 10.9 KB |
| The device lab | `docs/areas/device-lab.md` | "Device lab" | 6.2 KB |
| A journey: a new one, or a step in one | `docs/areas/journeys.md` | part of "Where tests go" | 3.9 KB |
| The Mac's turn and the wait for calm (`scripts/mac-turn.sh`), the gate-turn lock, a time limit, a run's time | `docs/areas/keeping-it-fast.md` | part of "Keeping it fast" and "Where tests go" | 10.3 KB |
| A make target's behaviour, the run log, a package's version | `docs/areas/commands.md` | "Commands", in full | 6.0 KB |
| CI's workflow (`ios.yml`, `main-run`) | `docs/areas/ci.md` | part of "Merging" | 1.7 KB |
| TestFlight: the upload workflow, its signing, its secrets | `docs/areas/testflight.md` | new | 3.6 KB |
| A new dependency or framework import, an outside system reached through Foundation (`URLSession`, `UserDefaults`, iCloud), `scripts/gateways.txt`, a review for gateways | `docs/areas/gateways.md` | part of "Hard rules" | 1.5 KB |
| A file or folder the short map does not name | `docs/areas/map.md` | "Map", in full | 12.0 KB |

## Map

Paths are under `apex-ios/` unless they start with `/`, the repo root. Every file and folder: `docs/areas/map.md`.

```
AGENTS.md  CLAUDE.md            the core of the iOS rules (this file); @AGENTS.md plus Claude-only notes
Makefile                        the only entry point
project.yml  Package.resolved   XcodeGen source of the generated (gitignored) Apex.xcodeproj; the package pins
Signing.xcconfig                bundle IDs, names and icons of APEX and APEX Dev ("Two apps")
App/                            @main and the app icons
Widgets/                        the widget extension (lock-screen card, Dynamic Island); the only place naming WidgetKit
Packages/ApexKit/Sources/       Core, Training, Store (the only module that knows SQL or GRDB), ScreenModels (one
                                model per screen: all behaviour), TestSupport (DesignedState, fixtures), Screens
                                (SwiftUI, iOS-only; DesignSystem/ and its Generated/). Lab/ folders: Debug only
Packages/ApexKit/Tests/         Mac tests, one target per Mac-buildable module
SnapshotTests/  UITests/        the pictures (references in __Snapshots__/); the journeys
design/                         Ben's design export (export/), tokens.json, states.json, mocks/ (design/README.md)
scripts/                        what the Makefile runs, tests/, hooks/, gateways.txt, test-map.txt
docs/                           areas/, specs/, plans/, decisions/, roadmap.md
/.claude/settings.json  /.github/   the hook wiring; CI
```

## Commands

`make` is the only entry point. Run `make setup` once per checkout. Each target in full: `docs/areas/commands.md`.

| Command | Does |
|---|---|
| `make generate` | `Generated/Tokens.swift` from `design/tokens.json`, then `Apex.xcodeproj` from `project.yml` |
| `make build` | the app for this checkout's simulator |
| `make fast` | Mac tests, no simulator. The loop agents live in |
| `make retest ONLY="<Target/Class[/test]> …"` | the named simulator tests, no build; refuses when the sources changed since |
| `make affected` | builds once, runs the simulator test classes the branch's changes touch |
| `make gate` | every simulator test, then posts `mac-gate` on the pushed commit; posts nothing unless the tree is clean and HEAD is pushed. Takes no variables. On Ben's Mac only |
| `make steady ONLY="<Target/Class[/test]>"` | the named tests `RUNS` times in a row (default 10): what a new journey passes |
| `make snapshots-record` | rewrites each failing or missing reference (`ONLY=`); exits non-zero, so `retest` after it |
| `make compare STATE=<name>` | `build/compare/<name>.png`: the state's picture beside its mock |
| `make lint` · `make format` · `make unused` | SwiftLint, swift-format and the gateway check · apply swift-format · Periphery |
| `make mocks` · `make design-import ZIP=` | the mocks from `design/states.json` (Chrome, the network, never CI) · a new export |
| `make run` · `make device` · `make device-release` | APEX Dev on this checkout's simulator · on the paired iPhone; `STATE=<name>` opens a state · APEX on the iPhone |
| `make ci-checks` · `make test-scripts` · `make test-hooks` · `make test-lint` | what CI's `checks` runs · the bats and lint-rule tests |

Every simulator test run waits its turn on the Mac ("Keeping it fast") and ends with a time report. CI runs no simulator test: they run on Ben's Mac, and `make gate` puts the result on the pull request ("Merging").

## Module dependencies

| Module | Depends on |
|---|---|
| `Core` | nothing |
| `Training` | `Core` |
| `Store` | `Core`, `Training`, GRDB |
| `ScreenModels` | `Core`, `Training` |
| `TestSupport` | `Core`, `Training`, `Store`, `ScreenModels` |
| `Whoop` | `Core`, `Training` (WHOOP's gateway: the app alone imports it) |
| `Screens` | `Core`, `ScreenModels`, `TestSupport` |

A module exists only once it has code. `Screens` takes `TestSupport` for its previews, and the app for `-State`; a Release build ignores that flag.

`ScreenModels` and `Store` never depend on each other: both depend on `Training`, which defines the storage protocols (see `docs/areas/data.md`). `scripts/gateways.txt` holds both directions.

## Two apps

Ben, 2026-12-01: "what happens if we want to develop a new feature and the only database we have is my actual prod data?" Two apps on his phone, set in `Signing.xcconfig` alone:

- **APEX** is the Release build: bundle ID `com.cadre.apex`, the plain icon (`AppIcon`). His real data will live in it once he switches (segment 17, `docs/roadmap.md`). `make device-release` installs it (pick A, 2026-12-08); TestFlight gets it when Ben asks, APEX Dev after every merge (`docs/areas/testflight.md`).
- **APEX Dev** is the Debug build, what `make run`, `make device`, the pictures and the journeys build: bundle ID `com.cadre.apex.dev` (its widget extension `com.cadre.apex.dev.widgets`), the name "APEX Dev", the icon marked DEV (`AppIconDev`). A bundle ID has its own container, so APEX Dev has its own `apex.sqlite` and can never open APEX's. Its database is filled with sample history, or emptied, from the device lab.
- **Nothing names the bundle ID but `Signing.xcconfig`.** `make run`, `make device` and `make frames` read it from the app they install; the UI tests launch their target; the Live Activity and the rest banner ask the system, which knows the app. Logging's subsystem stays `com.cadre.apex` in both.
- A developer signing with another team sets `APEX_BUNDLE_ID` in a gitignored `Signing.local.xcconfig`; the Debug build's ID follows it with `.dev`.

## Launch flags

Debug builds only, so APEX Dev only; a Release build ignores them. Parsed in `Core/Launch/LaunchOptions.swift`.

| Flag | Does |
|---|---|
| `-UITest` | no animations (UIKit's are switched off, and what arrives with motion is in place from the start: `docs/areas/pushed-screens-and-motion.md`), and the database is `uitest.sqlite`, the UI tests' own, beside APEX Dev's `apex.sqlite`: a UI test never opens the data he tries things on, and no Debug build opens APEX's ("Two apps") |
| `-FreshData` | with `-UITest` only: that database is removed before it is opened, so the app starts from nothing. Alone it does nothing: no flag removes the real database |
| `-State <name>` | opens the app in a designed state (`make run STATE=`), or with the device lab open at an exhibit (`lab.motion`). An unknown name stops the app with a message listing the known ones |
| `-Maxes` | with `-UITest -FreshData` only: the fresh database starts with 200 lb for every main lift, so Start asks for no est. 1RM (only `StartAsksJourneyTests` walks the ask) |
| `-RunTwoDaysAgo` | with `-UITest -FreshData` only: the fresh database starts with a run two days back and no Pain after, so Home's check-in asks about it (`CheckInJourneyTests`) |
| `-Running <program id>` | with `-UITest -FreshData` only: the fresh database starts with that program running from today, so only Start's own journeys walk Start |
| `-Today <yyyy-mm-dd>` | with `-UITest` only: the app's one clock is moved by whole days to that day, the time of day real (`LaunchClock`). Every journey's launch passes Thursday 2026-08-20 (`JourneyDay`) |
| `-Weight lb\|kg`, `-Distance mi\|km` | the real app stores that units setting at launch, and it stays until a flag or Settings changes it. A value that is no unit is ignored |

## Import line

Only `Screens` imports SwiftUI or UIKit, among the modules; the app's entry (`App/`) and the widget extension's (`Widgets/`, whose `Widget` types are SwiftUI's) do too. Every other module builds for macOS, so its tests run in `make fast`. Two checks hold the line:

- The `no_ui_imports_in_mac_modules` lint rule rejects either import, in any spelling, in every module but `Screens`. It goes by path and names no modules, so a new module is covered from its first file.
- The Mac slice (`make fast`, also in CI) compiles for macOS every module the `Fast` scheme's tests reach, so UIKit or an iOS-only API fails to build. SwiftUI compiles on macOS: only the lint rule catches that one.

A new test target must be added to the `Fast` scheme in `project.yml` (`ScreensTests` is the one exception: it runs on the simulator). `make fast` fails until it is.

## Where tests go

- **Mac tests prove behaviour:** every rule, state change and edge case, through the screen models and domain logic. They run in `make fast`, in milliseconds each.
- **Pictures prove appearance:** one image per designed state, on the simulator. About 0.9 s each.
- **Journeys prove wiring:** the real app, launched, with a real database on disk, moving between screens, killed and restored. There are nineteen; what each walks and its time: `docs/areas/journeys.md`. A journey asserts nothing that depends on the day it runs: on a Saturday Ben's programs rest. So every journey runs on the same Thursday (`-Today`), and Today is still found by its identifier (`home.today`), never by a session's name.

A behaviour is tested through its screen model on the Mac, never by a journey.

Storage is never faked: a model's tests use the real store in memory (`Store(.inMemory)`), and a designed state reads its records back from one (`TestSupport/Fixtures.swift`). Another conformer of a storage protocol is written only for what the real store cannot be made to do (a read or a write that fails): `Tests/ScreenModelsTests/FailingStorage.swift`, the real store until it is told to fail. Every model that reads has a Mac test that a failing read gives `.failed` and not its empty state, and a journey fails when it sees "Could not read your data". The failure's screen is not a designed state, so it has no picture.

Journeys are welcome (Ben, issue 101: "quite powerful tests"). One journey for each real flow, one launch walking it, from a known database: its first launch passes `-FreshData`, and a launch after a kill passes no data flag (only `-Today`, which `launchApp` passes every time). A new journey passes `make steady` ten times in a row before it merges, with the ten times in the pull request. A flaky journey is a bug, fixed that day, never re-run until it passes (but for the BUSY repeat in "Keeping it fast"). The rules in full: `docs/areas/journeys.md`.

Which run, when: `make retest` while fixing one test, `make affected` at the end of a task, `make steady` for a new journey, `make gate` after the push and before a merge. What each took: `docs/areas/keeping-it-fast.md`.

Simulator tests are XCTest classes; Mac tests use Swift Testing. A UI test launches with `launchApp()` (`-UITest`) and waits for a condition with `appears(within:)`, `disappears(within:)` or `satisfies(_:within:)`, never for a fixed time.

## Designed states

A state Ben designed has one name, such as `home.noProgram`. `design/states.json` maps the name to its demo page and what reaches it: `clicks`, the demo's switches outside the phone, then `taps`, what a finger would tap inside it (a tab, a row that opens a sheet, the ••• button), each by the text it shows or, for a control that shows none, by what it draws (`design/README.md`, "Reaching a state"). `make mocks` writes `design/mocks/<name>.png`: 390 × 844 points at 3×, with the demo's CSS animations at their end. The simulator is 402 × 874 points, so mock and app are compared side by side, never pixel-matched.

The Swift side is `DesignedState` in `TestSupport`: one case per state, with the same name, that builds the `AppModel` the mock shows. That one value drives `make run STATE=`, the state's picture and its preview. To add a state:

1. Add it to `design/states.json` and run `make mocks`.
2. Add the `DesignedState` case and its `appModel()`. `make fast` fails until the state has a mock image and its screen has a picture test class.
3. A new screen adds `SnapshotTests/<Screen>PictureTests.swift`, one test that calls `SnapshotHost.assertStates(ofScreen:)`, and its rows in `scripts/test-map.txt`. A new state on an existing screen needs no test change.
4. `make snapshots-record`, then `make retest ONLY=ApexSnapshotTests/<Screen>PictureTests`, then `make compare STATE=<name>` and open the image.

A reference is `SnapshotTests/__Snapshots__/<Screen>PictureTests/state.<name>.png`, with the dot in the name written as a hyphen. A changed reference is named in its commit with the reason. Record a reference on a freshly booted simulator (`xcrun simctl shutdown "<simulator>"`, then `make snapshots-record`): fresh simulators draw the same picture byte for byte. A picture is compared at a perceptual precision of 0.975 (delta E 2.5: Ben, 2026-12-03, issue 256, `docs/decisions/2026-12-03-picture-limit/`), through `CPUImageMatch` first (its file says why), with the app's animations off, which also holds still what would arrive with motion (`docs/areas/pushed-screens-and-motion.md`). The picture is of the whole window, so a sheet the state has open is in it.

## Keeping it fast

- Time is judged on Ben's Mac, per test (issue 101). CI runs no simulator test and judges no time.
- Two limits, in `scripts/test-times.py`: a journey's steps may take 12 s, its launches not counted (Ben, 2026-12-08, issue 302); a picture test 2 s for each state it draws, counted as the reference images of its class. Each class's time: `docs/areas/keeping-it-fast.md`.
- Every simulator run prints the report: the total, how many passed, and the five slowest tests with their limits. The total has no limit; it is printed so that growth is seen.
- A run is never green when no test ran, a test did not pass or was skipped, or a test is over its limit. That holds for every run, and `make gate` then posts a failure.
- Over a limit: speed the test up, split a journey that walks two flows, or move the behaviour to a Mac test. Changing a limit needs Ben.
- Every test run shuts this checkout's simulator down as it ends, pass or fail (`make shutdown`): a booted one holds 9 to 10 GB, and three left up made the Mac swap (2026-12-03). The next run boots it again, about 10 s. `make run` and `make frames` leave it up for looking: shut it down by hand (`make shutdown`) when done.
- **A simulator test run waits its turn** (Ben, 2026-11-30; `scripts/mac-turn.sh`): one at a time on the Mac across every checkout, then for a calm Mac (the CPU 60% idle or more, no other `xcodebuild`), going ahead marked BUSY after 120 s. Builds, `make fast`, a checkout's setup, `generate` (but as a run's first step), `boot` run by hand and `mocks` wait while a run holds the Mac. Every one of these targets, and every simulator test run, first waits while another checkout holds the gate turn (`scripts/gate-turn.sh`). Build and test whenever you like, in any checkout, and never arrange turns by hand.
- **A run marked BUSY that failed only on time limits may be run again, once** (Ben, 2026-11-30): every test passed and its only failures are over time. The worker decides, and reports both runs with their `mac before the run:` lines. The time report says when a run qualifies, and says so on a repeat too: the count of one is yours to keep. A repeat is never repeated, and the limits do not change.
- Quote the `mac before the run:` line, printed under the time report, beside any time you report.
- How the waits work, what they cannot see, and the numbers (Ben's to change) with their measurements: `docs/areas/keeping-it-fast.md`.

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

**A merge is not checked again on `main`** when its pull request's own `checks` passed (Ben, 2026-12-02, issue 232; to be looked at again after Dec 5). How `main-run` decides, its gaps, and a full run on `main` by hand: `docs/areas/ci.md`.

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
- This file is the core every session loads, and stays under 25 KB (`scripts/tests/agents-core.bats`, in `make test-scripts`). A screen's or a layer's rules go in its area file under `docs/areas/`; a new area file gets its row in "Before you touch X, read Y".
- No shadows.
- Never bypass git hooks: no `--no-verify`, no `git commit -n` (or any short-flag cluster containing `n`), no `-c core.hooksPath=…`. The Bash guard blocks these, and any Bash command whose non-message text contains them. If the pre-commit hook fails, fix the cause; never skip it.
- Every new piece of logic gets unit tests; every bug fix gets a regression test.
- iPhone, portrait, dark only, English only. No `#available` branches (iOS 27 minimum).
- No accessibility work: no VoiceOver labels, Reduce Motion paths, Dynamic Type handling or audits. An accessibility identifier is added only where a journey needs one.
- One pull request touches one side. Nothing under `apex-rn/` changes in an iOS pull request.
- Swift 6 language mode, Approachable Concurrency. Banned: `Task.detached`, `@unchecked Sendable`, disabling concurrency checking.
- `package` access between package modules; `public` only for what the app or tests use.
- User-facing copy uses middots (" · ") and never em dashes.
- **Every number that carries a unit goes through `Measures`** (`ScreenModels/Units/`; README "Units"): weight in lb or kg, distance in mi or km, pace following distance, from the settings in `setting` (`UnitsStorage`). Storage holds pounds and meters. No screen writes "lb" or "mi" itself: `UnitsOnlyThroughMeasuresTests` fails on a unit in a string literal of `Screens` or `ScreenModels` outside `ScreenModels/Units/`.
- Log with `os.Logger` (subsystem `com.cadre.apex`, category = module); never `print()`. `try?` only with a comment saying why.
- One primary type per file. Inject collaborators; no singletons. Protocols only at real seams.
- **Everything outside the app is reached through a gateway** (Ben, 2026-11-29: "This is foundational"). A third-party package, or a framework that reaches a system outside the app (the database library, iCloud, Cloudflare, Whoop, crash reporting, a charts library, the Live Activity framework), is imported in exactly one module or folder. That place puts a protocol or a component of our own in front of it, and the rest of the app uses only that: nothing else imports the dependency or names its types. The reason: what is plugged in behind the gateway (another database, another server, another library) can then change without the rest of the code changing, and its logic never leaks into the app. The gateway is built with the first use, not later. SwiftUI is the exception, and stays inside `Screens`.
  - How `scripts/gateways.txt` and `make lint` hold it, and what review must catch: `docs/areas/gateways.md`.
- Third-party packages are pinned with `exact:`.
- Periphery suppressions are per declaration (`// periphery:ignore - <reason>`), never file- or config-wide.

## Read next

- The approved design: `docs/superpowers/specs/2026-11-27-ios-agentic-foundations-design.html` (repo root)
- Where the work stands: `docs/superpowers/handoff.md` (repo root)
- The design folder, and what to do when a new export arrives: `design/README.md`
