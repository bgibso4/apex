# Notifications and the Settings rows they unblock (fix1, 2026-12-03)

**Brief:** `lead-durable/briefs/notifications.md`. **Ben, 2026-12-03:** "Yes, use Apple's notification permission" (`docs/decisions/2026-12-03-notifications/`). Two PRs: `feat/ios-notifications` (the gateway, the permission, Rest timer and Pain check-in's switch), then the reminders.

## What exists

- **The gateway exists in part.** `Screens/RestBanner/RestBannerPresence.swift` is the only place that imports `UserNotifications` (`scripts/gateways.txt`). It schedules the rest-over banner (one local notification, `rest-over`) and asks the permission the first time a rest starts.
- The Live Activity (`Screens/LockScreen/`, ActivityKit) needs no permission and is not a notification: not touched.
- **I extend it, not add a second.** The folder becomes `Screens/Notifications/`, with its `gateways.txt` row, and holds the banner and the permission's gateway.
- The README and the Settings demo say:
  - Rest timer: "when a rest ends with APEX closed". That is the rest-over banner, which already exists; the switch turns it on or off.
  - Pain check-in: "the morning after a run". That is the 8:00 reminder (PR 2). In PR 1, the brief has the switch hide Home's check-in when off.

## PR 1

- **Storage:**
  - `setting` gains `rest_timer` and `pain_check_in` (`on` | `off`). No row means on: the mock draws both on, and both work today.
  - `NotificationSettings` and `NotificationSettingsStorage` go in Training; `Store+Settings.swift` implements them.
- **The migration** is v21 (worked on as v22; at merge it took the next number main lacked, per RULES.md):
  - `setting`'s CHECK listed every name and value, so each new setting cost a table rebuild. Several are coming (Cardio focus, Apple Health, WHOOP).
  - The store's typed setters are the only writer, and a read falls back to the default on a value it does not know. So this rebuild keeps the shape checks (id, times, a name and a value not empty) and stops listing names in SQL: the last rebuild for a new setting. `data.md` says so.
- **The gateway:**
  - `ScreenModels/Notifications/NotificationPermissions.swift` holds the protocol: `permission() async -> NotificationPermission` (`undecided` | `allowed` | `declined`) and `ask() async -> NotificationPermission`.
  - `Screens/Notifications/SystemNotifications.swift` is the one conformer, on `UNUserNotificationCenter`.
  - Mac tests use a fake of the protocol, because the real centre needs an iOS app bundle and the system's prompt.
  - The pictures use a fixed one (TestSupport), because a picture can't show the system's state.
- **Settings** (`SettingsModel`):
  - Rest timer reads on when stored on and allowed.
  - Switching it on asks only when undecided. Allowed: stored on. Declined, now or before: stays off, and the line shows.
  - Switching it off stores off.
  - The permission is read again each time Settings shows, so one revoked in iOS Settings reads off there.
  - Pain check-in: stored as switched, with no permission in PR 1.
  - The declined line goes under the Notifications footer: "Notifications are off for APEX. Allow them in iOS Settings." The link is the system's notification settings (`UIApplication.openNotificationSettingsURLString`). The words are mine: NEEDS BEN.
- **The banner obeys:**
  - A `WorkoutPresence` in ScreenModels passes the banner its glance only while Rest timer is stored on, and ends it otherwise. It is Mac-tested.
  - `RestBannerPresence` no longer asks: without permission the system drops the banner.
- **The check-in obeys:** `CheckInModel` reads `pain_check_in`. Off: no card. It is Mac-tested.
- **Pictures:** `settings.general` and `settings.kilograms`. The switches are live and on (permission allowed in the designed state), as the mock draws them.

## PR 2 (branch `feat/ios-notification-reminders`, stacked on PR 1 until it merges)

- **One way to schedule (DRY with the banner).**
  - ScreenModels gets `Notice` (its kind, which is its identifier, title, body, when it fires). The gateway, renamed `Notifications` since it is more than the permission now, gains `replace(_ kind:, with: Notice?) async -> Bool`. `SystemNotifications` implements it: the banner's remove-then-add moves there from `RestBannerPresence`. So does the delegate that shows nothing in front.
  - The rest banner and the two-hour alert are each a `NoticePresence` (ScreenModels, a `WorkoutPresence` with a `PlugQueue`), Mac-tested with the fake. `RestOverNotice` became `Notice(restOver:)`. `Screens/Notifications/` keeps only the system conformer, which also passes a tapped notice to `AppModel.open`.
- **The two-hour alert (issue 283)** is `NoticePresence.longWorkout`.
  - Each glance asks for one notice, `long-workout`, at the workout's start + 2 h: "Still training?" / "<session> has been open for two hours." Ending the workout takes it away.
  - No switch of its own. It is delivered only while iOS allows.
  - A plain reminder: tapping opens the app. Issue 283 left buttons (end at the last set / keep going) undecided: NEEDS BEN.
- **The check-in's 8:00 reminder** (run-check-in part 2).
  - The rule is pure and Mac-tested. Newest logged run, Pain after not given, Pain check-in on: a notice `pain-check-in` at 8:00 in the phone's zone on the day after its day, when that is still ahead. Otherwise none.
  - It comes from the check-in's own read (`CheckInModel.reminder`), and Home asks for it after every read (`HomeModel.refresh`). Every write rings the store's bell, and the app refreshes on each ring and on each return to the foreground, so one place sees every save, edit, answer, delete and switch. That's simpler than the scene phase first planned here.
  - Tapping it opens Home with the check-in sheet open.
  - Words: "How’s the pain today?" / "Rate Wed’s 3.4 mi run." (NEEDS BEN).
- **The Pain check-in switch now needs the permission** for its reminder.
  - Switching it on asks while undecided, as Rest timer does. It is stored on whatever the answer, because Home's card needs no permission. Declined shows the same line.
  - NEEDS BEN: the switch reading on while the reminder can't be delivered.

## NEEDS BEN

- The declined line's words.
- Both switches default to on. That means stored on: Rest timer's banner still needs the permission, which only Settings asks. So until he switches Rest timer on once in Settings, no banner reaches him, though the default reads "on" in storage. Settings shows it off until then. APEX Dev may already be allowed from the old first-rest prompt.
- Pain check-in's switch hides Home's card (the brief); its morning reminder comes in PR 2.

## NEEDS BEN (PR 2)

- The words: the two-hour alert's "Still training?" / "Lower has been open for two hours.", and the reminder's "How’s the pain today?" / "Rate Wed’s 3.4 mi run.".
- The two-hour alert is a plain reminder that opens the Workout tab. Issue 283's buttons (end at the last set / keep going) are not built.
- Pain check-in reads on while iOS declines, since Home's card still works; only the reminder can't come.
- No prompt until a switch is turned on, per Ben's decision. So on a fresh install, the 8:00 reminder and the two-hour alert are dropped by iOS until he switches Rest timer or Pain check-in on once. The other way would be asking at the first notice scheduled.
- A tapped notification closes the Program review if it is open.

## PHONE-ONLY

- The system prompt on the first Rest timer switch.
- Declining it.
- Revoking in iOS Settings.
- A banner delivered with the app closed.
- While Apple's prompt is up, the switch shows off, then on after Allow.
- PR 2: the 8:00 reminder arriving, and tapping it opens Home with the sheet; the two-hour alert arriving, and tapping it opens the Workout tab; neither shows with APEX open.

## Hand-off

- 2026-12-03 ~17:40: plan and decision record written; nothing built. The migration's name is v22 for now.
- 2026-12-03 ~19:50: PR 1 built (1d0ff8c, 7d03632, 20ad44f), second review taken (NoNotifications undecided, three tests added, NEEDS BEN caveat). make fast green; make affected: only settings.* changed, re-recorded. Next: merge main, renumber the migration, push, PR, gate, merge, make device, report; then PR 2.
- 2026-12-03 ~19:55: merged origin/main (75798e2); main still ends at v20, so the migration is renamed v22 → v21.
- 2026-12-03 ~20:05: PR #312 open; the first gate failed on time only (load 91). The lead allowed one quiet re-run, which waits for two calm readings. PR 2 planned above; nothing of it built yet.
- 2026-12-03 ~20:35: #312 merged (47ca01cb). make device installed, but the launch failed (phone locked). PR 2 written on feat/ios-notification-reminders (gateway rename and replace, Notice, NoticePresence, the reminder from Home, Pain check-in asks, taps), not compiled yet: make fast waits for seg5v's gate lock.
- 2026-12-03 ~20:50: PR 2 committed (53118e6). Review taken: NoticeQueue shared by NoticePresence and Home, tests for taps and reminder removal, plan brought up to date, NEEDS BEN (PR 2) written. Build and make fast queued behind the gate lock.
- 2026-12-03 ~23:00: PR 2 head 5c632bc (main merged with #319, v22 kilograms; no migration of mine). make fast, build, lint, unused all green; affected 49 passed. Next: push, PR, gate under the lock, merge, make device, report.
