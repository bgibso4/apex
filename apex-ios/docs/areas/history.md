# History

Moved word for word from `apex-ios/AGENTS.md` on 2026-12-02. AGENTS.md is the core every session reads first; read this file when its table "Before you touch X, read Y" sends you here.

History lists every finished workout, newest first (`HistoryModel`, `ScreenModels/History/`; history-decisions, the Locked table; plan `docs/plans/2026-12-01-history.md`).

- **Pushed from Calendar's History button** (calendar-decisions, "History list") and from the Workout tab's. A row opens its Session detail, pushed over History, with the card press (below).
- **One read, walked oldest first** (`HistoryEntry.entries`): each workout's numbers are `WorkoutSummary`'s, the same sets and PRs Workout complete said, its PRs judged against every workout before it, of any run (`LiftHistory.adding`). A workout of a program or session this build lacks fails the read. Home's refresh, which the bell reaches, reads it again while it is on the path.
- **A row** (`HistoryRow`): the session's name, "17 of 17 sets" and its PRs in moss, the date at the right; the time under it on a day with two workouts (9b), in the workout's zone; the grey Moved tag (`Tag(isQuiet:)`) when it was done on another day than its run planned it (`ProgramRun.sessions(inWeek:of:)`, so a pause or a changed week moves the plan; a session a pause left undated is never Moved).
- **A group is a run** (`HistoryGroup`): "Pillars · Aug 3" and "35 sessions", the count gone while a pill, the search or the filter narrows the list; a block starts a card under its dotted label ("Strength · Sep 7", only for a program of more than one block), a new month a card with no label (2a).
- **The pills** (`QuickPill`): All · PRs · Upper · Lower · Runs. Upper, Lower and Runs are the session's kind, which a program states for each session by hand (`Program.Session.kind`), never read from a name. **The search** matches the session's name and the exercises logged in it, ignoring case. **The filter** (`HistoryFilter`): Body part (`Exercise.bodyParts`, the groups of each built-in exercise's muscles, written by hand), Session, Program, Exercise; inside a group OR, across groups AND; the options are what History holds. The picks apply at once.
- **No cardio row and no folded run line**: nothing logs cardio apart from a session yet (the Run tab).
- **Ben's decisions page, 2026-12-03 (`docs/decisions/2026-12-03-decisions-page/`):** a row takes the card press every card takes (`.cardPress`; Ben on the phone: "We probably should align the clicks together").
