# Launch screen (follow-up 1 of the final export)

**Superseded in part (perf1, 2026-12-03):** Ben asked for no mark ("with how fast it loads i think maybe no logo"); the launch screen is now `LaunchBackground` alone and `LaunchMark` is deleted (`design/README.md`, issue 264). What follows is the history.

Worker perf1, 2026-12-03. One small pull request, branch `feat/ios-launch-screen` from main.

## What is locked

`design/export/launch-decisions.md`, 1b (Ben: "Yeah B i think"); the README's "Launch screen" rule; `docs/decisions/2026-12-02-design-export/changes.md`, "Launch screen" and follow-up row 1:

- Apple's launch screen (`UILaunchScreen` in the Info.plist), the app icon's A mark centred on APEX's background (#090A0C) in the icon's white, nothing else.
- No splash of APEX's own after it: Home appears as soon as it is ready. (2a, the creed on the program review's last frame, is the review's, not this PR's.)
- Today: `project.yml` sets `INFOPLIST_KEY_UILaunchScreen_Generation: YES`, a blank launch screen.

## Where the mark comes from

The icons were drawn by scripts that were not kept (`design/README.md`, "The app icon"): `AppIcon` is the old app's icon as it is (`apex-rn/assets/icon.png`), the logo mark in white on near-black. Measured on 2026-12-03:

| Image | Size | What it holds |
|---|---|---|
| `App/Assets.xcassets/AppIcon.appiconset/icon.png` | 1024 px, no alpha | the mark in #E6E2E1 (its most common bright pixel; #E7E3E2 and #E5E3E1 at the edges of the range) on #161019, the mark 544 × 587 px of it (x 240–783, y 218–804) |
| `apex-rn/assets/logo-mark.png` | 3810 × 4092 px, alpha | the same mark alone, in #EFEFEE, on transparent (aspect 1.074, the icon's mark 1.079) |
| `design/export/logo-mark.png` | 114 × 132 px, alpha | the same file as `apex-rn/assets/logo-mark-small.png` (same SHA-1): too small for a launch screen |

So the launch mark is the old app's large mark (`apex-rn/assets/logo-mark.png`), read only (nothing under `apex-rn/` changes). It is scaled and filled with the icon's white, #E6E2E1, as 1b says ("in the icon's white"). No new mark is drawn. The icon cannot be cropped instead: its mark is on #161019, which would show as a box on #090A0C.

## The asset

- **`App/Assets.xcassets/LaunchMark.imageset`**: one PNG at 3x, with alpha: the mark in #E6E2E1. The launch screen draws an image at its own size in points, centred.
- **Its size: the mock is silent**, since 1b's shot is not in the export. Default: the mark as wide on the screen as on the icon, 544 / 1024 of the width. On the iPhone 17's 402 pt that is **214 × 231 pt (642 × 693 px)**. Then iOS's launch zoom, which grows the icon to the screen, carries the mark at the size it already has. This follows 1b's own line: "The mark carries on from the icon you just tapped". **NEEDS BEN** (a smaller mark is one number in the script).
- **Copied into apex-ios** (the lead, 2026-12-03): the processed PNG is `App/Assets.xcassets/LaunchMark.imageset/launch-mark.png`; nothing in the build reads `apex-rn/`, and the pull request touches apex-ios only.
- Made once by a short Core Graphics script, not kept, as the icons were:
  1. Draw `logo-mark.png` scaled into 642 × 693 px.
  2. Fill #E6E2E1 with `sourceIn`, keeping the mark's alpha.
  3. Write the PNG.
  The recipe and the numbers are in this file, and the design README's "The app icon" gets one line for it.
- **`App/Assets.xcassets/LaunchBackground.colorset`**: #090A0C in sRGB, the value of the token `field-base` (`design/tokens.json`). The launch screen takes only a named colour from the asset catalogue, so the value is written a second time here. A Mac test holds the two equal: it reads `tokens.json` and the colour set's `Contents.json`, as `DesignedStateTests` reads the repo's files.

## `project.yml` and the Info.plist, for APEX and APEX Dev

- Drop `INFOPLIST_KEY_UILaunchScreen_Generation: YES`. `UILaunchScreen` is a dictionary, with no `INFOPLIST_KEY_` build setting of its own.
- **`App/Info.plist`**, new, holding that key alone:
  ```xml
  <key>UILaunchScreen</key>
  <dict>
      <key>UIColorName</key><string>LaunchBackground</string>
      <key>UIImageName</key><string>LaunchMark</string>
  </dict>
  ```
  This is the widget's pattern: `Widgets/Info.plist` holds only its `NSExtension`, and the generated keys are merged in (`GENERATE_INFOPLIST_FILE: YES` stays).
- `Apex` target: `INFOPLIST_FILE: App/Info.plist`, and `App/Info.plist` excluded from `sources`, as the widget does. The comment "No Info.plist file until a key needs one" becomes "an Info.plist only for the key with no build setting: the launch screen".
- **Both apps:** the keys are the target's, under `settings.base`, so Debug (APEX Dev) and Release (APEX) get the same launch screen. The Dev icon's band is the icon's alone. The launch screen is the A mark and nothing else, per 1b.

## Docs

- `docs/areas/map.md`: `App/Info.plist` and the two new assets on the `App/` lines.
- `design/README.md`, "The app icon": the launch mark's line (where it comes from, its white, its size, the default).
- `docs/roadmap.md`: the Launch row marked done.

## Proof

1. `make generate` and `make build`. Then read the built app's `Info.plist` (`plutil -p`): `UILaunchScreen` should hold both names, and `Assets.car` should hold `LaunchMark` and `LaunchBackground` (`xcrun assetutil --info`).
2. `make fast`: the colour test, watched failing first against a wrong value.
3. **A cold launch on the simulator.** iOS keeps a picture of an app's launch screen, so first remove APEX Dev from this checkout's simulator (`xcrun simctl uninstall`; no boot by hand). Then `make frames STATE=home.noProgram DURATION=2`: it installs, launches cold and writes 10 frames a second as a contact sheet (`build/frames/home.noProgram.png`). The frames must show the mark centred on #090A0C during the launch, then Home, with no screen in between. Copy the sheet to `~/projects/apex/apex-ios/build/launch/` and open it.
4. `make affected` (the app's project changed), `make lint`, `make unused`.
5. A fresh boot of the simulator, then `make gate` after the push. Review by a second agent, merge, `make -C apex-ios device`. On the phone the launch screen shows only once iOS drops its cached picture (a restart of the phone, or deleting and reinstalling APEX Dev). This is a phone-only check for Ben.

**Not verified here:** a Release (APEX) build. There is no make target for one; the keys are the target's own and the same for both configurations.

## NEEDS BEN

- The mark's size: as wide on the screen as on the icon (214 pt on an iPhone 17), the default taken where the mock is silent. The picture: `~/projects/apex/apex-ios/build/launch/needs-ben-mark-size.png`, the icon beside a launch frame from the simulator's recording.

## Hand-off

- Done: everything in the plan; `make fast`, `make lint`, `make build`, `make affected` (everything, exit 0), `make unused` green; the cold launch recorded on a calm Mac (`build/launch/cold-launch-frames.png`: the icon zooms into the mark, about 0.9 s, then iOS fades straight into Home).
- In flight: the pull request, its review and the gate.
- Next: merge on green, `make device`, report.
