@AGENTS.md

# Claude Code notes

Rules, commands and the definition of done are in AGENTS.md. This file holds what is specific to Claude Code.

## Where we are

The foundation is done (plans 1 to 5, and the Mac's gate of issue 107): the first screen, the simulator test loop on Ben's Mac with its result posted to the pull request, and CI running `checks`. Product segments follow `docs/roadmap.md`. Segment 1a is done (pull request 102): the store, through GRDB behind its gateway, and Programs, the Library, opened from Home. Segment 1b is done: a program's preview (the top card, Weeks, Start), a run that ends when the next one starts, and Home showing the program the app is on. Segment 1c is done: the preview's Weeks | Progression switch and Progression (main lifts in pounds from the est. 1RM, or in percentages with none; the lift and block sheets, on the app's first sheet), est. 1RMs in the database, and a week that opens on the day its program says (Sunday for Ben's). Segment 1d is done: every pushed screen is built on `PushedPage` (it opens on its small title, and a pull down brings in the large one), Programs' labels and cards rise in, a card presses in, the week bars grow, and what arrives with motion is still in every picture (`AGENTS.md`, "Pushed screens and motion"). Segment 2 is split in five (`docs/roadmap.md`), and 2a is done: the active program's overview, read only (the top card with the week the run is in, Weeks with This week and every week's dates, Progression with each lift's work this week, ••• with Browse programs), opened from Home's card and from the active card in Programs, on one content model and one page shared with the preview (`AGENTS.md`, "A program's two screens"). 2b is done: End program in the overview's menu, asked in the system's confirmation dialog, the run's last day written (the first write after Start; no migration), and Home's "No Active Program" naming what ended from the database; it lands on Home until the Program summary exists (segment 15). 2c is done: Pause program and Resume program (the menu, the system's dialog, the paused card growing open over the top card), a table of pauses (migration `v4`), and a run's dates worked out from its pauses, by whole weeks, with nothing dated past a pause that is still open; `make mocks` can tap the ••• button, so the states behind the menu have mocks. Ben's first review on the phone (Programs and the preview, 2026-11-30) is fixed: week bars true to scale, room under a page's last card, sheets with the mock's solid fill, bars that grow only on a program's own screen, a card press that shows on a tap (`design/README.md`, "Decided by Ben" and "Decided on the phone"). 2d is done: Change schedule in the overview's menu (a sheet as tall as its content: seven day pills, Your week, the line that says when, Save with the success haptic), a table of the days Ben chose for his week to open on (migration `v5`), and a run's weeks worked out from them: the week in progress stays, the next opens on the chosen day, every session keeps its place. The program overview is complete but for a session's preview (2e, with segment 4). Next is segment 3, Home with a program. A technology choice goes to Ben before its segment starts (`docs/roadmap.md`).

## Hooks (committed in the root `.claude/settings.json`, scripts in `apex-ios/scripts/hooks/`)

- **Stop / SubagentStop gate** (`stop-gate.sh`): runs `make fast` only when the branch changed Swift under `apex-ios/` and the Swift content fingerprint differs from `apex-ios/.build/apex-fast-green` (any edit method; survives commits). Failing tests and compiler errors lead the block message. After 3 failed attempts it hands back with a message. Internal errors block loudly. If `jq` is missing it fails open with a message.
- **Format on edit** (`format-on-edit.sh`): formats edited Swift files under `apex-ios/`.
- **Guards** (PreToolUse): `guard-generated.sh` blocks edits to the generated `.xcodeproj` and `Generated/` under `apex-ios/`; `guard-hook-bypass.sh` blocks the git hook-bypass flags named in AGENTS.md's hard rules; `guard-status-post.sh` blocks any Bash command that names GitHub's commit-status endpoint, so the `mac-gate` result is posted by `make gate` alone (AGENTS.md, "Merging"). It is a speed bump: it reads one command's text, so a path built from variables or a script file written to make the call gets past it, and it also blocks harmless mentions of the path (put those in a file).
- A green stop gate means the Mac tests pass. It does not compile `Screens` or the app: run `make build`.
- No hook acts on work outside `apex-ios/`, except the two Bash guards (git hook bypass, commit status), which read every Bash command in the repo.
- Hook behaviour is covered by `make test-hooks`. Changing hook config needs Ben's OK.

## Verification

Use the `ios-verifier` agent for build and test evidence (see the definition of done in AGENTS.md). Ask it for the make targets, not raw `xcodebuild test`.

## Workspace

- Personal agent tooling (XcodeBuildMCP, Axiom, SwiftUI skills) comes from arsenal via `arms apply`: local scope, never committed.
- The root `.claude/settings.json` (project hooks) IS committed, by approved exception. **Never commit** `.claude/skills/`, `skills-lock.json`, `.claude/settings.local.json`, `.claude/launch.json` or `.herdr/`.
