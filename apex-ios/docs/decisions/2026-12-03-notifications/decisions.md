# Notifications: Apple's permission (2026-12-03)

**Asked** (by the lead, in chat, no page): when Ben first switches a notification on in Settings, does APEX use Apple's own permission prompt, with no screen of its own first? And if he declines, does the switch go back off, with a line pointing to iOS Settings?

**Ben's words:** "Yes, use Apple's notification permission."

**Chosen:**
- Apple's own prompt, the first time he switches a notification on (Rest timer, or Pain check-in once its reminder is built). No custom screen before it.
- Allowed: the switch stays on.
- Declined, now or before: the switch goes back off, and a line under the group says to allow notifications for APEX in iOS Settings, with the system's link to them.
- Allowed once and revoked later in iOS Settings: the switch reads off the next time Settings shows.
- The rest-over banner no longer asks on the first rest: Settings is where the permission is asked.

**Designed and deferred:** nothing. The Settings demo draws only the switches. It draws neither the prompt nor a declined state, so the line's words are the worker's (NEEDS BEN).

**Recorded elsewhere:** `docs/areas/settings.md`; the plan `docs/plans/2026-12-03-notifications.md`.
