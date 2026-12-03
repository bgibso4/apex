# Settings — decisions log

Same rules as the other logs: every option in `Settings Explorations.dc.html` carries a stamp. **Locked** = stands · **Rejected** = turned down · **Superseded** = replaced by a later turn. Only the owner locks or rejects. **Highest turn number wins.**

## Scoping · 2026-12-01
Today's app (apex-rn, app/settings.tsx): Training (Units lbs | kg, weight only and not saved; Edit Current 1RMs, not wired), Program (active program + Stop: Keep Data / Delete Data), Supplementary goals (Pinned to Nav Bar: Running, not wired), Integrations (WHOOP connect / disconnect, working), Backup & data (Export Backup, Import Backup, working), Dev tools (Load / Clear Sample Data, Clear All Data), "APEX v0.1.0". New iOS app: no Settings yet (Home's gear unwired); dev tools in the Lab (press and hold Home's wordmark, Debug builds); Whoop source to come.
Ben: "look at the existing app to first check what settigs we have there" then "what do you think? Are we missing anything?"
Claude proposed: Units (weight and distance, one switch), Cardio focus, Notifications (rest timer; pain check-in the morning after a run), WHOOP and Apple Health (write workouts and runs), Export and Import backup, Privacy policy and the version. Stop program stays as End program (overview •••); dev tools stay in the Lab; Delete all data left out; Edit Current 1RMs moves to Exercise detail (a manual est. 1RM for a lift with no history or after a layoff; to design there). Optional, offered: weight rounding (nearest 5 vs 2.5 lb), automatic iCloud backup.
Ben (2026-12-01): "sounds good" — read as the proposed list, without the two optional ones (to confirm in chat).

### Turn 1 · 2026-12-01 · the screen
Same in both: pushed screen; groups and order Units, Cardio focus · Notifications · WHOOP, Apple Health · Backup · Privacy policy, Version; Units one setting (lb · mi | kg · km).

| Id | Option | Stamp |
|---|---|---|
| 1a | Everything on one screen: segmented Units, Cardio focus pull-down, switches, Export / Import rows, iOS footers under the groups (Claude's pick) | Unreviewed |
| 1b | iOS drill-in rows: value + chevron, each opens a menu or its own page | Unreviewed |
To add (not Settings): Exercise detail, setting est. 1RM by hand.

Ben (2026-12-02): "Should the lb and mile units be separated? Definately leaning A though" — leaning 1a (not locked).

### Turn 2 · 2026-12-02 · units, one switch or two
README's "one setting" was Claude's wording, not Ben's choice; open.

| Id | Option | Stamp |
|---|---|---|
| 2a | One switch: lb · mi \| kg · km (as 1a) | Unreviewed |
| 2b | Two rows: Weight lb \| kg, Distance mi \| km (Claude's pick) | Unreviewed |
Ben (2026-12-02): "2b yeah" **Locked:** 2b (Weight lb | kg and Distance mi | km, two settings; pace follows distance). 2a not picked. README Units rule updated.
Ben (2026-12-02): "yeah lock 1a too" **Locked:** 1a (everything on one screen: controls in the rows, iOS footers). 1b not picked.

### Turn 3 · 2026-12-02 · Cardio focus with one kind; WHOOP; the dialogs (on 1a + 2b)

| Id | Option | Stamp |
|---|---|---|
| 3a | Cardio focus as the system pull-down, one item (Running ✓) | Unreviewed |
| 3b | Cardio focus as a plain grey value until a second kind exists (Claude's pick) | Unreviewed |
| whoop-off | WHOOP not connected: blue Connect; whole row taps to sign in | Unreviewed |
| disconnect | Apple's dialog "Disconnect WHOOP?" / red Disconnect | Unreviewed |
| import | Apple's dialog "Import backup?" / red Import, then the Files picker; Export = system share sheet | Unreviewed |
Ben (2026-12-02): "3a. Just keep it a menu for now. The other 3 look good" **Locked:** 3a, whoop-off, disconnect, import. 3b not picked. Next: Settings demo.
Ben (2026-12-02): "Make sure were using apples dialog boxes though. no need to roll our own here" (already the app-wide rule; restated in the Settings rule: every dialog, menu, share sheet and picker is Apple's own; demos only draw them).

### Build · 2026-12-02 · Settings demo
Settings Demo.dc.html (gen_settings_demo.py): 1a + 2b + 3a and the three states; switches, units, Cardio focus menu, WHOOP disconnect / connect, Export / Import stand-ins. Wired into APEX App Demo (Home's gear; the placeholder is gone). README: Settings rule.
