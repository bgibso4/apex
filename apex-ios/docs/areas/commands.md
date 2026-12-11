# Commands, in full

Moved word for word from `apex-ios/AGENTS.md` on 2026-12-02. AGENTS.md is the core every session reads first; read this file when its table "Before you touch X, read Y" sends you here.

`make` is the only entry point. Run `make setup` once per checkout.

| Command | Does |
|---|---|
| `make setup` | check tools, install the git pre-commit hook, create this checkout's simulator, generate the project. The last two wait first while a simulator test run holds the Mac ("Keeping it fast") |
| `make generate` | writes `Generated/Tokens.swift` from `design/tokens.json`, copies the wordmark's font and logo mark into `Generated/Resources/`, then writes `Apex.xcodeproj` from `project.yml` (XcodeGen) with the pins from `Package.resolved`. Waits first while a simulator test run holds the Mac, except as the first step of a simulator test run ("Keeping it fast") |
| `make build` | build the app for this checkout's simulator (`APEX <checkout folder> iPhone 17`: an iPhone 17 on iOS 27.0, created on demand; `SIM_DEVICE=` overrides). Waits first while a simulator test run holds the Mac ("Keeping it fast") |
| `make fast` | Mac tests, no simulator. The loop agents live in. Waits first while a simulator test run holds the Mac ("Keeping it fast") |
| `make retest ONLY="<Target/Class[/test]> …"` | runs the named simulator tests with no build. Refuses when the sources changed since the last build |
| `make affected` | builds once, then runs the simulator test classes the branch's changes touch (`scripts/test-map.txt`; `BASE=<ref>`, default `origin/main`) |
| `make gate` | builds once, runs every simulator test, then posts the result on GitHub as the commit status `mac-gate`: success for a green run, a failure otherwise. It posts only when the working tree is clean and HEAD is the head of its branch on the remote, so push first; otherwise it posts nothing and its last line says why (`scripts/mac-gate.sh`). It takes no variables: what is given on its command line does not reach the test run, which is always every test on the pinned simulator. On Ben's Mac only |
| `make gate-tests` | the gate's run alone: builds once and runs every simulator test, posting nothing |
| `make steady ONLY="<Target/Class[/test]>"` | builds once, then runs the named tests `RUNS` times in a row (default 10), stopping at the first run that is not green, with each run's test time. What a new journey passes before it merges. Every run's result bundle is kept, `.build/results/steady-1.xcresult` to `steady-<RUNS>.xcresult`, until the next `steady` starts: when one run in ten is slow, its bundle says which step stalled (`xcrun xcresulttool get log --path <bundle> --type action --compact`) |
| `make boot` | boots this checkout's simulator and returns when it has finished booting. Every simulator test run calls it itself, after its build. Run by hand, it waits first while a simulator test run holds the Mac ("Keeping it fast") |
| `make snapshots-record` | rewrites each picture's reference that fails or is missing (`ONLY=` narrows it). It exits non-zero, as the library reports recording as a failure: run `retest` after it |
| `make compare STATE=<name>` | writes `build/compare/<name>.png`: the state's recorded picture on the left, its mock on the right |
| `make frames STATE=<name>` | records the app launching into the state and writes `build/frames/<name>.png`, 10 frames a second for `DURATION` seconds (default 2). Needs `ffmpeg` |
| `make lint` | SwiftLint and swift-format, both strict, and the gateway check (`scripts/check-gateways.py`) |
| `make format` | apply swift-format |
| `make unused` | Periphery dead-code scan, over a build of its own in this checkout (`.build/unused/`) |
| `make test-lint` | fixture tests for the SwiftLint custom rules |
| `make test-hooks` | bats tests for the hook scripts and the pre-commit script |
| `make test-scripts` | bats tests for the scripts in `scripts/`, and for the Makefile's recipes. The mock renderer's tests need Google Chrome and run only on a branch that changed the renderer |
| `make testflight-archive CONFIG=Debug\|Release` | archives APEX Dev (Debug) or APEX (Release), signed with the CI development certificate, and uploads it to TestFlight; what the iOS TestFlight workflow runs, with the keys it needs in the environment (`docs/areas/testflight.md`) |
| `make ci-checks` | everything CI's `checks` job runs: generate, a check that the committed generated files match, the test-map check, lint, hook tests, script tests, lint-rule tests, the Mac tests, Periphery. Periphery's build is CI's clean build: the app and its simulator tests, for the simulator, from a fresh copy |
| `make design-import ZIP=<path>` | replaces `design/export/` from a new export, lists what changed against git, runs `mocks` |
| `make mocks` | renders `design/mocks/<state>.png` for every state in `design/states.json` (`STATE=<name>` for one). Needs Google Chrome and the network; never runs in CI. Waits first while a simulator test run holds the Mac ("Keeping it fast") |
| `make run` | build, install and launch APEX Dev (the Debug build) on this checkout's simulator. `STATE=<name>` opens it in a designed state |
| `make device` | build, install and launch APEX Dev (the Debug build) on the iPhone paired with this Mac (`DEVICE=<name, UDID or serial>` picks one of several). `STATE=<name>` opens it in that state, as `make run` does. It never installs APEX: the bundle ID launched is read from the app built ("Two apps") |
| `make device-release` | the same for APEX, the Release build (`com.cadre.apex`, the real app: Ben's install pick A, 2026-12-08). Opens no state: a Release build ignores every launch flag. Installed only from the fetched origin/main tip, as APEX Dev is. The first build makes APEX's App ID, profile and iCloud container through Xcode's account (`-allowProvisioningUpdates`) |

Every target that builds, tests, renders or drives a simulator first waits while another checkout holds the gate turn (`scripts/gate-turn.sh`; "Gate turns" in `docs/areas/keeping-it-fast.md`). Every simulator test run waits its turn on the Mac ("Keeping it fast"), ends with a time report and what the Mac read just before the tests, and appends a line to `.build/test-runs.log`: when, the target, what ran, build seconds, test seconds, exit status, seconds waited for its turn, seconds waited for a calm Mac, and the reading. CI runs none of them and boots no simulator: they run on Ben's Mac, and `make gate` puts the result on the pull request ("Merging").

A package's version changes where it is declared: `project.yml` for what the app or its tests take (swift-snapshot-testing), `Packages/ApexKit/Package.swift` for what a module takes (GRDB). Then `make generate`, resolve once without the Makefile's `XCB_FLAGS` (`xcodebuild -resolvePackageDependencies -project Apex.xcodeproj -scheme Fast -derivedDataPath .build/DerivedData`), copy `Apex.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` over `Package.resolved` and commit it.
