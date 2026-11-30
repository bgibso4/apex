# The pushed screen's large title, and the motion · Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Every pushed screen opens on its small title and a pull down brings in its large one; Programs' labels and cards rise in on arrival, a card presses in when tapped, and the week bars grow from the left once per visit, with every picture still.

**Architecture:** `Core` gains `TitleReveal`, the demo's arithmetic for the two titles' opacity. `Screens/DesignSystem` gains `PushedPage`, the one page every pushed screen is built on (the scroll view, both titles, the resting position, the bar's soft edge), and three pieces of motion: `Arrives` (the one place that knows a view arrives once and that arrivals are still when the app's animations are off), `risesIn(order:)` and `CardPressStyle`; `BlockBars` grows its bars through `Arrives`. `ScreenModels` gains the two orders the stagger needs: a section's `cardsBefore` and a bar's `week`. Motion values are new tokens.

**Tech Stack:** SwiftUI (`ScrollPosition`, `onScrollGeometryChange`, `containerRelativeFrame`, `scrollEdgeEffectStyle`), Swift Testing for Mac tests, XCTest pictures. No new package or framework.

**Spec:** `apex-ios/docs/roadmap.md` segment 1d; `docs/superpowers/handoff.md` (repo root), "Do now"; `design/export/APEX README.md`, "Pushed screens", "Large titles", "Content top", "Program screens motion" and "Locked moments"; `design/export/motion-decisions.md` (m9, m11, p5, Home turn 30); the reference builds `design/export/app/preview.dc.html` (the `_h1` script at its foot) and `design/export/app/library.dc.html` (the delays). Rules: `apex-ios/AGENTS.md`; `design/README.md`, "Decided by Ben" and "Decided on the phone".

## Global Constraints

- Every hard rule in `apex-ios/AGENTS.md` holds: tokens only (a measurement with no token is a named private constant citing its design source), no shadows, no accessibility work, one primary type per file, `package` access between modules, Swift Testing for Mac tests.
- Only `Screens` imports SwiftUI or UIKit. `Core` and `ScreenModels` build for macOS.
- `withAnimation` and `.animation` take a `Tokens.Motion` value. The snappy spring's bounce is 0.3 (Ben, on the phone).
- No lint config, hook config, test tolerance or time limit changes. A journey may take 20 s, a picture test 2 s for each state.
- Another worker (`mock-taps`, issue 114) owns `scripts/render-mocks.py`, `design/states.json`, `design/mock-frame.html`, `design/mocks/` and `design/README.md` outside its decision sections. This plan touches none of them. `origin/main` is merged in before the merge.
- Only `apex-ios/` and `docs/superpowers/handoff.md` change.
- Motion is what only a phone can judge: build to the design's values from tokens, and list under VERIFY ON DEVICE in the report anything whose feel is a guess.

## What the spike found (2026-11-29, iOS 27.0 simulator)

- A `ScrollPosition(id:anchor:)` given as the starting position is not honoured: the page opens at its very top. `position.scrollTo(y:)` with the title's measured height, from `onChange(of:initial:)`, is.
- Left on automatic, the bar draws a hard background with a hairline whenever the page is scrolled from its top, so at rest too. `.scrollEdgeEffectStyle(.soft, for: .top)` shows nothing at rest and blurs what scrolls under: the README's "soft blurred edge, no hard bar line".
- `Color.clear.containerRelativeFrame(.vertical)` behind the content makes a short page tall enough to rest.

## Defaults taken (each goes in the report under NEEDS BEN)

1. **The page stays where it is left.** Pulled down, the large title stays showing, as in the demo; it does not spring back and nothing snaps to one title or the other.
2. **The large title has no tracking.** The demo draws -0.4; the README's `tab-title` is 28/800 with none.
3. **The system's soft edge stands in for the demo's drawn one.** It blurs the part of the large title that is under the bar while the page is half pulled; the demo draws no edge until content scrolls under.
4. **A card pressed in does not dim.** The demos also darken it to 90%; the Motion tile's locked choice (m11) is "Press in to 98% + spring back" over "Dim only", and the README names the scale alone.
5. **"Springs back" is the snappy spring** (300 ms, bounce 0.3): the demo's curve is 300 ms with an overshoot. In and back out use the same spring.
6. **The curve of the rise and of the bars is `cubic-bezier(.2,.8,.2,1)`,** from the demos and `motion-decisions.md` (Home turn 30). The bars start 200 ms after their card starts to rise, a value only the Library demo holds: token `bars-after-rise`.
7. **A visit is a push.** The rise and the bars play when a screen is pushed and not again when it is come back to, so a swipe back shows the screen whole. Home's card for the active program grows its bars when it first appears.
8. **The token `motion.duration.chart-bars` becomes the animation `motion.animation.chart-bars`** (500 ms with the curve above). Nothing used the duration.
9. **Programs' failure view has no large title:** it is not a page that scrolls.
10. **The preview does not rise in.** The README gives the rise to Programs; the preview's bars grow.
11. **The rise starts as the push starts,** so the first cards rise while their screen is still sliding in. The demo has no push to wait for.
12. **Every card rises, those below the fold too,** each at its own delay: the sixth is in place 0.7 s after arrival, seen or not.
13. **A tap on the status bar** scrolls the page to its top, the large title showing, as on any scroll view.
14. **The large title wraps onto as many lines as it needs** (Exercise turn 49a); the small one stops at two.
15. **Programs' failure view keeps the system's inline title** in the system's own weight: it is not a designed state.

## Review Focus

1. **A page shorter than the screen.** Expected: it still rests on its small title and can be pulled. Seen in the spike; `PushedPage` holds the minimum height. No committed test: no designed state is short.
2. **A title too long for the bar.** Expected: the small one stops at two lines with …, the large one wraps and the page rests below all of it. Seen in the spike; the rest is measured, never a constant.
3. **A picture taken while something arrives.** Expected: nothing is caught mid-way, and the pictures are the same before and after the motion. Pinned in Task 3: the picture classes pass unchanged, and are seen to fail with the still rule removed.
4. **Coming back to Programs from a preview.** Expected: nothing replays, the cards are whole during the swipe back. Held by `Arrives` keeping its state while the screen is in the stack. Seen in a screenshot after a swipe back (Task 5); the recording meant to show the swipe itself was not usable.
5. **Scroll positions far from rest.** Expected: the titles do not change and the screen does not redraw on every scroll tick. Pinned in Task 1: `TitleReveal` is equal for every position under the bar.

---

### Task 0: The numbers before

- [x] With a clean tree, check out `origin/main` (detached), run `make -C apex-ios gate-tests` three times, note test time, the five slowest and the Mac's load each time. Check the branch out again.

### Task 1: The page every pushed screen is built on

**Files:**
- Create: `Packages/ApexKit/Sources/Core/TitleReveal.swift`, `Packages/ApexKit/Tests/CoreTests/TitleRevealTests.swift`
- Create: `Packages/ApexKit/Sources/Screens/DesignSystem/PushedPage.swift`
- Modify: `Packages/ApexKit/Sources/Screens/Programs/ProgramsScreen.swift`, `Packages/ApexKit/Sources/Screens/ProgramPreview/ProgramPreviewScreen.swift`
- Record: the references under `SnapshotTests/__Snapshots__/` that change (the small title is now the token's 17/700). Four did; `preview.lift` still matched, its sheet covering the bar

**Interfaces:**
- Produces: `TitleReveal(scrolled: Double, rest: Double)` with `large` and `small`, opacities from 0 to 1; `PushedPage(title: String) { content }`, which sets the navigation title itself and gives the content its content-top. The content brings its own side padding.

- [x] **Step 1: The failing tests** in `TitleRevealTests`: at rest `large == 0`, `small == 1`; pulled 9, 18, 36: `large` 0.25, 0.5, 1; pulled 2, 10, 18: `small` 1, 0.5, 0; pulled past the top: 1 and 0; every position under the bar equals rest; a page not measured yet (`scrolled: 0, rest: 0`) equals rest.
- [x] **Step 2:** `make fast` fails: no `TitleReveal`.
- [x] **Step 3:** `TitleReveal`: `pulled = rest - scrolled`, `large = pulled / 36`, `small = (18 - pulled) / 16`, each held between 0 and 1; the three numbers are named constants citing `_h1`.
- [x] **Step 4:** `make fast` passes.
- [x] **Step 5:** `PushedPage`. A scroll view over a column: the large title (`tab-title`, 11 pt under the bar, its foot 17 pt above the content), then the content with `content-top` above it, in front of `Color.clear.containerRelativeFrame(.vertical)`. The title's layout height is `rest`; `onChange(of: rest, initial: true)` scrolls to it. `onScrollGeometryChange(for: TitleReveal.self)` reads `contentOffset.y + contentInsets.top`. The small title is a `principal` toolbar item (`screen-title`, two lines). `.scrollEdgeEffectStyle(.soft, for: .top)`.
- [x] **Step 6:** Programs and the preview use it. Programs' failure view keeps the system's inline title.
- [x] **Step 7:** `make build`, `make fast`, `make lint`. Shut the simulator down, `make snapshots-record`, `make affected`. `make compare STATE=` for `programs.active` and `preview.weeks`; open both and one reference of each other state.
- [x] **Step 8: Commit**, naming the changed references and why.

### Task 2: Motion tokens

**Files:**
- Modify: `design/tokens.json`; generated: `Packages/ApexKit/Sources/Screens/DesignSystem/Generated/Tokens.swift`

- [x] **Step 1:** In `motion.animation` add `rise` (`bezier`, 0.42, control `[0.2, 0.8, 0.2, 1]`) and `chart-bars` (`bezier`, 0.5, the same control). In `motion.duration` remove `chart-bars`, add `rise-stagger` 0.055 and `bars-after-rise` 0.2. In `motion.distance` add `rise` 12. In `motion.scale` add `card-press` 0.98.
- [x] **Step 2:** `make generate`, `make build`, `make fast`, `make lint`, `make test-scripts`. Commit with the generated file.

### Task 3: Programs rises in, and pictures stay still

**Files:**
- Create: `Packages/ApexKit/Sources/Screens/DesignSystem/Arrives.swift`, `Packages/ApexKit/Sources/Screens/DesignSystem/RiseIn.swift`
- Modify: `Packages/ApexKit/Sources/ScreenModels/Programs/ProgramsSection.swift`, `ProgramsModel.swift`, `Packages/ApexKit/Sources/Screens/Programs/ProgramsScreen.swift`
- Test: `Packages/ApexKit/Tests/ScreenModelsTests/ProgramsModelTests.swift`

**Interfaces:**
- Produces: `ProgramsSection.cardsBefore: Int`, how many cards the sections above it hold. `Arrives { hasArrived in … }`, a view whose content is told `false` until it first appears and `true` from then on, and `true` from the start when `UIView.areAnimationsEnabled` is false. `View.risesIn(order: Int)`. `EnvironmentValues.arrivalDelay: TimeInterval` (default 0): how long after its screen arrives a chart inside this view starts; `risesIn` sets it to its own delay plus `bars-after-rise`.

- [x] **Step 1: The failing tests** in `ProgramsModelTests`: with a run, `sections.map(\.cardsBefore) == [0, 1]`; with none, `[0]`.
- [x] **Step 2:** `make fast` fails. Add `cardsBefore`, set in `makeContent`. `make fast` passes.
- [x] **Step 3:** `Arrives` and `risesIn(order:)`: clear and `Tokens.Motion.Distance.rise` low until arrived, animated with `Tokens.Motion.rise.delay(Double(order) * Tokens.Motion.Duration.riseStagger)`.
- [x] **Step 4:** In Programs a card rises at `section.cardsBefore` plus its index, and a label with its first card (the Library demo's delays: 0, 0, 55, 55, 110, …).
- [x] **Step 5:** `make build`, `make lint`, `make affected`: every picture passes with no reference changed. Then, not committed: start `Arrives` at `false` always and run `ProgramsPictureTests`; note whether it fails, and put the line back.
- [x] **Step 6:** `make frames STATE=programs.active` with the simulator's slow animations on; open the sheet. Commit.

### Task 4: A card presses in, and the bars grow

**Files:**
- Create: `Packages/ApexKit/Sources/Screens/DesignSystem/CardPressStyle.swift`
- Modify: `Packages/ApexKit/Sources/ScreenModels/Programs/WeekBar.swift`, `ProgramCard.swift`, `Packages/ApexKit/Sources/Screens/DesignSystem/BlockBars.swift`, `Screens/Programs/ProgramsScreen.swift`, `Screens/Home/HomeScreen.swift`
- Test: `Packages/ApexKit/Tests/ScreenModelsTests/ProgramsModelTests.swift`

**Interfaces:**
- Produces: `WeekBar.week: Int`, the week's number in its program, from 1. `ButtonStyle.cardPress`.

- [x] **Step 1: The failing test:** a card's bars, taken across its blocks, have `week` 1 to the program's week count, in order.
- [x] **Step 2:** `make fast` fails. Add `week`, from the number `Block.all` already counts. Passes.
- [x] **Step 3:** `BlockBars` draws inside `Arrives`: a bar is scaled to no width from its leading edge until arrived, animated with `Tokens.Motion.chartBars` delayed by `arrivalDelay + Double(bar.week - 1) * Tokens.Motion.Duration.chartBarStagger`. A bar's identity in its `ForEach` is its week.
- [x] **Step 4:** `CardPressStyle`: the label at `Tokens.Motion.Scale.cardPress` while pressed, animated with `Tokens.Motion.snappy`. Programs' cards that open a preview and Home's card use it in place of `.plain`.
- [x] **Step 5:** `make build`, `make fast`, `make lint`, `make affected` (no reference changes). `make frames` for `programs.active` and `preview.weeks`, slow animations on; open both.
- [x] **Step 6:** Commit.

### Task 5: Seen with a finger, then docs, evidence, review, merge

- [x] A scratch UI test, never committed, on the real app with animations on: push Programs, pull down, let go, scroll up, press a card, swipe back; screenshots and a recording through it. Open them.
- [x] `make unused`. `AGENTS.md` (the map's design-system line, "Designed states" on pictures and arrivals), `apex-ios/CLAUDE.md` "Where we are", the roadmap tick.
- [x] Merge `origin/main` in. One `ios-verifier` agent for the evidence, one fresh reviewer agent. Take what the review finds.
- [x] Push, open the pull request, `make -C apex-ios gate` (three timed runs of `gate-tests` first, with the load), CI `checks` green on the head commit.
- [x] Rewrite `docs/superpowers/handoff.md`, merge, delete the branch, report to the lead with NEEDS BEN and VERIFY ON DEVICE.

## What changed against this plan while it was built

- **The page is kept at rest until a finger moves it** (Task 1, Step 5). The plan's one `scrollTo` from `onChange(of: rest)` put Programs at rest and left the preview at its top, under the picture test and under a journey's real push, though not when the same state was launched by hand: the request is lost when the scroll view has not finished arriving, and its size and insets come in an order that differs between the three. `PushedPage` now answers every change of the scroll view's geometry by scrolling to rest, until `onScrollPhaseChange` first reports a finger. The first references recorded for the preview were of the wrong position and were never committed.
- **Tasks 2 to 4 were built together and are two commits**, the tokens and then the motion: the rise, the press and the bars share `Arrives` and one edit of `ProgramsScreen`.
- **Task 3, Step 5, the still rule taken out:** four pictures failed (`programs.active` and three of the preview's) and the run's test time went from 34.0 s to 40.6 s. With it in, all eleven pass with no reference changed.
- **Task 5's recording was not usable.** With a UI test driving the app the simulator's recorder wrote no frame between the tap and the end of the push, at full speed and in slow motion. What was seen instead: nine screenshots through a real push, a finger pull, a scroll and a swipe back at full speed; the rise and the bars in `make frames STATE=programs.active` with slow animations on, under the app's launch zoom. The press was not seen at all.
- **Step 6 of Task 1** left Programs' failure view with the system's inline title, set on that view alone.
- **The review** found nothing Critical and two Important things. Taken: the page is put at rest again when its title is measured late; and the report says exactly what of the motion was seen on a real push. While taking the first, Programs' picture showed a page at rest under the titles of a page at its top: with one more request in the frame, the scroll view's last report was never delivered. So until the page is first moved its titles are drawn as at rest and wait for no report. Also taken: any scroll phase counts as moved (a finger down before it moves the page, the status bar's scroll to the top); the rise and the bars animate their own properties alone; `arrivalDelay` moved beside what sets it; a short page seen with the final code, under Programs and under the preview's Start bar; ten steady runs of each journey; defaults 11 to 15 above. `scrollPosition(id:anchor:)` with a starting id was tried as a way to need no request at all: not honoured either. Not taken: `position.isPositionedByUser` in place of the page's own flag (what it says of a status-bar scroll is not known); the delays' arithmetic stays in the views with no Mac test.
- **`origin/main` was merged in** after pull request 115 (the mocks re-rendered, the three preview states ordinary). No picture reference changed for it.
