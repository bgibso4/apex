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
  Sources/Core/                shared vocabulary (Day, a calendar day), the launch options, and arithmetic a view
                               needs tested on the Mac (Proportion). Mac-buildable
  Sources/Training/            what a program is: a built-in definition, a run of it, the week a day falls in.
                               Mac-buildable
  Sources/Store/               the database: SQLite on the phone, the source of truth. The only module that knows
                               SQL or GRDB (see "Data"). Mac-buildable
  Sources/ScreenModels/        AppModel and one observable model per screen: all behaviour. Mac-buildable
  Sources/TestSupport/         DesignedState, the Swift side of the state catalog, and fixtures (the mocks' sample
                               programs). Mac-buildable
  Sources/Screens/             SwiftUI views, one folder per screen. iOS-only
  Sources/ScreenModels/Lab/    the device lab's models: LabModel, LabExhibit, LabTrial. Debug builds only
  Sources/Screens/Lab/         the device lab's screens. Debug builds only (see "Device lab")
  Sources/Screens/DesignSystem/             components built on the tokens (Card, Eyebrow, the button styles, …)
  Sources/Screens/DesignSystem/Generated/   Tokens.swift, generated from design/tokens.json
  Sources/Screens/DesignSystem/Generated/Resources/   the wordmark's font and logo mark, copied from design/export
  Tests/<Module>Tests/         Mac tests, one target per Mac-buildable module
  Tests/StoreTests/schema.sql  the schema every migration adds up to: a test compares
SnapshotTests/                 the pictures (ApexSnapshotTests, hosted in the app): SnapshotHost, CPUImageMatch,
                               one <Screen>PictureTests per screen, __Snapshots__/ (the references, committed)
UITests/                       the journeys (ApexUITests): AppJourneyTests, Support/ (launchApp, the waits)
design/                        Ben's design export and what is made from it (design/README.md)
  export/                      the export as imported; replaced whole by `make design-import`
  tokens.json                  the token source, written from export/APEX README.md (and, for a value the demos
                               use that the README does not name, from the demos: issue 95)
  states.json                  the mock side of the state catalog: state name, demo page, switches to click
  mocks/<state>.png            generated reference images, committed
scripts/design-import.py       an export zip to design/export/
scripts/generate-tokens.swift  design/tokens.json to Generated/Tokens.swift
scripts/render-mocks.py        design/states.json to design/mocks/, through mock-frame.html in headless Chrome
scripts/sim-tests.sh           every simulator test run: affected, retest, gate, record
scripts/affected-tests.sh      which test classes a branch's changes can affect, from scripts/test-map.txt
scripts/build-fingerprint.sh   whether the last simulator build still matches the sources (for retest)
scripts/test-times.py          the time report, checked against scripts/gate-ceiling.txt
scripts/compare-snapshot.swift a state's recorded picture beside its mock
scripts/frames.sh              a contact sheet of frames from a simulator recording
scripts/paired-iphone.sh       the iPhone `make device` installs on when `DEVICE` is not given
scripts/tests/                 bats tests for the scripts above and for the Makefile's recipes, and their fixtures
scripts/ci/                    what only CI runs: gate-plan.sh (does the gate run for this event), gate-run.sh (which
                               run passed the gate on a commit's files), and their bats tests
scripts/pre-commit             lint, only when apex-ios files are staged
scripts/pre-commit-wrapper     the git hook `make setup` installs: runs pre-commit, passes on a branch without it
scripts/test-lint-rules.sh     fixture tests for the custom lint rules (lint-fixtures/, lint-negatives/)
scripts/gateways.txt           every module the app imports, and where it may be imported
scripts/check-gateways.py      fails on an import the table does not allow, and on any re-export (in `make lint`)
scripts/hooks/                 Claude Code hooks (see CLAUDE.md) and their bats tests
docs/                          iOS specs, plans (docs/plans/) and the roadmap (docs/roadmap.md)
/.claude/settings.json         the hook wiring
/.github/workflows/ios.yml     CI: the checks job and the gate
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
| `make gate` | builds once, then runs every simulator test: what CI's `gate` job runs. CI adds `ENFORCE=1` (over the ceiling fails) and `MAIN_RESULTS=<main's tests JSON>` (the report shows the change against `main`) |
| `make boot` | boots this checkout's simulator and returns when it has finished booting. Every simulator test run calls it itself, after its build |
| `make snapshots-record` | rewrites each picture's reference that fails or is missing (`ONLY=` narrows it). It exits non-zero, as the library reports recording as a failure: run `retest` after it |
| `make compare STATE=<name>` | writes `build/compare/<name>.png`: the state's recorded picture on the left, its mock on the right |
| `make frames STATE=<name>` | records the app launching into the state and writes `build/frames/<name>.png`, 10 frames a second for `DURATION` seconds (default 2). Needs `ffmpeg` |
| `make lint` | SwiftLint and swift-format, both strict, and the gateway check (`scripts/check-gateways.py`) |
| `make format` | apply swift-format |
| `make unused` | Periphery dead-code scan, over a build of its own in this checkout (`.build/unused/`) |
| `make test-lint` | fixture tests for the SwiftLint custom rules |
| `make test-hooks` | bats tests for the hook scripts and the pre-commit script |
| `make test-scripts` | bats tests for the scripts in `scripts/` and `scripts/ci/`, and for the Makefile's recipes. The mock tests need Google Chrome |
| `make ci-checks` | everything CI's `checks` job runs: generate, a check that the committed generated files match, the test-map check, lint, hook tests, script tests, lint-rule tests, the Mac tests, Periphery |
| `make design-import ZIP=<path>` | replaces `design/export/` from a new export, lists what changed against git, runs `mocks` |
| `make mocks` | renders `design/mocks/<state>.png` for every state in `design/states.json` (`STATE=<name>` for one). Needs Google Chrome and the network; never runs in CI |
| `make run` | build, install and launch on this checkout's simulator. `STATE=<name>` opens it in a designed state |
| `make device` | build, install and launch on the iPhone paired with this Mac (`DEVICE=<name, UDID or serial>` picks one of several). `STATE=<name>` opens it in that state, as `make run` does |

Every simulator test run ends with a time report and appends a line to `.build/test-runs.log`. CI runs them all in its `gate` job: on every pull request, and on a push to `main` unless a run already passed the gate on exactly the same files (`scripts/ci/gate-plan.sh`).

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
- **A protocol in front, owned by the domain.** A screen's model never names `Store`. It takes a small protocol named for what its area needs (`ProgramsStorage`), defined in `Training`; `Store` implements it beside that table's SQL (`Store+ProgramRuns.swift`). In `Training`, not beside the model, because a storage user that is not a screen (a backup, an import) needs a home for its contract too, and the database must not depend on the screens.
- **Ids.** Every record the user creates has a UUID, made by the app when the row is written, so records can be brought together from a backup or another device without two claiming one id. Stored as lowercase text, `0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b`: text reads the same in any tool and in a backup, and one case means one spelling. A column that points at another record has the same shape and declares `REFERENCES` to it (GRDB keeps foreign keys on), with an index.
- **A moment** (a workout started, a set logged, a row made or changed) is stored in UTC in one format, `2026-08-20T14:03:27.123Z`, to the nearest millisecond. One width, so text order is time order. It becomes local time only on the screen.
- **A moment that is something Ben did** (a workout, a set) also stores the IANA time zone it happened in, `Pacific/Honolulu`, in a column beside it: the app can show the time it was where he was, and "which day did this count for" has one answer. No table has one yet; the first that does adds the column and its check.
- **A calendar day in a plan** (a program starts on Monday 3 August) is not a moment and has no time zone. It is a date, `2026-08-03` (`Day.iso`). Storing it as a moment is the off-by-one-day bug.
- **Every table of user data has `created_at` and `updated_at`**, with `CHECK (updated_at >= created_at)`: a restore into a phone holding newer data needs them to tell which copy of a row is newer. A change writes `updated_at = MAX(?, created_at)` with the store's clock (`Store.now`, which a test replaces), so a clock that was ahead when the row was made never gets a later change refused.
- **A clock is not an order.** "Newest" is by `created_at`, then by id so the answer is the same every time; never by the order rows went in, which means nothing once two copies of the data meet. Two rows in one millisecond have no newest, and a phone whose clock was set back makes an "older" row. Nothing that must be right may rest on it: the run the app is on will be the one not ended, once a run can end.
- **Every value goes into SQL through `Stored`** (`Stored.id`, `Stored.instant`, `Day.iso`), in a `WHERE` as much as in an `INSERT`. GRDB given a bare `UUID` or `Date` writes its own format: the table refuses it on an insert, but a lookup, an update or a delete then matches nothing, without an error.
- **Tables are `STRICT`,** and a text column with a shape has a `CHECK` built from the one pattern in `Sources/Store/Stored.swift`. What a check cannot see (a day no calendar has) is reported when it is read (`StoreError.notADay`), never replaced by a guess. A table's statements are written out as SQL in an extension of `Store` named for it; there are no record types.
- **A migration is SQL text**, registered in `Sources/Store/Migrations.swift` as `v1`, `v2`, … and run once, in order. To add one: register `vN`; update `schema.sql` (`MigrationTests` compares); add a test that builds the schema before it (`migrator.migrate(queue, upTo: "v<N-1>")`), adds rows, migrates and checks them; add tests that the table refuses each bad shape.
- **A merged migration is never edited**, nor a pattern in `Stored.swift` that one has used: a database somewhere has already run it, records it by name, and will never run it again. Only this rule and review hold it.
- **A migration reaches the phone only from `main`**, for the same reason: an unmerged `vN` marks the phone's file with that name for good. Two branches that each add the next migration settle the name before either merges.
- **A database a newer build has migrated is refused** (`StoreError.newerSchema`) and left untouched: every checkout's build has one bundle ID.
- **A failure is shown, never passed off as no data** (the phone has no console). A model that reads from storage holds `Loaded<Value>`: what it read, or `.failed(StorageFailure)` with the reason, and nothing in between. A read that fails, or that returns what this build cannot place (a run of a program it does not have), takes what was shown off the screen and puts the failure there (`StorageFailedView`). The same goes for a write: one that fails is never passed off as done. A database that cannot be opened is shown at launch, and the app does not stop.
- **Reads and writes are synchronous** on one connection: each is a row or two, and a screen's state is whole the moment its model exists, which a picture needs. Before a screen with long lists, how a screen learns that data changed goes to Ben.

## Launch flags

Debug builds only; a Release build ignores them. Parsed in `Core/Launch/LaunchOptions.swift`.

| Flag | Does |
|---|---|
| `-UITest` | no animations |
| `-State <name>` | opens the app in a designed state (`make run STATE=`), or with the device lab open at an exhibit (`lab.motion`). An unknown name stops the app with a message listing the known ones |

## Import line

Only `Screens` imports SwiftUI or UIKit. Every other module builds for macOS, so its tests run in `make fast`. Two checks hold the line:

- The `no_ui_imports_in_mac_modules` lint rule rejects either import, in any spelling, in every module but `Screens`. It goes by path and names no modules, so a new module is covered from its first file.
- The Mac slice (`make fast`, also in CI) compiles for macOS every module the `Fast` scheme's tests reach, so UIKit or an iOS-only API fails to build. SwiftUI compiles on macOS: only the lint rule catches that one.

A new test target must be added to the `Fast` scheme in `project.yml` (`ScreensTests` is the one exception: it runs on the simulator). `make fast` fails until it is.

## Where tests go

- **Mac tests prove behaviour:** every rule, state change and edge case, through the screen models and domain logic. They run in `make fast`, in milliseconds each.
- **Pictures prove appearance:** one image per designed state, on the simulator. About 0.9 s each.
- **Journeys prove wiring:** the real app, launched, with a real database on disk, moving between screens, killed and restored. Most screens add none. The one today takes about 8 s, of which the device lab's way in is 1.4 s and opening Programs about 1 s.

A behaviour is tested through its screen model on the Mac, never by a journey.

Storage is never faked: a model's tests use the real store in memory (`Store(.inMemory)`), and a designed state reads its records back from one (`TestSupport/Fixtures.swift`). Another conformer of a storage protocol is written only for what the real store cannot be made to do (a read that fails), in that test's file. Every model that reads has a Mac test that a failing read gives `.failed` and not its empty state, and a journey fails when it sees "Could not read your data". The failure's screen is not a designed state, so it has no picture.

Which simulator run, when (wall time measured on 2026-11-27 with 9 tests):

| When | Run | Took |
|---|---|---|
| Fixing one test | `make retest ONLY=…` | 4 s for a picture class, 12 s for the journey |
| End of a task | `make affected` | 12 to 16 s |
| Before a pull request | `make gate` | 20 s |
| On a pull request | CI: `checks` and `gate`, side by side (`plan` decides in 6 s that the gate runs) | `checks` about 5 min, `gate` about 8 min 30 s |
| On a push to `main` | CI: `checks`. `gate` too, unless a run already passed it on exactly the same files: the merge of a pull request that was up to date with `main` skips it | about 5 min |

Of the `gate` job's 8 min 30 s the tests themselves are about 20 s. The rest: tools 25 s, the build about a minute, the simulator's first boot 80 to 120 s, then about 3 min in which `xcodebuild` waits on the freshly booted simulator, and 30 to 45 s launching the two test hosts.

Simulator tests are XCTest classes; Mac tests use Swift Testing. A UI test launches with `launchApp()` (`-UITest`) and waits for a condition with `appears(within:)`, `disappears(within:)` or `satisfies(_:within:)`, never for a fixed time.

## Designed states

A state Ben designed has one name, such as `home.noProgram`. `design/states.json` maps the name to its demo page and the switches that reach it, and `make mocks` writes `design/mocks/<name>.png`: 390 × 844 points at 3×. The simulator is 402 × 874 points, so mock and app are compared side by side, never pixel-matched. A state that clicks cannot reach gets a hand-captured image in the same folder, named in the commit.

The Swift side is `DesignedState` in `TestSupport`: one case per state, with the same name, that builds the `AppModel` the mock shows. That one value drives `make run STATE=`, the state's picture and its preview. To add a state:

1. Add it to `design/states.json` and run `make mocks`.
2. Add the `DesignedState` case and its `appModel()`. `make fast` fails until the state has a mock image and its screen has a picture test class.
3. A new screen adds `SnapshotTests/<Screen>PictureTests.swift`, one test that calls `SnapshotHost.assertStates(ofScreen:)`, and its rows in `scripts/test-map.txt`. A new state on an existing screen needs no test change.
4. `make snapshots-record`, then `make retest ONLY=ApexSnapshotTests/<Screen>PictureTests`, then `make compare STATE=<name>` and open the image.

A reference is `SnapshotTests/__Snapshots__/<Screen>PictureTests/state.<name>.png`, with the dot in the name written as a hyphen. A changed reference is named in its commit with the reason. Record a reference on a freshly booted simulator (`xcrun simctl shutdown "<simulator>"`, then `make snapshots-record`): fresh simulators draw the same picture byte for byte, and CI's is always fresh. A picture is compared at a perceptual precision of 0.98, through `CPUImageMatch` first (its file says why), with the app's animations off.

## Device lab

A screen in Debug builds where Ben tries a few values of one token on his phone and says which he wants (issue 96). Use it for anything only a phone can judge: a spring, a timing, a haptic.

- **Opening it.** `make device STATE=lab.motion` installs the app and opens the lab at the Motion exhibit (`make run STATE=lab.motion` on the simulator). On the phone, away from the Mac: press and hold the APEX wordmark on Home. Swipe the sheet down to close it.
- **What is in it.** The lab lists its exhibits (`LabExhibit`). An exhibit shows real moments from the design and a control over one `LabTrial`: the values to try, starting on the token's own. Every other value is the tokens'.
- **Adding a device check.** A new kind of thing is a `LabExhibit` case and its screen in `Screens/Lab/`. A new value on an exhibit is a `LabTrial` with its candidates in `ScreenModels/Lab/LabTrial.swift`, never numbers in a view. To animate with a tried value, the token generator gives every spring `Tokens.Motion.<name>Bounce` and `Tokens.Motion.<name>(bounce:)` in Debug builds; another kind of value needs the same from `scripts/generate-tokens.swift`.
- **Debug only.** Every file in `Sources/ScreenModels/Lab/` and `Sources/Screens/Lab/` is wrapped whole in `#if DEBUG` (`LabDebugOnlyTests` checks each file's first and last line), and each use outside sits in an `#if DEBUG` block, which nothing checks. No Release build runs in CI: after changing the lab's wiring, build Release once (`xcodebuild build -configuration Release … CODE_SIGNING_ALLOWED=NO`).
- **Not a designed state.** The lab has no mock, so no `DesignedState` case, no picture and nothing in `design/states.json`. Its logic has Mac tests. One journey step holds its way in by hand.
- **When Ben has picked:** change the number in `design/tokens.json`, `make generate`, add a row to `design/README.md` under "Decided on the phone", and close the issue that asked.

**Installing on the phone** (first done on 2026-11-27, Ben's iPhone 16 Pro, over the local network). Signing is automatic (`Signing.xcconfig`, `-allowProvisioningUpdates`) and that day nothing was asked of a person: the phone was already paired with this Mac, and the app opened without a prompt. On a phone that is new to this Mac or to this developer account, a person has to: plug it in, unlock it and tap Trust; turn on Developer Mode (Settings › Privacy & Security); and, if the app will not open, trust the developer under Settings › General › VPN & Device Management. The phone must be unlocked for the launch.

## Keeping it fast

- The simulator tests have a ceiling on their total test time, in `scripts/gate-ceiling.txt`, with how it was recorded. It is CI's number: twice what CI's first gate run measured. The same tests take two to three times as long on CI's runner as on Ben's Mac, so a local share of the ceiling says little; the share that counts is in CI's report.
- Every simulator run prints the report: the total, its share of the ceiling and the five slowest tests. Over 80% it warns. Over the ceiling it says so. CI's `gate` job fails then (`ENFORCE=1`); a local run never fails on time.
- In CI the report is on the run's summary page, with the change against `main`: this run's total less the total of the run that passed the gate on `main`'s files. It says unknown when no run passed on exactly those files (a merge that changed nothing under `apex-ios/` starts no iOS run, so `main` moves without one) or when that run's results are gone.
- A run is never green when no test ran, a test did not pass or was skipped, or one test took over 60 s.
- Over 80% in CI: say so in the hand-off, with the five slowest tests, and what the next screen will add.
- Over the ceiling: speed a test up, move the behaviour to a Mac test, or remove the test. Raising the ceiling needs Ben.
- The journey's time in CI is mostly its launch: 8 to 36 s over 36 runs on 2026-11-29, against 3.8 s on Ben's Mac. Its waits are not it (`UITests/Support/Wait.swift` has the measurement).
- Keep the simulator booted: a test run boots it after its build and leaves it running, because a run that finds it shut down takes longer (about 10 s on Ben's Mac).
- The build comes before the boot on purpose. On CI's runner everything is slow for minutes after a simulator's first boot: a build that started after it took 8 min where it takes about one. What is left is a wait of about 3 min before the first test, inside `xcodebuild`, which no test time counts.

## Definition of done

**A task is done** when:
1. the app builds (`make build`),
2. `make fast` passes,
3. lint and format are clean (`make lint`),
4. for a task that touches a screen, `make affected` is green,
5. for anything visual, the hand-off lists the image paths the agent actually opened. For a designed state that includes its `make compare` image.

**A branch is done** when CI is green on its pull request and the second agent's review has passed.

Anything not checked is stated plainly in the hand-off ("didn't verify X because Y").

## Merging

A pull request merges without Ben when all of these hold:

1. Every CI check is green: `checks`, `plan` and `gate`. None skipped, none re-run until it passed by luck. A pull request with no checks reported, or whose `gate` job did not run, is not green.
2. The second agent's review has passed.
3. The hand-off lists the images the agent opened, and states plainly anything it didn't verify.

It merges with a merge commit and the branch is deleted. While CI runs, the next segment may start on top of the open branch.

What still waits for Ben:

- Any change to lint config, hook config, test tolerances or the time ceiling. That pull request stays open until he says yes.
- Anything that touches production: the Worker, its database, secrets.
- Force-pushes and anything that rewrites `main`. Never done.

## When the mock doesn't cover it

Build what the design rules imply, open a GitHub issue labelled `needs-ben` with the default taken, and keep going. The same goes for anything only Ben can judge, such as how a motion feels on the phone. Work never waits on the answer.

## Hard rules

- Lint config, hook config, test tolerances and the time ceiling change only with Ben's OK. Never widen a threshold to make something pass.
- Never hand-edit the generated `.xcodeproj` or any `Generated/` file; change the source (`project.yml`, `design/tokens.json`) and `make generate`.
- Colours, type and animations only from the generated tokens; lint rejects raw ones in `Screens` outside `DesignSystem/`. Spacing and radii too: no bare layout number where a token exists, and a measurement with no token is a named private constant that cites its design source.
- `design/export/` is never edited by hand; `design/export/APEX README.md` is the design system and `_ds/` is stale. `design/export/CLAUDE.md` came with the export: its design rules hold here, its instructions for recording decisions are for the design tool and are not followed in this repo.
- Only options stamped Locked count; the highest turn wins; where a demo and a Motion tile differ the tile is right. What Ben picked on his phone wins over all of them, Locked included: read `design/README.md`, "Decided on the phone", before building any motion.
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
