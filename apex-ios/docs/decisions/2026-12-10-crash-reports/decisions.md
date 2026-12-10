# How crash reports leave the phone (2026-12-10)

**Asked:** segment 17 (cutover, `docs/roadmap.md`). Ben chose MetricKit for crashes on 2026-11-29 (`docs/specs/2026-11-29-tech-stack-decisions.md`); the roadmap leaves "how the reports get off the phone" to him. He is about to use the native APEX day to day, installed straight from the Mac for now and through TestFlight soon (2026-12-08). A technology choice, so it goes to him before anything is built.

**Shown:** `page.html`. The claude.ai link goes here once the lead has put it on the picks page.

- **Free with TestFlight, whichever is picked:** TestFlight builds' crashes reach App Store Connect and Xcode's Organizer by themselves, usually within a day; Apple says whatever the phone's analytics setting (some forum reports disagree). Not enough alone: nothing before TestFlight, and the Organizer's hang and memory figures are counted across users, so with one user they may never show. Filing Cabinet relies on this alone (its foundations spec deferred MetricKit and an "Export diagnostics" screen).
- **A (recommended): APEX's iCloud Drive folder.** Each MetricKit report written as a file in a `Diagnostics` folder of the backup's container (`iCloud.com.cadre.apex`, APEX Dev's `iCloud.com.cadre.apex.dev`), through the backup's existing iCloud gateway (`ICloudDrive.swift`), not a second one; an agent reads it on the Mac and symbolicates it with the installed build's dSYM, which the Mac keeps for each direct install. Ben does nothing; minutes after the next open; free; stays in his iCloud; expected to work before TestFlight (MetricKit on a development-signed install is not confirmed by Apple, for any of A, B or C: a test crash proves it before anything relies on it). Needs the Mac signed in to his iCloud with iCloud Drive on; old reports trimmed.
- **B: the Cloudflare Worker.** A new route and table on `apex-health-api`, with a key so only APEX posts. Seconds after the next open; readable from any session; free tier. **Touches production** (his sign-off, `AGENTS.md` "Merging"); `PRIVACY.md` gains a line.
- **C: kept on the phone, shared by Ben.** A Diagnostics row in Settings opens the share sheet. Waits on him, which the segment means to avoid.
- **Built the same way for all three:** MetricKit imported in one place, behind an APEX-owned protocol that receives a report (`scripts/gateways.txt` holds MetricKit's line); where it goes is one piece behind it. iOS 27's new Swift `MetricManager` (MXMetricManager is legacy there; WWDC 2026 session 222), since APEX targets iOS 27.
- **Set aside:** a third-party crash service (Sentry, Crashlytics): not clearly better for one user, an outside SDK and an outside company holding the data; could sit behind the same protocol later. TestFlight alone: blind before TestFlight.

**Chosen:** pending.

**Designed and deferred:** written when Ben answers.
