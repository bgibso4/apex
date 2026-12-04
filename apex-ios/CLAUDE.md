@AGENTS.md

# Claude Code notes

Rules, commands and the definition of done are in AGENTS.md. This file holds what is specific to Claude Code.

## Where we are

Which segments are done and what comes next: `docs/roadmap.md`.
What each screen and layer does today, and its rules: its area file under `docs/areas/` (AGENTS.md, "Before you touch X, read Y").

## Hooks (committed in the root `.claude/settings.json`, scripts in `apex-ios/scripts/hooks/`)

- **Stop / SubagentStop gate** (`stop-gate.sh`): runs `make fast` only when the branch changed Swift under `apex-ios/` and the Swift content fingerprint differs from `apex-ios/.build/apex-fast-green` (any edit method; survives commits). Failing tests and compiler errors lead the block message. After 3 failed attempts it hands back with a message. Internal errors block loudly. If `jq` is missing it fails open with a message.
- **The stop gate waits for a gate turn**: before it runs `make fast`, a gate-turn lock younger than 12 minutes in the main checkout (`apex-ios/build/gate-turn/lock`) makes it wait until the lock goes, 12 minutes at most, then it runs as always; it never skips. A turn still held after those 12 minutes blocks instead, since `make fast` now waits for it too (`scripts/gate-turn.sh`, shared with every Mac-loading make target). Nothing to build, no wait. When the wait and a build would not fit its own 1100 s deadline (Claude Code stops hooks at 1200 s), it blocks with "stop again in a few minutes", which is not a failed attempt (`docs/areas/keeping-it-fast.md`, "Gate turns"; Ben, 2026-12-03).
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
