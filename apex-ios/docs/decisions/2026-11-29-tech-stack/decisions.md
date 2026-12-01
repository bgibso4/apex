# The technology stack (2026-11-29)

The page: [page.html](page.html).

Decided, with his words, in `apex-ios/docs/specs/2026-11-29-tech-stack-decisions.md` and `apex-ios/AGENTS.md` ("Data", "Hard rules"): SQLite through GRDB behind its gateway; tables designed with their first screen and never shaped by the old app; protocols owned by the domain; UUIDs; moments in UTC with the time zone; backup iCloud first, Cloudflare possibly second; the Live Activity in scope; MetricKit for crashes. "Everything outside the app is reached through a gateway ... This is foundational."
