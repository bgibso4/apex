# Past programs (issue 285, the picks page's pick 4, 2026-12-04)

**Asked** (the lead's picks page, pick 4, with fix1's mocks, kept in `img/` as JPEGs, 780 px wide): where does a program that has ended live, how is its story replayed, and does a program ended early get a story?
- **Where:**
  - A: a Past section at the foot of Programs (`img/h-a-way-in.jpg`, `img/h-a-list.jpg`).
  - B: a Past programs card on Progress opening its own page (`h-b-way-in`, `h-b-list`, `h-b-list-end`, `h-empty`).
  - C: in History, a past program's group opening its run (`h-c-history`).
- **The story:**
  - a Tonal "Replay the story" button in the summary's top card (`h-summary-past-run`, `h-summary-ended-early`);
  - or a glass ▶ button at the bar's right (`h-summary-alt-bar-button`).
  - Both open the story as a replay (`h-story-replay`).
- **Ended early:** every run gets a story (`h-story-ended-early`), or finished runs only.

**Ben's words** (the picks page's "Copy my answers", verbatim):
- "4 Past programs, where: Something else (see my note)  [note: Cell Progress with its own page but also does the programs list have an empty top right corner we could put a history up there that is specifically program history]"
- "4 Way into the story: The Replay the story button"
- "4 Story for a program ended early: Yes, every run gets a story"
- Later the same day, through the lead: "I actually wanna see mocks for both and I think the card on the progress should be something a little bit more prominent than just the all exercises. I think it needs to be [its own] section but like a bigger card."

**Decided:**
- **The Past programs page** (B's page: `h-b-list`, `h-b-list-end`, and `h-empty` for no past programs). One card per run, grouped by the year it ended, the newest first: the dates, the name, the bar, then Sessions · Weeks · PRs. Each card opens that run's Program summary.
- **"Replay the story":** a Tonal button at the foot of the summary's top card. The story opens as a replay: ✕ returns to the summary, and there is no "View program summary" at the foot.
- **A program ended early gets a story too.** Frame 1 says "Ended in week N" in grey, with its weeks and dates, and the bar moss to where it stopped.

**The ways in, asked again with their own mock** (requested 2026-12-04 after his second words; the pictures in `img/ways-in/`):
- **Progress:**
  - p0: a link row under All exercises, for comparison;
  - p1: the latest past program's card with an "All past programs · 4" footer row;
  - p2: the last three as rows;
  - p3: one quiet card of totals;
  - p1 under All exercises, the other place it could sit;
  - p1's empty card.
- **Programs:** h0, the page as it is; h1, a round glass icon button; h2, a text button.

**His words, the third paste** (verbatim):
- "Past programs, the card on Progress: 1, the latest program's card"
- "Past programs, where on Progress: At the foot, after Training"
- "Past programs, the button on Programs: The icon button"

He was told that the same glyph opens History on the Workout tab and in Calendar, and did not ask for another.

**Decided, the ways in:**
- **Progress:** a "Past programs" section of its own at the foot, after Training, holding one card (p1).
  - The card's body is the latest past program, drawn as the page's own card, and opens that program's summary.
  - A quiet footer row inside the card, "All past programs · 4" with a chevron, opens the page.
  - With none yet, the card stays and says so (`p1-progress-latest-empty`).
- **Programs:** the app's round glass bar button at the top right (h1), `clock.arrow.circlepath`, opening the page.

**Designed and deferred:**
- Option A's compact rows: kept in `h-a-list`. The plan says they could replace B's cards if the cards feel heavy, keeping B's way in.
- Option C's run cards in History.
- The glass ▶ bar button for the story (`h-summary-alt-bar-button`).
- The ways in not picked: p0's link row, p2's rows, p3's totals card, p1 under All exercises, and h2's text button.
- Still to decide, carried from issue 285 (fix1's plan): a run stores only its program's id. An old run's summary and story therefore follow the built-in program as the code holds it today. This is to be decided before any built-in program next changes.

**Defaults taken, NEEDS BEN:**
- A run over New Year is grouped under the year it ended.
- A run of a program this build no longer has is left out, and logged.

**Recorded elsewhere:**
- `design/README.md`, "Decided by Ben";
- fix1's plan `build/fix1/plans/past-programs.md` (not in the repo), and its PRs;
- `docs/areas/progress.md` and `docs/areas/program-summary.md`, once built.
