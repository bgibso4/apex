# Hand-off note

The one place a fresh session learns where the work stands. Overwrite it at every hand-off. Keep it short: anything durable belongs in the design doc, a plan, `apex-ios/docs/roadmap.md` or `apex-ios/AGENTS.md`.

Last updated: 2026-11-29, by the session that built segment 1a (worker `programs`), after Ben's review of the tech stack.

## Read first, in this order

1. `docs/superpowers/specs/2026-11-27-ios-agentic-foundations-design.html` · the approved design. Ben approved it on 2026-11-27.
2. `apex-ios/AGENTS.md` · the iOS rules. New: "Data", and under "Hard rules" the gateway rule. Then `apex-ios/CLAUDE.md` and `apex-ios/design/README.md`.
3. `apex-ios/docs/specs/2026-11-29-tech-stack-decisions.md` · what Ben decided about the stack, in his words, and `apex-ios/docs/specs/2026-11-28-tech-stack.html`, the page he read.
4. `apex-ios/docs/roadmap.md` · the ordered product segments, and the technology choices that go to Ben first.
5. Ben's standing rules for this effort. A session in a worktree does not load them by itself: read `~/.claude/projects/-Users-ben-projects-apex/memory/MEMORY.md`, then the files it lists under Feedback (among them "Stack decisions need Ben") and the two it names "iOS data stack" and "Lead/worker sessions in Herdr".

## Where things stand

- **The foundation is done** (plans 1 to 5, pull requests #88 to #99), the device lab (#100), Ben's picks from the phone (#103) and the unused-code scan's own build folder (#105).
- **Segment 1a is built and NOT merged.** Pull request #102 is an open draft: the store and Programs, the Library. It was stopped on 2026-11-28 so Ben could review what it is built on, reworked on 2026-11-29 to his decisions, and stays a draft until he has seen it. Nothing of it is on `main`. Plan: `apex-ios/docs/plans/2026-11-27-programs-library.md`.
  - The app's data is a SQLite database on the phone (`apex.sqlite` in Application Support), opened through GRDB 7.12.0 inside the `Store` module, its gateway. One table so far, `program_run`: a UUID for its id, `created_at` and `updated_at` in UTC, the run's first day as a date. The rules every later table follows are in `AGENTS.md`, "Data".
  - `ProgramsModel` depends on a protocol, `ProgramsStorage`, defined beside it. `Store` conforms.
  - `Training` holds what a program is. The three built-in programs are Ben's own, as code (`Program.builtIn`), card data only: name, goal, level, one line, blocks of weeks, days a week.
  - Home's "Choose a program" pushes Programs. A card opens nothing yet.
  - Nothing in the app writes a run yet. `Store.startRun` is called by tests and by the designed state's fixture.
  - `make lint` now also runs `scripts/check-gateways.sh`: an outside dependency is imported only where `scripts/gateways.txt` says. That is a change to what lint checks, asked for by Ben through the lead; the lead names it to him before 102 merges.
- **Segment 1 was split in its plan.** 1b is the preview and Start (the roadmap has both rows). The roadmap and this note have no pull request of their own and ride with #102.
- **Branches:** `main`; `feat/ios-programs` (#102); `docs/ios-roadmap`, which #102 started from and which is deleted when #102 merges.

## Do now

**Nothing starts until the lead says.** #102 waits for Ben. Do not merge it, do not mark it ready, and do not start 1b on top of it unless the lead tells you to.

When 1b does start, it is the program preview, and Start:

- **You are in your own Herdr worktree** (Ben, 2026-11-27: one worktree per worker); the lead (Herdr agent `lead`) sits in the main checkout at `~/projects/apex`. First command: `make -C apex-ios setup`. If you find changes in your working tree that you did not make, stop and say so.
- **A technology choice goes to Ben before it is built on** (Ben, 2026-11-28): a package, a framework that reaches outside the app, an architecture choice. Look the options up, put them in your report with a recommendation, and wait for that answer. "Never wait on Ben" covers building screens from his mocks.
- **The design:** `design/export/app/preview.dc.html` (`Program Preview Demo`), `overview-decisions.md` overview turns 11 to 13, and the "Program preview" bullet in `APEX README.md`. It is large: the top card, Weeks, Progression (pounds from the est. 1RM), the lift sheets, the block sheets, the Accessories row, Start pinned above the tab bar. If the plan shows more than one pull request, split it again and say so.
- **What 1b must settle in data, each with its migration and by the rules in `AGENTS.md`, "Data":**
  - What Start does when a run exists. Today the current run is simply the one made last; nothing ends a run. The design says Start asks first with a system alert (wording not set) and that ending is final. Starting a program is something Ben does: decide whether the row needs that moment and its time zone beside `started_on`.
  - A run that has passed its last week stays under Active today, with no week tag and every bar done. Program complete is segment 7; say what Start does meanwhile.
  - The built-in programs need their sessions, training days and main lifts for the preview. `Program` has `daysAWeek` only: the day tiles need the days themselves. Ben's programs are his to describe; nothing is shaped by how the old app stored them.
  - Est. 1RMs: the preview's Progression is in pounds from the current est. 1RM, and nothing stores one yet.
- **Left for 1b from the Library:** a card opens its preview (the active one opens the overview, segment 2); the motion (labels and cards rise in 12 pt over 420 ms, 55 ms apart; bars grow from the left; a card presses in), which needs new motion tokens and a way to keep pictures still; the journey that starts a program, kills the app and finds it active (the UI test then needs a clean database at launch: there is no reset flag yet).
- **Programs does not notice the app coming back from the background.** `ProgramsModel.refresh()` runs when the screen appears, and a screen left showing does not appear again. Nothing shows a week yet, so nothing is stale today; with Start, "Week 2 of 11" would stay on a Monday morning until the screen is left and reopened. Refresh when the scene becomes active, in whatever way the preview does too.
- **The pushed screen's large title is not built.** The design says every pushed screen opens on its small title and pulling down brings in the large one. Programs has the system's inline title only. SwiftUI has no setting for it; it is one shared piece for every pushed screen. Build it with the preview (its title is the program's name) or say why not.
- Write the plan with `superpowers:writing-plans` at `apex-ios/docs/plans/`, commit it, execute it yourself with `superpowers:executing-plans`. The design export is the approved brief for a screen: do not wait for a design approval. A gap in a mock goes in your report under NEEDS BEN with the default taken; the lead files the issue.
- Before a merge: one `ios-verifier` agent for the evidence and one fresh reviewer agent. Then tick the segment in the roadmap, rewrite this note, report to the lead.
- **Check "Open with Ben" below before you start, and read the numbers: the gate was at 94% of its ceiling on a slow CI runner.** If your pull request fails on time, read the report's lines before changing anything: a run where the build and the boot are also 1.5 times slower is the runner. The rule still holds (speed a test up, move a behaviour to the Mac, or remove a test; the ceiling is Ben's), and a re-run until it passes is not green.

## Numbers for segment 1a (pull request 102, not merged)

Local numbers are from Ben's Mac, after the rework of 2026-11-29. The suite: 9 simulator tests (8 before), Mac tests that print 73 passing lines (26 before; a test with arguments prints no line of its own, so the lines undercount), 154 hook and script tests.

| Command | Result | Wall time | Before 1a |
|---|---|---|---|
| `make -C apex-ios fast` | 73 passing lines | 5 s warm; 10 s the first time GRDB is built | 4 s (26 tests) |
| `make -C apex-ios build` | Build Succeeded | 5 s incremental | 3 to 9 s |
| `make -C apex-ios ci-checks` | green | 70 s, of which the unused-code scan's own build is about 15 s since #105 | 52.5 s |
| `make -C apex-ios gate` | 9 tests, 9.4 to 10.2 s of test time over five runs | 20 to 22 s: build 4 s, boot 0 s, tests 16 s | 10.1 s of test time with 8 tests, measured in this worktree before the work |
| CI `checks` | green | 4 min 0 s, 7 min 7 s and 3 min 51 s over three runs, before the rework | 4 min 32 s to 5 min 50 s |
| CI `gate` | green: 19.5 s of test time (49% of the ceiling), **37.8 s (94%)** and 31.1 s (78%) over three runs of the same tests, before the rework | 6 min 13 s (build 74 s, boot 62 s, 185 s in the test run), 13 min 2 s (123 s, 102 s, 429 s) and 13 min 42 s (131 s, 96 s, 496 s) | 7 min 22 s to 10 min 16 s; 15.7 to 20.9 s of test time |
| CI `plan` | green | 6 s | 6 s |

- **The gate reached 94% of the ceiling on a slow runner, with the same tests.** Three runs of this pull request, 30 lines of test and docs apart: 19.5 s (run 46087712357), 37.8 s (run 46223674935) and 31.1 s (run 46224781441). What moves is the journey: 15.4 s, 31.5 s, 26.1 s. The pictures barely move (1.5 to 2.4 s each). In both slow runs the gate job's own build and boot were about 1.6 times slower too (build 123 and 131 s for 74 s, boot 102 and 96 s for 62 s), so it is the runner. The five slowest in the slowest run: the journey 31.5 s, `HomePictureTests` 2.4 s, `ProgramsPictureTests` 2.2 s, `CPUImageMatchTests/testTheStrategyStillReportsAVisibleChange` 1.6 s, the rest 0.0 s. Not ruled out: a journey's wait rests 1 s between checks (issue 104 measured that the pause stays), so on a slow runner each wait can cost a whole second more, and 1a's new step added three waits. The CI runs after the rework are in the report to the lead, not here: this note rides in the pull request they test.
- **What that means for the next segment** (Ben has said he has thoughts on the tests and will come back to them; issue 101 waits for him): on a normal runner there is room (49%); on a slow one the next picture or journey step goes over, and the pull request fails on time alone. The ceiling is twice one measurement, and the runner alone moves the total by that much. What I would do, in this order: (1) tell Ben, with issue 101: a limit on test time measures the runner as much as the tests, so either the limit is on a number the runner does not move (the count of journeys and pictures, or the time on Ben's Mac), or the report divides by a fixed yardstick test run beside it. That is a change to the ceiling, so it is his. (2) Shorten the journey, which is four fifths of the total and the part that swings: its three tab switches each wait for Home's card to go and are the cheapest to drop to one; the lab's long press is 1.4 s on the Mac. (3) Nothing else is worth cutting: the pictures are 2 s each at worst.
- **"Change against main" now has a number in CI**, which the last note listed as never seen. It compares two runners as much as two trees: see above.
- **What 1a cost:** one picture (1.5 s in CI on the fast run, 2.2 s on the slow one) and one journey step (about 1 s on the Mac). GRDB added nothing measurable to a warm run; the fast run's two jobs were shorter than any before this segment.
- **If CI must get shorter**, the list in the plan-5 hand-off still holds: boot the simulator alongside a build that names no device (about 75 s); run the three Chrome mock tests only when their script changes; drop the tools the `gate` job never uses (about 11 s).

Not verified, plainly:

- **Nothing on the phone.** The store has only run on the Mac and the simulator.
- **The app stopping when its database cannot be opened** (`ApexApp.realApp`): read, not tested. The store's own refusals are tested.
- **The list with no active program** has no mock, so no picture: Mac tests and one screenshot of the real app, opened by hand.
- **A failed picture in CI** has still never happened, so what lands in `gate-failures` is unseen.
- **From before, still:** what the device lab looks like on the phone; the stop gate's block message live; the two buttons' pressed states; any motion token in a picture.

## What earlier sessions learned that the docs don't say

- **From segment 1a (the store and the Library).**
  - Periphery scans the `Apex` scheme only: the app and the simulator tests. A symbol only the Mac tests use reads as unused, a `public` type only they use reads as "redundant public" (make it `package`), and a `Codable` property nothing reads is unused. So a new module is not clean in `make unused` until the app uses it: check at the end of the task that wires it in.
  - SwiftLint wants names of three letters or more: GRDB's customary `db` is `database` here.
  - `Screens` is main-actor by default. A `Layout` and its `LayoutValueKey` must be marked `nonisolated`, or the build fails with "main actor-isolated conformance … cannot be used in nonisolated context".
  - Inside `#expect`, a `rethrows` call given a key path (`contains(where: \.isDeload)`) fails to compile with "call can throw, but it is not marked with 'try'". Compare mapped values, or bind the result to a `let` first. The same goes for a throwing call nested in another call's argument.
  - A package target with no source file fails package resolution ("target … is empty"), and `make fast` is red for that reason until the first file exists.
  - A new package: add it to `Packages/ApexKit/Package.swift` with `exact:`, `make generate`, then `xcodebuild -resolvePackageDependencies -project Apex.xcodeproj -scheme Fast -derivedDataPath .build/DerivedData` from `apex-ios/` (no `XCB_FLAGS`), and copy `Apex.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` over `Package.resolved`.
  - `Tests/StoreTests/schema.sql` is excluded from its test target and read through `#filePath`, as `DesignedStateTests` reads the mocks.
  - Arrays of `CGFloat` and `Double` do not convert to each other; single values do. `Core.Proportion` works in `Double`.
  - A screenshot of the real app without a tap tool: one temporary line in the journey, `XCUIScreen.main.screenshot().pngRepresentation.write(to:)` with a path on the Mac (the simulator's test runner writes there), removed before the commit.
  - An agent dispatch whose prompt spelled out an `rm -rf` and how to phrase it was refused by Claude Code's own checks. Keep clean-up in your own session; give a verifier only the make targets.
  - On a card, a block's bar row is as wide as its share of the weeks but never narrower than its name. Pillars' one-week "Realization" block is therefore one long bar. It is the demo's rule (its blocks have minimum widths); Ben has not seen it on a real program.
- **CI's macOS runner after a simulator's first boot.** Everything that goes through Xcode's tools is slow for minutes. In run 46052910220, which booted first, `swift scripts/generate-tokens.swift` took 212 s where it takes 8 s, and the build about 8 min where it takes one. So `sim-tests.sh` builds first and boots after. `xcodebuild` then still waits 3 to 5 min before its Test action starts; no test time counts that wait. `simctl bootstatus -b` itself takes 77 to 123 s there, most of it data migration.
- **xcbeautify holds its output back when piped.** In a CI log a whole build arrives with one timestamp. For where time goes, read the `test-runs:` line (build, boot and test seconds), `make`'s own echoed lines, and the result bundle: `xcrun xcresulttool get log --path <bundle> --type action --compact` gives each launch and suite with its start time.
- **The runner's bash is 3.2 too** (`/bin/bash -e` for every `run:` block of a macOS job). It reads a quote character inside `"${var:-…}"` as an open string: run 46055171364 failed on an apostrophe there. Before pushing a workflow change, extract each `run:` block (`ruby -ryaml`) and run `/bin/bash -n` on it.
- **A job's log cannot be read while the job runs** (`gh run view --log` and the API both answer not found). Cancelling a run to read it loses nothing but the steps after the cancel; `gate-failures` is uploaded on cancel as well as on failure.
- **This Mac sleeps when left** (maintenance sleep), and a local run then stalls for a quarter of an hour: a `make ci-checks` took 2,097 s that way. Wrap long local runs in `caffeinate -is`.
- **Never edit a script a background run is using.** bash reads a script as it goes: a `make gate` died with a syntax error because `sim-tests.sh` changed under it.
- **GitHub's API gives a run's tree directly** (`head_commit.tree_id`), and a pull request's run carries the head commit's tree, not the test merge's. `gate-run.sh` rests on both.
- **Package caches saved on a pull request are not shared with other pull requests.** The `gate` job's own cache cost 8 s to restore and 15 s to save for no faster build, so only `checks` caches.
- **The hooks are live the moment `.claude/settings.json` changes,** in the running session and in subagents. The bypass guard reads every Bash command: any command whose text outside a `-m` message contains the no-verify flag or the hooks-path setting is refused, read-only ones and `echo` included.
- **Claude Code's own safety check** refuses a compound shell command it cannot parse when it thinks a removal might be in it: a heredoc followed by `&&`, or `rm -rf "$VAR"` inside a longer command. Keep a heredoc in a call of its own, edit files with the Edit tool, and keep any `rm` on one explicit path in its own call.
- **`gh pr checks --watch` straight after a push** can print "no checks reported" and exit 0 before the run registers. That is not green. Find the run with `gh run list --branch <branch>`, use `gh run watch <id> --exit-status`, then read `gh run view <id> --log` for the counts.
- **bash 3.2 (the only bash on this Mac):** a failing `[[ ]]` that is not a bats test's last command does not fail the test: end each with `|| false`. A leading `!` never fails a test: use `run` and check `$status`. `${var/#old/new}` anchors at the start: escape the `#`. An `exit` inside a loop that is piped only leaves the pipe's subshell.
- **`ls` is aliased in this shell.** In a command typed here use `/bin/ls` when its output is parsed.
- **`ci-checks` starts with the drift check.** It fails while a regenerated `Generated/` file is staged or unstaged: commit, then run it.
- **`make fast` fails when a package test target is missing from the `Fast` scheme** (`check-fast-scheme`). Add a new test target to `project.yml` in the same change.
- **swift-format's 120 columns apply to generated Swift too.**
- **Python on a CI runner:** `http.server`'s own server looks up the host name when it starts and took 35 s a start there. `render-mocks.py` uses a plain `socketserver` server. `python3` on this Mac is Homebrew's 3.15 and has no `yaml` module; the system one is 3.9.6; the scripts run on both.
- **The lint rules are strict on purpose, and loosening one waits for Ben.** `withAnimation` and `.animation` must be given `Tokens.Motion.<name>` directly. `Font.custom`, `Color(…)` and any `Animation` built in place are allowed only under `Screens/DesignSystem/`. `.primary` and `.secondary` are flagged only inside a style modifier.
- **`design/export/CLAUDE.md` is loaded by Claude Code as instructions** whenever an agent reads that folder. Its design rules hold; its instructions for recording decisions do not apply here (AGENTS.md says so).
- **`design/export/inventory.md` is behind the export.** It was last updated on 2026-11-12 and lists the Library, the program overview and All exercises as "to design"; the export holds locked reference builds for all three (`Library Demo`, `Program Overview Demo`, `Program Preview Demo`, `All Exercises Demo`) and their logs. The roadmap goes by the export.
- **The demos:** each page carries its screen in a hidden template before any script runs, and renders the real one after React loads from unpkg. Home's program state has three switches, `Active`, `Paused` and `Ended`; `Ended` is the "No Active Program" card. A demo's measurements are in its inline styles and, for the header, in the script at the foot of the page.
- **Pictures.** Ten freshly booted simulators drew the same picture byte for byte; one that had run for hours drew system glass up to 2/255 differently in under 0.1% of pixels. Record a reference on a fresh boot (`xcrun simctl shutdown`, then `make snapshots-record`). CI's simulator, always fresh, has matched the references in every run. `CPUImageMatch` runs first because the library's own comparison rejected that small difference on this Mac; Ben has confirmed it stays, at 0.98 (issue 98). The library names a reference `<test>.<name>.png` and writes every run of non-word characters in the name as a hyphen. A failing simulator run takes 30 to 60 s where a passing one takes 13: XCTest collects diagnostics.
- **Motion on the simulator** (from the device lab). `xcrun simctl io recordVideo` drops frames and squeezes time when the Mac is busy: at full speed a 0.18 s fade showed two frames. Turn the simulator's slow animations on first: `xcrun simctl spawn "<sim>" notifyutil -s com.apple.UIKit.SimulatorSlowMotionAnimationState 1`, then the same with `-p`; set it back to 0 after. `make frames` could do this. Cutting a recording by time needs a constant frame rate first (`ffmpeg -vf fps=60`).
- **The phone** (from the device lab). "Ben’s iPhone" has a typographic apostrophe and devicectl matches the whole name: `make device` finds the paired phone itself. devicectl reads an app's `-State` as its own `-t` unless a `--` comes before the bundle ID. A paired phone that is out of reach still lists as paired; the install then fails with CoreDevice error 4016. `xcodebuild` once printed "Failed to load credentials … missing Xcode-Username" for one Xcode account; the build still signed. Nothing was asked of a person for the install: no trust prompt, no signing step.
- **No tool here can tap the simulator.** Axiom's xcui needs AXe, which is not installed. The device-lab worker used a scratch UI test, never committed.
- **SwiftUI and Swift on this toolchain.** The system navigation bar is 54 pt tall on iOS 27; the mocks draw a 44 pt row. `Image(_:bundle:)` reads only asset catalogs; a loose PNG in a package's resources loads through `UIImage(named:in:with:)`. `Exo2-ExtraBold.ttf` is a variable font named "Exo 2"; ExtraBold is its instance `Exo2-Regular_ExtraBold`. A generic type cannot hold a static stored property. A Swift script run with `swift file.swift` does not take bare regex literals. xcbeautify prints only "recorded an issue with 1 argument(s)" for a failing parameterised Swift Testing case, and loses Swift Testing's summary line: count the ✔ lines. `ScreenModels` has main-actor default isolation; its plain value types are marked `nonisolated`.
- **CI installs Homebrew's XcodeGen.** Only SwiftLint's version is checked. Homebrew disables its `periphery` formula on 2027-08-12; the install step fails then.
- **Left from segment 1a's review, all minor.** The reviewer found nothing Critical and one Important thing, fixed before the merge (no test compared a day made from an instant with one made from text; the test now fails without the code that keeps them equal). Also taken: an error from the store is logged as public text; the journey waits for Programs' content and no longer asserts what the model's Mac tests prove; a change to Home now runs the Programs picture in `make affected`; today's time zone follows the phone. Not taken:
  - The journey taps `programs.buttons.firstMatch` as the back button. The first toolbar item added to Programs would be tapped instead.
  - `MigrationTests.aDatabaseFromANewerBuildIsRefusedAndLeftAlone` fails when the check is removed, but would pass with the check moved after the migration: an older migrator has nothing pending on such a file. The order in `Store.init` is held by reading.
  - `Proportion.shares` trusts that it gets one minimum per weight. Its one caller builds both from the same views.
  - `Program.Block("x", weeks: 0)` traps on its range with no message. Only code builds a block.
- **Left from plan 5's review, all minor.**
  - A `plan` job that fails or times out makes the run red and skips the gate, where the design says an unclear answer runs it. On `main` that leaves a tree untested until someone re-runs. The reviewer's fix: `if: ${{ !cancelled() && needs.plan.outputs.gate != 'false' }}` on the `gate` job. Not taken before the merge because it could not be proven without breaking `plan` on purpose. First follow-up.
  - Only `ENFORCE=1` enforces; `ENFORCE=true` in a later workflow edit would silently not.
  - The `gate` job's timeout is 30 min for an 8 min job; a hung `simctl bootstatus` has no timeout of its own.
  - `gate-run.sh`'s known gap (its header): a pull request tested while behind `main` by a commit, that commit reverted on `main`, then the pull request merged with no new push, skips the gate on a tree its run did not test.
  - `build-fingerprint.sh` would read a file name that starts with a dash as `shasum` options, as `swift-fingerprint.sh` did until this plan's review.
  - A name with a backslash or a newline gives `swift-fingerprint.sh` another value than the old loop did (it still follows content). No such file exists.
- **Left from plan 4's review, still open:** a Mac-test-only edit makes `retest` refuse; `--check-map` reads only top-level files in `UITests/` and `SnapshotTests/`; the resource copy in `make generate` passes when a source file is missing; `frames.sh` has no `trap` for its recorder; `test-times.py` counts a test with no `durationInSeconds` as 0 s; at delta E 2 a picture cannot tell `field-base` from `field-mid` or `card-base` from `field-mid`; references are 16-bit Display P3 PNGs of 1.4 MB each, compared in 8-bit sRGB; `launchApp(_ flags:)` has no caller that passes flags; `"com.cadre.apex"` is written in two files; `AppTab.title` is `public` though only `Screens` uses it. (Plan 5 took three: non-ASCII paths, a ceiling that is no positive number, the four config files in the map.)
- **Left from plan 3's review:** no timeout on the Chrome call in `render-mocks.py`; a traceback on bad JSON in `states.json`, and a duplicate state name wins silently; more than about 16 clicks for one state fails with no reason given; one bats test repeats `make lint`; the token generator accepts `true` as a number and names that are not kebab-case; a zip with a wrapper folder would import `shots/`; Chrome's version is not pinned.
- **Left from plan 2's review:** two worktrees with the same folder name share a simulator name; nothing deletes a checkout's simulator when its worktree is removed; the "no `apex-ios/` folder" check in three hooks cannot be reached through the committed wiring.
- **Filing-cabinet is the template** (`~/projects/filing-cabinet`). Left out for good: `AuditTests/`, the `ax5` and `light` snapshot variants, `-ReduceMotion`, `nightly.yml`, `audit-report.sh`, the smoke list, TelemetryDeck, the eval and device-perf targets. Why it got slow is in its `docs/superpowers/specs/2026-11-22-test-suite-restructure-design.md`.
- **This Mac:** Xcode 27.2, Swift 6.4.2, simulator runtimes iOS 27.0 and 27.1. XcodeGen 2.49.0, SwiftLint 0.65.1 (CI checks that version), Periphery 3.8.0; `xcbeautify`, `jq`, `bats`, `ffmpeg` and Google Chrome are installed; no `actionlint`. Ben's phone is an iPhone 16 Pro.
- **`main` is protected** with no required check names and no required reviews, so GitHub itself does not stop a merge without the gate: the merge rule in `AGENTS.md` is the guard. The repo is public: macOS CI runners are free.

## Open with Ben

- **Decided by Ben on 2026-11-29** (`apex-ios/docs/specs/2026-11-29-tech-stack-decisions.md`), and built into #102: GRDB; new tables that nothing in the old app shapes; a protocol in front of the database; UUIDs; moments in UTC with the time zone beside what he did, a plan's day as a date; a gateway in front of everything outside the app. For later segments: the Live Activity, iCloud first for backup, MetricKit, a charts investigation before Progress.
- **Still for Ben from segment 1a, each with the default taken (the lead files what needs an issue):**
  - **#102 itself:** it merges when he has seen it. It changes what lint checks (the gateway check), which is his to allow.
  - **The store depends on `ScreenModels`**, because the protocols live beside the models and the store conforms to them. That is the direction "the database depends on what the app asks of it" gives. The other way to place them, in `Training`, would keep `Store` below the screens' models at the price of the protocols living away from their one user.
  - **No table has a time zone column yet.** `program_run` holds a plan's day and two bookkeeping moments; none is "something Ben did" in the sense of a workout or a set. Whether tapping Start is such a moment is for 1b.
  - **The Pillars program's id is now `pillars`**; it was `functional-athlete-pillars`, the old app's. The other two ids were already their names.
  - **The built-in programs' goal, level and one line are written by the agent**: Functional Athlete (Hybrid · Intermediate, "Strength, power and conditioning, six days a week."), Pillars (Hybrid · Intermediate, "Functional Athlete with more for hips, core and back."), Pillars Hypertrophy (Hypertrophy · Intermediate, "Six weeks of Pillars' hypertrophy block, no deload."). The names lose their em dashes: "Functional Athlete — Pillars" is "Pillars", "Pillars — Hypertrophy" is "Pillars Hypertrophy". Deload blocks became the last week of the block before them. Ben's words go in `Training/BuiltInPrograms.swift`.
  - **Where the Library demo and the design system differ, the design system won:** card padding 14 × 16 (the demo draws 16 at the top), cards 12 apart (8), 24 between a card and the next label (20), the tag's tint 10% (12%). Same question as issue 95.
  - **Five tokens added.** `program-name` 20/700 is the design system's own words. From the demo, as it names no value: `bar-done` #A4A5AC, `bar-upcoming` #2C3039, `bar-plain` #3A3F4A, `metric-label` 11/600.
  - **The pushed screen's large title** that pulling down brings in is not built (see "Do now").
  - **The app stops at launch if its database cannot be opened**, with the reason logged. No screen is designed for it.
  - **The list with no active program has no mock.** Built from the rule (no labels, just the cards).
  - **`AGENTS.md` still says an agent opens the `needs-ben` issue itself** ("When the mock doesn't cover it"), while workers now put questions in their report for the lead to file. The rule's wording is the lead's or Ben's to change.
  - **A one-week block with a long name draws one long bar** ("Realization"), by the demo's own rule that a block is never narrower than its name.
- **The ceiling was nearly reached in segment 1a, by the runner alone: 37.8 s of 40 s on a slow runner, 19.5 s on a normal one, same tests** ("Numbers for segment 1a"). It is no longer a question for two or three segments from now: the next pull request can fail on time with nothing wrong in it. On a normal runner a picture costs about 1.5 s and there is room for about 13 more; Home alone has seven states. The design's rule (twice the first measurement) gave a ceiling sized for 8 tests; the design's own model works in minutes (its slider starts at 6). Asked of Ben in issue 101 (the lead recommends: each new picture of a designed state adds 2 s to the ceiling, nothing else raises it). Until he answers, the rule in `AGENTS.md` holds and the ceiling does not move.
- **Issue 98, closed, yes to both** (Ben, 2026-11-27): `CPUImageMatch` stays and the tolerance stays 0.98; `swift-fingerprint.sh` was made faster in pull request #99 with tests that pin its output.
- **Issue 93, open:** the "snappy" spring's bounce is 0.15, a default nobody has seen on a phone. The device lab exists for this: Ben picks a value there, then one number changes in `tokens.json`. The lab offers 0, 0.1, 0.15, 0.2, 0.3, 0.4 and 0.5; the mock's tick pop overshoots about 14%, which this spring reaches only near 0.47, so if he wants the demo's look exactly that is keyframes, not this token.
- **To verify on the phone** (labelled `verify-on-device`, never blocking): the bounce on the tick and on the row; whether a drag to the right on a lab row takes him back; whether pressing and holding the wordmark ever gets in the way once Home scrolls. Is press and hold on the wordmark an acceptable way in for now? Default: yes.
- **Issue 95, open:** seven defaults taken on Home where the mock is silent or disagrees with the design system. The ones that would change code: card padding (14 × 16 from the tokens, where the demo draws 16 all round), and the two tokens added from the demos (`card-title`, `accent-pressed`).
- **Required checks on `main`.** None are set. Making `checks` and `gate` required would have GitHub hold the merge rule, but a skipped `gate` on a docs-only change would then block that merge. Not changed: a repository setting is Ben's.
- **Bringing the old records over** (roadmap, segment 11): when, and from the old app's file on the phone or from the Cloudflare copy.
- **Tokens, not hardcoded values** (Ben, 2026-11-27): "I don't want to be hard coding anything. The code needs to be very reusable." Load `principal-engineer` before writing code.
- **Slow and flaky tests are what Ben most wants kept out** (lead, 2026-11-27). Report both CI jobs' splits in every hand-off, and say what you would cut if they keep growing. A stall or a flake is a bug to find that day, not something to re-run past.
- **Re-imports must be easy for Ben** (2026-11-27): `design/README.md`, "When a new export arrives".
- **Branches must not pile up** (Ben, 2026-11-27). When your code pull request merges, delete its branch and any docs branch it carried, locally and on the remote.
- Data is settled enough to build on (Ben, 2026-11-27): a SQL database on the phone is the source of truth; the Cloudflare copy is a backup only; Whoop sign-in is the one critical use of the Worker. The tables are designed with the first screen that stores data, not before.
- How Ben is asked questions while away from his Mac is the lead's to handle (GitHub issues labelled `needs-ben` for now).
- **Finished sessions leave nothing behind** (Ben, 2026-11-27): delete your merged branches on the remote before you report; the lead then removes your worktree, its local branch and your Herdr space. Delete any scratch folder you made (for example under `.superpowers/`) yourself, one explicit path per `rm` call.
- A follow-up for arsenal, not this repo: worktree cleanup could delete the worktree's `APEX <folder> iPhone 17` simulator.
- Cadre's design reference is to be brought up to date from APEX's. Not started, not blocking.

## How to hand off

A worker session does not start the next session. It reports to the lead and stops; the lead starts the next one.

Inside Herdr only (`test "${HERDR_ENV:-}" = 1`). When the segment has merged and this note and the roadmap are committed and pushed, or as soon as you are blocked on something you cannot resolve:

```bash
herdr agent prompt lead "<short report: pull request number, what merged, the before and after verification numbers, anything not verified, anything that needs Ben>"
```

Then stop. Never close a tab you didn't open, and never the workspace's first tab.
