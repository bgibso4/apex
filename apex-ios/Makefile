# Run as `make -C apex-ios <target>` from the repo root.
#
# The pinned simulator: an iPhone 17 on iOS 27.0, named for this checkout, so two worktrees never share one.
# `make sim` creates it on demand. CI builds for the image's `iPhone 17` and boots nothing.
# The checkout's folder name, from this Makefile's own folder: no git call, so it is right under a git hook too.
CHECKOUT   := $(notdir $(patsubst %/,%,$(dir $(CURDIR))))
SIM_DEVICE ?= APEX $(CHECKOUT) iPhone 17
SIM_MODEL  := iPhone 17
SIM_OS     ?= 27.0

PROJECT  := Apex.xcodeproj
DERIVED  := $(CURDIR)/.build/DerivedData
SIM_DEST := platform=iOS Simulator,name=$(SIM_DEVICE),OS=$(SIM_OS)
BEAUTIFY := xcbeautify

APP_PRODUCT    := $(DERIVED)/Build/Products/Debug-iphonesimulator/Apex.app
# The configuration `make device` builds: Debug, APEX Dev; `make device-release` sets Release, APEX ("Two apps").
DEVICE_CONFIG  ?= Debug
DEVICE_PRODUCT  = $(DERIVED)/Build/Products/$(DEVICE_CONFIG)-iphoneos/Apex.app
# A built app's bundle id, read from the app itself: a Debug build is APEX Dev (`com.cadre.apex.dev`), a Release
# build APEX, and Signing.xcconfig (with a developer's own Signing.local.xcconfig) is the one place that says so.
bundle_id = $$(plutil -extract CFBundleIdentifier raw '$(1)/Info.plist')
# Name, UDID or serial of the target iPhone (see `xcrun devicectl list devices`). Left empty, `make device` takes
# the one iPhone paired with this Mac (scripts/paired-iphone.sh).
DEVICE         ?=

.PHONY: setup sim boot shutdown generate build check-fast-scheme fast lint format test-hooks test-scripts test-lint unused unused-run \
	ci-checks affected retest gate gate-tests steady snapshots-record compare frames run device device-release testflight-archive design-import mocks

# Heavy work outside a simulator test run waits for the run that holds the Mac, and holds nothing while it works
# (scripts/mac-turn.sh wait): every xcodebuild (issue 180), and a checkout's setup, generating, booting and
# rendering the mocks (issue 202). Before that it waits while another checkout holds the gate turn
# (scripts/gate-turn.sh wait; Ben, 2026-12-04, issue 302: "If it ends the lock leaks."). The name says which target,
# in which checkout, as the runs' own names do.
WAIT_TURN = scripts/gate-turn.sh wait '$@ in $(CHECKOUT)' && scripts/mac-turn.sh wait '$@ in $(CHECKOUT)'
# Not a simulator test run's own target: its place in the queue is taken by its script, and a wait in its `generate`
# would end with the run before it and leave the Mac, while it generated, to whatever else was waiting. Another
# checkout's gate turn is still waited for before its `generate` (the holder's own `make gate` passes on its lock),
# and again by its script, which `retest` reaches with nothing generated.
affected gate-tests steady snapshots-record: WAIT_TURN = scripts/gate-turn.sh wait '$@ in $(CHECKOUT)'

# Fail loudly, with the install command, when a required tool is missing. Then install the git pre-commit hook:
# a copy of scripts/pre-commit-wrapper in the shared hooks folder, which every branch and worktree uses. Then,
# after waiting its turn (WAIT_TURN), the two heavy parts: this checkout's simulator, and what is generated.
setup:
	@missing=0; for tool in xcodegen swiftlint xcbeautify jq bats periphery; do \
		command -v $$tool >/dev/null || { echo "missing: brew install $$tool"; missing=1; }; \
	done; [ $$missing -eq 0 ] || exit 1
	@hooks="$$(git rev-parse --path-format=absolute --git-path hooks)"; mkdir -p "$$hooks" && \
		install -m 755 scripts/pre-commit-wrapper "$$hooks/pre-commit"
	@$(WAIT_TURN)
	@$(MAKE) --no-print-directory sim generate

# This checkout's simulator as `simctl list` prints it: its name, then its ID and state. Nothing when it is missing.
SIM_LISTED := xcrun simctl list devices 'iOS $(SIM_OS)' | grep -F '    $(SIM_DEVICE) ('

# Create this checkout's simulator when it is missing.
sim:
	@$(SIM_LISTED) >/dev/null || \
		xcrun simctl create '$(SIM_DEVICE)' '$(SIM_MODEL)' com.apple.CoreSimulator.SimRuntime.iOS-$(subst .,-,$(SIM_OS))

# The generated project is gitignored, so the pins for the app's packages (swift-snapshot-testing and what it needs)
# live in the tracked ./Package.resolved. XcodeGen cannot carry that file, so `generate` copies it to where Xcode
# reads it, and every build refuses to resolve to anything else (XCB_FLAGS). After changing a package's version in
# project.yml: build once without the flags, then copy $(RESOLVED_DEST)/Package.resolved back here and commit it.
RESOLVED_DEST := $(PROJECT)/project.xcworkspace/xcshareddata/swiftpm
# Flags for every xcodebuild call. The second stops xcodebuild asking each package's remote
# for updates on every call: measured on 2026-11-27, that took 1.9 s of a 4.3 s `make fast`, and needed the network.
XCB_FLAGS     := -onlyUsePackageVersionsFromResolvedFile -skipPackageUpdates

# Boot this checkout's simulator, return when it has finished booting, and leave it running (a test run shuts it
# down as it ends, `make shutdown`): a cold boot takes
# about 10 s on Ben's Mac, a boot that finds it running under a second. Every simulator test run calls this after
# its build (scripts/sim-tests.sh). Left to xcodebuild, a shut-down simulator is booted and shut down again by
# every run.
# By ID: a Mac with an iPhone 17 for more than one iOS version makes the name alone ambiguous to simctl.
# Waiting: on a slow machine filing-cabinet's UI test runner once started before the simulator's accessibility had
# loaded, and failed before any test ran.
# It waits its turn first (WAIT_TURN), which inside a run is no wait: the run holds the Mac itself.
boot: sim
	@$(WAIT_TURN)
	@udid="$$($(SIM_LISTED) | head -1 | grep -oE '[0-9A-F-]{36}')"; mkdir -p .build; \
		xcrun simctl bootstatus "$$udid" -b >.build/boot.log 2>&1 || \
		{ cat .build/boot.log >&2; echo "error: $(SIM_DEVICE) on iOS $(SIM_OS) did not boot" >&2; exit 1; }

# Shut this checkout's simulator down, by ID, never another's. Every simulator test run ends with it
# (scripts/sim-tests.sh), because a booted simulator holds 9 to 10 GB (measured 2026-12-03, build/perf1/mac-memory.md).
# One already shut down, or missing, is no error. `make run` and `make frames` leave it up for looking: shut it down
# by hand when done.
shutdown:
	@udid="$$($(SIM_LISTED) | head -1 | grep -oE '[0-9A-F-]{36}')"; \
		[ -z "$$udid" ] || xcrun simctl shutdown "$$udid" >/dev/null 2>&1 || true

# Everything generated: the tokens (design/tokens.json to Generated/Tokens.swift), the wordmark's font and logo mark
# (copied from the export only when they differ: a rewritten file would recompile Screens), then the Xcode project
# and its package pins. It waits its turn first (WAIT_TURN), except before a simulator test run, which says why.
GENERATED_RESOURCES := Packages/ApexKit/Sources/Screens/DesignSystem/Generated/Resources
generate:
	@command -v xcodegen >/dev/null || { echo "error: xcodegen is missing. Install it: brew install xcodegen" >&2; exit 1; }
	$(WAIT_TURN)
	swift scripts/generate-tokens.swift
	@mkdir -p $(GENERATED_RESOURCES) && for file in Exo2-ExtraBold.ttf logo-mark.png; do \
		cmp -s design/export/$$file $(GENERATED_RESOURCES)/$$file || cp design/export/$$file $(GENERATED_RESOURCES)/$$file; \
	done
	xcodegen generate --quiet
	@mkdir -p $(RESOLVED_DEST) && cp Package.resolved $(RESOLVED_DEST)/Package.resolved

build: sim generate
	$(WAIT_TURN)
	scripts/build-fingerprint.sh forget
	set -o pipefail; xcodebuild $(XCB_FLAGS) build -project $(PROJECT) -scheme Apex \
		-destination '$(SIM_DEST)' -derivedDataPath $(DERIVED) | $(BEAUTIFY)

# The Fast scheme's test list (project.yml) is written by hand. A package test target left out of it would run
# nowhere and nothing else would say so, so every one but ScreensTests (simulator only) must be in the scheme.
check-fast-scheme: generate
	@for target in $$(perl -0ne 'print "$$1\n" while /\.testTarget\(\s*name:\s*"(\w+)"/g' Packages/ApexKit/Package.swift); do \
		[ "$$target" = ScreensTests ] || grep -qF 'BlueprintName = "'"$$target"'"' $(PROJECT)/xcshareddata/xcschemes/Fast.xcscheme || \
			{ echo "error: $$target is not in the Fast scheme. Add it under schemes.Fast.test.targets in project.yml." >&2; exit 1; }; \
	done

# The Mac-only loop: no simulator. A pass records the sources' fingerprint as it was before the run, which is what
# the stop gate compares against (scripts/hooks/stop-gate.sh).
fast: check-fast-scheme
	$(WAIT_TURN)
	fp="$$(scripts/hooks/swift-fingerprint.sh)"; set -o pipefail; xcodebuild $(XCB_FLAGS) test -project $(PROJECT) -scheme Fast \
		-destination 'platform=macOS' -derivedDataPath $(DERIVED) | $(BEAUTIFY) && \
		scripts/hooks/swift-fingerprint.sh record "$$fp"

SWIFT_DIRS := App Widgets Packages/ApexKit/Sources Packages/ApexKit/Tests SnapshotTests UITests

# swift-format owns formatting; SwiftLint owns everything else. Both are strict. check-gateways.py holds every
# imported module to what scripts/gateways.txt says of it: an outside dependency to its one place, and nothing
# imported that the table does not list.
lint:
	swiftlint lint --strict --quiet
	python3 -I scripts/check-gateways.py
	swift format lint --strict --recursive $(SWIFT_DIRS)

format:
	swift format format --in-place --recursive $(SWIFT_DIRS)

# Unit tests for the Claude Code hook scripts.
test-hooks:
	bats scripts/hooks/tests

# Unit tests for the scripts in scripts/, and for this file's recipes (scripts/tests/makefile.bats). The mock
# renderer's tests run only on a branch that changed it (scripts/tests/mocks.bats).
test-scripts:
	bats scripts/tests scripts/testflight/tests

# Fixture tests for the SwiftLint custom rules.
test-lint:
	scripts/test-lint-rules.sh

# Dead-code scan (.periphery.yml, strict), on this checkout's simulator. The build is made here, into a folder of
# this checkout, and Periphery reads its index. Left to build for itself, Periphery 3.8 keeps one build folder under
# ~/Library/Caches for each project name and scheme, whatever the checkout: two checkouts on one Mac then share an
# index, and each one's scan reports the other's files as unused (issue 104). It has no option for where that
# folder goes. The build is the one Periphery makes (Sources/XcodeSupport/Xcodebuild.swift in its repository), less
# its ENABLE_BITCODE=NO: nothing here asks for bitcode, and Xcode has built none by default since 14.
# Not $(DERIVED): an index the other builds write to keeps what they recorded of a file that has changed since.
# Periphery warns on every run that Xcode must not be running: Xcode never writes to this folder.
# In CI this is also the clean build: the app and its simulator tests, compiled for the simulator from a fresh
# copy, with no simulator booted. CI runs no simulator test (issue 101), so code that only compiles on Ben's Mac
# fails here.
UNUSED_DERIVED := $(CURDIR)/.build/unused/DerivedData

unused: generate unused-run

unused-run: sim
	$(WAIT_TURN)
	xcodebuild $(XCB_FLAGS) build-for-testing -quiet -project $(PROJECT) -scheme Apex -parallelizeTargets \
		-destination '$(SIM_DEST)' -derivedDataPath $(UNUSED_DERIVED) CODE_SIGNING_ALLOWED=NO \
		DEBUG_INFORMATION_FORMAT=dwarf COMPILER_INDEX_STORE_ENABLE=YES INDEX_ENABLE_DATA_STORE=YES
	periphery scan --skip-build --index-store-path $(UNUSED_DERIVED)/Index.noindex/DataStore

# Everything CI's `checks` job runs, which is all of CI (.github/workflows/ios.yml). `fast` is the Mac slice: it compiles for macOS every
# module the Fast scheme's tests reach, so UIKit or an iOS-only API in one of them fails here. SwiftUI compiles on
# macOS, so only the lint rule catches that import.
# It starts by regenerating: a committed Generated/ file that differs from what its source gives fails here.
# The map check fails when scripts/test-map.txt names a test class that does not exist or leaves one out.
# It ends with the unused-code scan, whose build is the clean build of the app and its simulator tests.
ci-checks: generate
	@[ -z "$$(git status --porcelain -- ':(glob)**/Generated/**')" ] || \
		{ echo "error: generated files differ from the committed ones: run make -C apex-ios generate and commit" >&2; exit 1; }
	scripts/affected-tests.sh --check-map
	$(MAKE) --no-print-directory lint test-hooks test-scripts test-lint fast unused-run

# Simulator test runs, all through scripts/sim-tests.sh. It builds once, boots the simulator (`make boot`, after the
# build: the script says why), runs the tests without building again and
# appends a line per run to .build/test-runs.log.
# Each of them waits its turn (scripts/mac-turn.sh): one simulator test run at a time on this Mac, whatever the
# checkout, and a calm Mac before its tests are timed. `make build`, `make fast` and the other heavy work outside a
# run wait for a run that holds the Mac, and then hold nothing (WAIT_TURN).
#   make retest ONLY="<Target/Class[/test]> …"  while fixing: no build; refuses when the sources changed since the last one
#   make affected                               at the end of a task: the classes the branch's changes touch
#                                               (scripts/test-map.txt; BASE=<ref>, default origin/main)
#   make gate                                   before a merge: every simulator test, and the result posted on the
#                                               pushed commit as the `mac-gate` status
#   make steady ONLY="<Target/Class[/test]>"    a named test, RUNS times in a row (default 10), stopping at the first
#                                               failure: what a new journey passes before it merges. Every run's
#                                               result bundle is kept (.build/results/steady-<run>.xcresult)
#   make snapshots-record [ONLY=…]              rewrites each picture's reference that fails or is missing. A non-zero
#                                               exit is expected: the library reports recording as a failure. Run
#                                               `make retest ONLY=<the classes>` to confirm green
SIM_TESTS = ONLY='$(ONLY)' BASE='$(BASE)' RUNS='$(RUNS)' SIM_DEST='$(SIM_DEST)' XCB_FLAGS='$(XCB_FLAGS)' \
	PROJECT='$(PROJECT)' DERIVED='$(DERIVED)' scripts/sim-tests.sh

affected: sim generate
	@$(SIM_TESTS) affected

retest: sim
	@$(SIM_TESTS) retest

# The gate posts its result on GitHub (scripts/mac-gate.sh says when, and when not). The script runs the tests
# through a make of its own, `gate-tests`, which is handed nothing from this make's command line: no variable given
# to `make gate` can narrow what the posted result covers.
gate:
	@scripts/mac-gate.sh

gate-tests: sim generate
	@$(SIM_TESTS) gate

steady: sim generate
	@$(SIM_TESTS) steady

snapshots-record: sim generate
	@$(SIM_TESTS) record

# A designed state's recorded picture beside its mock, for the eye: build/compare/<state>.png. Open it.
compare:
	@[ -n "$(STATE)" ] || { echo "usage: make compare STATE=<designed state, such as home.noProgram>" >&2; exit 1; }
	@swift scripts/compare-snapshot.swift "$(STATE)"

# A contact sheet of frames from the app launching into a designed state, for checking a motion's order and timing:
# build/frames/<state>.png, 10 frames a second for DURATION seconds (default 2). Needs ffmpeg. Open it.
frames: build boot
	@[ -n "$(STATE)" ] || { echo "usage: make frames STATE=<designed state> [DURATION=<seconds>]" >&2; exit 1; }
	@SIM_DEVICE='$(SIM_DEVICE)' APP_PRODUCT='$(APP_PRODUCT)' BUNDLE_ID="$(call bundle_id,$(APP_PRODUCT))" scripts/frames.sh "$(STATE)" $(DURATION)

# Run on this checkout's simulator, in a designed state when one is named (`STATE=home.noProgram`). The simulator is
# named, never `booted`: another worktree's simulator may be booted too.
run: build boot
	xcrun simctl install '$(SIM_DEVICE)' '$(APP_PRODUCT)'
	xcrun simctl launch --terminate-running-process '$(SIM_DEVICE)' "$(call bundle_id,$(APP_PRODUCT))" $(if $(STATE),-State $(STATE))

# Build for an iPhone, install it and launch it, in a state when one is named (`STATE=lab.motion`). Needs the phone
# connected (by cable or over the local network), unlocked and trusted. The phone is settled before the build, so a
# missing one fails at once. Its name is read from the environment, never pasted into the recipe: a name may hold an
# apostrophe. A running copy is stopped first, so the launch lands in the state. The `--` ends devicectl's own
# options: without it `-State` is read as one of them.
export DEVICE
device: generate
	$(WAIT_TURN)
	@device="$$DEVICE"; [ -n "$$device" ] || device="$$(scripts/paired-iphone.sh)" || exit 1; \
	set -o pipefail; set -x; \
	xcodebuild $(XCB_FLAGS) build -project $(PROJECT) -scheme Apex -configuration $(DEVICE_CONFIG) \
		-destination 'generic/platform=iOS' -derivedDataPath $(DERIVED) -allowProvisioningUpdates | $(BEAUTIFY) && \
	xcrun devicectl device install app --device "$$device" '$(DEVICE_PRODUCT)' && \
	xcrun devicectl device process launch --terminate-existing --device "$$device" -- "$(call bundle_id,$(DEVICE_PRODUCT))" \
		$(if $(STATE),-State $(STATE))

# The real APEX on the iPhone (segment 17, Ben's install pick A, 2026-12-08): `make device` built in Release. Its data
# is Ben's own once he switches, so it is installed only from the fetched origin/main tip, as APEX Dev is. No state:
# a Release build ignores every launch flag. The first build signs in Xcode's account (-allowProvisioningUpdates),
# which makes APEX's App ID, its profile and its iCloud container.
device-release:
	@$(MAKE) --no-print-directory device DEVICE_CONFIG=Release STATE=

# Archive APEX Dev (CONFIG=Debug) or APEX (CONFIG=Release) for the App Store and upload it to TestFlight: the iOS
# TestFlight workflow runs this (/.github/workflows/ios-testflight.yml). Needs ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH
# (the .p8 file), BUILD_NUMBER and WHOOP_WORKER_KEY_PATH in the environment; see scripts/testflight/archive.sh.
testflight-archive: generate
	$(WAIT_TURN)
	@CONFIG='$(CONFIG)' PROJECT='$(PROJECT)' DERIVED='$(DERIVED)' XCB_FLAGS='$(XCB_FLAGS)' scripts/testflight/archive.sh

# Replace design/export with a new export (design/README.md), list what that changed against git (`??` is a new
# file, ` D` a removed one, ` M` a changed one, `!!` one an ignore rule would keep out of git), then render the
# reference images again.
design-import:
	@[ -n "$(ZIP)" ] || { echo "usage: make design-import ZIP=<path to the export zip>" >&2; exit 1; }
	python3 -I scripts/design-import.py "$(ZIP)" design/export
	@git -c core.quotePath=false status --short --untracked-files=all --ignored -- design/export
	@$(MAKE) --no-print-directory mocks

# Render the reference image of every designed state in design/states.json, or of one (`STATE=home.noProgram`).
# Needs Google Chrome and the network: the demos load React from unpkg. Never run in CI; the images are committed.
# It waits its turn first (WAIT_TURN): Chrome draws every state.
mocks:
	$(WAIT_TURN)
	python3 -I scripts/render-mocks.py design/states.json design/mocks $(STATE)
