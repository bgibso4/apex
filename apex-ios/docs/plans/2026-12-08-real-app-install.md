# The real APEX on the phone from the Mac (segment 17, step 1)

Brief: lead's `realapp` (Ben, 2026-12-08, install pick A: a direct install from the Mac first).

## What differs between the two apps (found, nothing to change)

| | APEX (Release) | APEX Dev (Debug) | Where |
|---|---|---|---|
| Bundle id | `com.cadre.apex` (widgets `.widgets`) | `com.cadre.apex.dev` | `Signing.xcconfig` |
| Name, icon | APEX, `AppIcon` | APEX Dev, `AppIconDev` | `Signing.xcconfig` |
| Data | its own container, `apex.sqlite` | its own container | bundle id |
| iCloud container | `iCloud.com.cadre.apex` | `iCloud.com.cadre.apex.dev` | `project.yml` entitlements from `APP_BUNDLE_ID`; both in `App/Info.plist` |
| Device lab, sample history, lab backup | none: every Lab file is `#if DEBUG` whole (`LabDebugOnlyTests`) | yes | `ApexApp.swift`, `AppModel`, `RootScreen`, `HomeScreen` |
| Launch flags (`-UITest`, `-State`, …) | ignored: `LaunchOptions(isDebugBuild: false)` parses nothing | parsed | `Core/Launch/LaunchOptions.swift` |
| Recovery without WHOOP | nothing | sample numbers | `RecoverySources.app(isDebugBuild:)` |
| WHOOP Worker key | same Keychain item (`apex-health-worker-key`), same build phase | same | `scripts/whoop-worker-key.sh` (no config check) |
| Bring over old records (pick 8) | in Settings | in Settings | `SettingsScreen.bringOverRow` |

## The change

- `make device-release`: `make device` with `DEVICE_CONFIG=Release`, no state. `make device` is now built for
  `DEVICE_CONFIG` (default Debug); the product path follows it. Nothing else in the recipe changes, so its
  safety is the same (`make device` refuses no checkout: installing from the fetched origin/main tip is the lead's rule).
- Tests in `scripts/tests/makefile.bats`; docs: AGENTS.md "Two apps" and Commands, `docs/areas/commands.md`.

## Proof

- [x] `make test-scripts`: 255, no failures
- [x] Release build for a device, CI's way (unsigned, `generic/platform=iOS`): succeeds; the app is `com.cadre.apex`,
  APEX, `AppIcon`, widget `com.cadre.apex.widgets`, WHOOP key present, no Lab or launch-flag strings in the binary;
  `APP_BUNDLE_ID` in Release is `com.cadre.apex`, so the iCloud container is `iCloud.com.cadre.apex`
- [ ] `make build`, `make fast`, `make lint`
- [ ] PR, checks, mac-gate, review, merge
- [ ] One install from the merged origin/main tip, if the phone is reachable
