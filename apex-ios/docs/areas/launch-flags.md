# Launch flags

Moved word for word from `apex-ios/AGENTS.md` on 2026-12-10. AGENTS.md is the core every session reads first; read this file when its table "Before you touch X, read Y" sends you here.

Debug builds only, so APEX Dev only; a Release build ignores them. Parsed in `Core/Launch/LaunchOptions.swift`.

| Flag | Does |
|---|---|
| `-UITest` | no animations (UIKit's are switched off, and what arrives with motion is in place from the start: `docs/areas/pushed-screens-and-motion.md`), and the database is `uitest.sqlite`, the UI tests' own, beside APEX Dev's `apex.sqlite`: a UI test never opens the data he tries things on, and no Debug build opens APEX's ("Two apps") |
| `-FreshData` | with `-UITest` only: that database is removed before it is opened, so the app starts from nothing. Alone it does nothing: no flag removes the real database |
| `-State <name>` | opens the app in a designed state (`make run STATE=`), or with the device lab open at an exhibit (`lab.motion`). An unknown name stops the app with a message listing the known ones |
| `-Maxes` | with `-UITest -FreshData` only: the fresh database starts with 200 lb for every main lift, so Start asks for no est. 1RM (only `StartAsksJourneyTests` walks the ask) |
| `-RunTwoDaysAgo` | with `-UITest -FreshData` only: the fresh database starts with a run two days back and no Pain after, so Home's check-in asks about it (`CheckInJourneyTests`) |
| `-Running <program id>` | with `-UITest -FreshData` only: the fresh database starts with that program running from today, so only Start's own journeys walk Start |
| `-Today <yyyy-mm-dd>` | with `-UITest` only: the app's one clock is moved by whole days to that day, the time of day real (`LaunchClock`). Every journey's launch passes Thursday 2026-08-20 (`JourneyDay`) |
| `-Weight lb\|kg`, `-Distance mi\|km` | the real app stores that units setting at launch, and it stays until a flag or Settings changes it. A value that is no unit is ignored |
