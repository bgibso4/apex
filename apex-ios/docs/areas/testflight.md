# TestFlight

Ben, 2026-12-08: TestFlight set up like Filing Cabinet's ("that one has worked quite well"). **APEX Dev uploads by itself after every merge to main; the real APEX uploads only when Ben asks.** Direct installs from the Mac (`make device`, `make device-release`) are unchanged. Builds go to the internal group (Ben) only, never to an external group. Crashes come through TestFlight and App Store Connect, with no reporting of the app's own (Ben, 2026-12-10, `docs/decisions/2026-12-10-crash-reports/`).

## The workflow

`/.github/workflows/ios-testflight.yml`, after Filing Cabinet's `testflight.yml`:

- **APEX Dev** (the Debug build, `com.cadre.apex.dev`): when the iOS workflow (`ios.yml`) finishes green on a push to `main`. Skipped when only docs and Markdown changed under the iOS paths since the last APEX Dev upload. A merge of the React Native side starts no iOS run, so no upload.
- **APEX** (the Release build, `com.cadre.apex`): Actions › iOS TestFlight › Run workflow on `main`, or `gh workflow run ios-testflight.yml --ref main`. Refused off `main`, and until the iOS workflow has passed for the newest commit on `main` that touched the iOS paths.
- `plan` (Linux, seconds: `scripts/testflight/plan.sh`) decides; `upload` runs on the `xcode-27` runner, which CI's `checks` also needs (`docs/areas/ci.md`): an upload holds it about as long as a `checks` run. One upload of each app at a time, none cancelled; a newer APEX Dev run waiting replaces an older one waiting, which loses nothing.
- The build number is the workflow's run number, one count for both apps. A re-run keeps the number, so re-run only a run that failed before its upload.
- A fork never reaches the secrets: `workflow_run` fires only for this repository's pushes to `main`, `plan` checks the run's repository, and only people who can write to the repository can dispatch.

## Signing and the upload

`make testflight-archive CONFIG=Debug|Release` (`scripts/testflight/archive.sh`), as Filing Cabinet's:

- The archive is signed by automatic signing with **one Apple Development certificate kept for CI** (Ben, 2026-12-10, option 1): the secrets `APPLE_DEV_CERT_P12` (base64) and `APPLE_DEV_CERT_PASSWORD`, imported into a keychain of the job's own with a random password and deleted when the job ends (`scripts/testflight/keychain.sh`). The API key lets Xcode make or fetch the development profiles. Filing Cabinet's ad-hoc archive cannot be used: APEX's iCloud entitlement needs a provisioning profile, and Xcode refuses an ad-hoc archive of it ("Apex requires a provisioning profile"). A Debug archive is APEX Dev as `make device` builds it, with symbols in a dSYM (TestFlight's crash reports) and no debug dylib; the export's distribution signing drops its `get-task-allow`.
- The export re-signs with the team's cloud-managed distribution certificate through the App Store Connect API key (Admin) and uploads (`scripts/testflight/ExportOptions.plist`, whose team must be `Signing.xcconfig`'s). Neither step registers an app ID: a new capability or extension needs one signing build from the Mac first (`make device`, `make device-release`).
- The CI certificate lasts a year. When it expires the upload fails at the archive: make a new one and set both secrets again.
- The workflow counts the team's development certificates before and after, and fails when the run made one (`scripts/testflight/asc.swift`): automatic signing must have used the imported one.
- `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption: NO` (`project.yml`): only Apple's encryption, so no export compliance question per build. `App/PrivacyInfo.xcprivacy` declares no tracking, no data collected, and `UserDefaults` for the app's own use (CA92.1).

## Secrets

Repository secrets, read only by the `upload` job: `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` (the App Store Connect API key, the team's, shared with Filing Cabinet), `APPLE_DEV_CERT_P12` and `APPLE_DEV_CERT_PASSWORD` (the CI certificate), and `WHOOP_WORKER_KEY`. The repository is public: each key is written to a file in the job's temp folder (the certificate into its own keychain), passed by path, printed nowhere, and deleted when the job ends.

The WHOOP Worker key reaches the app as on the Mac, through the build phase `scripts/whoop-worker-key.sh`, which reads `WHOOP_WORKER_KEY_PATH` when it is set and the Keychain otherwise. An upload whose archived app has no key fails before it uploads. **Temporary:** App Attest replaces the shared key (Ben, December 2026); with it go the secret, its file in the workflow, and `WHOOP_WORKER_KEY_PATH` in both scripts.
