# Ben's stack decisions, 2026-11-29 (from the lead)

Ben read the tech stack page (a copy is beside this file: apex-tech-stack.html; in this repository it is `2026-11-28-tech-stack.html`) and answered. His words are quoted where the wording matters.

## Decided by Ben

1. **Storage library: GRDB.** "I like the idea of the SQL database. I think that's more extensible."
2. **New tables, designed only for the redesign.** "I do not want this design to be affected by the old database information. We will worry about backfilling all that old data later. I want this design to be uninfluenced by that. You can read them if you want... I want to do this right." So: no table, column or name is shaped by the React Native app's schema. Bringing old records over stays a later segment. Nothing about it in this pull request.
3. **Named protocols in front of the database.** He picked this. Screen models depend on a small named protocol per area that says what that area needs from storage; `Store` is one implementation.
4. **UUIDs** identify every record the user creates.
5. **Time.** "For dates, we 100% need to use this as UTC stored in the database. Every good software stores dates in UTC and converts them to local time on the UI... imagine I am on vacation and I do a workout and it's in a different time zone. I would want it to record the correct time zone."

## How the lead reads number 5 (told to Ben; he may still object, so the pull request stays a draft)

- **A moment** (a workout started, a set logged, a row created or changed) is stored as a UTC instant, in one format everywhere, with a CHECK on its shape. Where the moment is something Ben did (a workout, a set), the row also stores the IANA time zone it happened in (for example `Pacific/Honolulu`), so the app can show the time it was where he was, and so "which day did this count for" has one answer.
- **A calendar day in a plan** (a program starts on Monday 3 August) is not a moment and has no time zone. It stays a date, `2026-08-03`. Storing it as a UTC instant is the classic off-by-one-day bug. The lead has told Ben this is the one place the rule is not literally "UTC".

## The lead's calls, made under "make sure we're building this extensibly"

- Every table of user data carries `created_at` and `updated_at` as UTC instants. A backup that is restored into a phone holding newer data needs them to tell which copy of a row is newer, and adding them later means guessing values for old rows.
- GRDB is imported by `Store` and its tests only (as built).
- The protocols live with the code that uses them (not in `Store`), are small, and are named for what an area needs. Tests keep using the real store in memory; no fake is written until something needs one.

## Also decided, for later segments (write them into the roadmap, build nothing now)

- **The live workout's Live Activity is in scope.** "This should be a live activity."
- **Backup: iCloud first.** "Primarily iCloud we can start with. Cloudflare can maybe be a secondary backup." Cloudflare existed because the React Native app could not store into iCloud natively.
- **MetricKit** for crash reports: yes.
- **Charts** need an investigation before the Progress segment.
- Ben has thoughts on the tests and will come back to them; issue 101 (the ceiling) waits for him.

## Added later the same day (from the lead's message to the worker; not in the file as the lead first wrote it)

- **The time rules are confirmed by Ben on both points:** moments in UTC with the time zone beside what he did, and a plan's calendar day as a plain date.
- **The protocol rule is general, and foundational.** Ben: "when you are depending on a third party or an external dependency outside of the app. These all need to be interfaced and communicated through a gateway... such that you are easily able to change what it is plugged into. It should never [leak] that logic into the main code base... a different server, a different database, or a different library, even charting libraries... make sure that all of these are gated correctly. This is foundational."
- **The lead's reading of its scope:** every third-party package and every outside system (the database library, iCloud, Cloudflare, Whoop, crash reporting, a charts library, the Live Activity framework) is imported in exactly one module or folder, behind a protocol or a component of our own that the rest of the app uses; nothing else imports it or names its types. SwiftUI itself stays as it is, inside `Screens`.
- **Held by a check, not by memory:** `scripts/gateways.txt` and `scripts/check-gateways.py`, in `make lint`. That is a change to what lint checks, which normally waits for Ben: he asked for the gating himself, and the lead names it to him before pull request 102 merges.

## Added after the first rework was reviewed (the lead's next message to the worker)

- **The storage protocols live in `Training`, not beside the screen models.** The lead: "my instruction was wrong." The domain owns the contract, `Store` implements it, `ScreenModels` uses it, and `Store` must not depend on `ScreenModels`. A storage user that is not a screen (a backup, an import) needs a home for its contract too.
- **The gateway check denies by default.** "Leave a dependency out and nothing holds it" was the hole. Every module imported anywhere under `apex-ios/` is classified: free to import (the Swift and Apple basics, our own modules, the test frameworks in tests; SwiftUI and UIKit stay governed by their existing rule), or on a gateway line with its place. An import of anything unclassified fails and says how to classify it.
- **A failed read of the store must never look like empty data.** Ben's phone has no console. The lead's default: the model holds a failed state with the reason, the screen shows it plainly with a system component and the tokens, a Mac test proves a failing read gives that state, and the journey fails if it appears. It is not a designed state: a gap in the mocks, for Ben.

How these are applied is in `apex-ios/AGENTS.md`: "Data", and the gateway rule under "Hard rules".
