# APEX: demos vs design system, mismatches to fix at the source

Audited 2026-12-02 against the newest export (the two "Home screen redesign brief-project" zips, 22:45) and the design system zip ("APEX Design System", 22:44: README.md, tokens.json, tokens.css, foundations/*.html). The design system zip's README.md is byte-identical to the export's `APEX README.md`.

Demos read: All Exercises, Calendar, Exercise Detail (+ Accessory), History, Home, Library (Programs), Program Overview, Program Preview, Program Review, Program Summary, Progress, Run, Session Detail, Settings, Workout Landing, Workout Session (written "Live" below). Only what sits inside the phone frame was counted; the side panels, notes and demo-only "Opens …" toasts were ignored. The `app/*.dc.html` copies, "· Long Name" and "· Ended" were skipped as duplicates. Explorations pages and the option boards (Today Card, Header Audit, Exercise Header Options) were skipped too.

## Summary

- **About 42 mismatches:** 15 patterns in A (each one decision), 17 single items in B, 7 custom-drawn controls in C, and 5 places where the design system disagrees with itself or with the repo (section E). Section D lists 13 rulings Ben has already made, so they don't get redone.
- **The patterns behind most of them:**
  1. Four tint strengths are used where the system says "tints are always 10%". 14% is used for active rings and open pickers (in 6 demos). The PR tag is 14%. The segmented thumb is white 13% in some demos and #EDEEF0 12% in others.
  2. The system names no style for common text: the card title (20/800, in 5 demos), the stat number (18/800 or 18/700), the metric label (11/600), the note text (14/400) and the prompt line (13/500).
  3. The 12px rule (every 12px text is 12/500) is still broken 40 times, in Live, Workout Landing, Session Detail, Exercise Detail and Settings.
  4. The note at the right of a section label is drawn 11/600 in sentence case in Session Detail and Program Summary. Everywhere else it is the uppercase eyebrow the README asks for.
  5. The old muted grey #55575F is still used in Live, Run and Exercise Detail, and colors.html still names it as text-muted.
  6. The system's radius rules (sheets 10, nested 6) are not what any demo draws. The demos use 34 for sheets, 10 for in-card buttons and fields, and 8 for tiles.
- **Changes from the earlier export (worktree, 22:08), so not listed below.** Ben's Final Pass fixed these:
  - 12/600 → 12/500 in Calendar, Home, History, Session Detail, Exercise Detail and Run (Run's Time · Pace · Pain · After labels included).
  - The Overview and Preview day letters (M T W …) → 12/500.
  - The line under a sheet's title, 13/400 → 12/500 (Overview ×9, Preview ×8, Swap).
  - History's filter chips → 12/500.
  - The weekday in date tiles, 0.5px → 0.6px tracking.
  - The README gained Denominator 20/700, the chip rule and the review-eyebrow exception.

  Nothing else changed: colours, pills and radii come out identical.

---

## A · One decision fixes many

**A1. Tint strength.** The system says tints are always 10% (#659BC81A, #6CA3831A).
- Accent 14% is used for:
  - Live's next-set ring
  - Workout Landing's today circle
  - Calendar's today ring
  - Run's date chip while open (Log a run)
  - Session Detail's date row while open
  - History's quick pills when on, which also have a 55% accent outline
  - History's filter button when active
- Accent 12% is used for Library's "Week 3 of 11" tag and Session Detail's field focus.
- Run's selected calendar day is 18%.
- Quick and filter pills elsewhere are 10%.

**Suggest:** change the system to name one more tint, "active 14%", for rings and open pickers (Ben already chose 14% for Home's today ring, see D). Change the demos so History's quick pills are 10% with a plain accent outline, Library's tag is 10% and Run's day is 14%.

**A2. The PR / New tag.** The system's tokens.json says "logged-tint 10%: New and PR tags".
- All three demos that draw it use moss 14% (`rgba(108,163,131,0.14)`), 16px tall: Exercise Detail ×19, Workout Landing ×3, Live ×3.
- The text is 11/700 in Exercise Detail but 10/700 in Live and Workout Landing.

**Suggest:** change the system to 14% (every demo agrees). Change Live and Workout Landing to 11/700, since 10px breaks the 11px minimum.

**A3. Grey status tags** (Swapped, Added, Moved, Archived, a run's tag).
- Live, Calendar and History: 20px pill, `rgba(237,238,240,0.08)`, 11/700.
- All Exercises' "Archived": 11/600.
- Run's row tag (`{{ r.tag }}`): 7% fill, 11/600, no fixed height (padding 1px 7px).
- The system doesn't name a tag. The repo has `tag-fill` at 8%.

**Suggest:** name it in the system as "Tag: 20px pill, #EDEEF0 at 8%, 11/700 #8F9098". Change All Exercises and Run to match.

**A4. The segmented control's picked thumb.**
- `rgba(255,255,255,0.13)`:
  - the range chips (Program · 6M · 1Y · All) on Progress, Exercise Detail and Run
  - Exercise Detail's Lift type and Progression step
  - Workout Landing
  - Live's session tabs and the set editor's This set / All sets strip
- `rgba(237,238,240,0.12)`:
  - Overview and Preview's Weeks | Progression
  - All Exercises' Lift type and Sort
  - Run's Where
  - Live's Add exercise sort
  - Settings' lb | kg
- Height is 28px for the range chips and Settings, and 30px for every other segmented control.
- The system names none of this. The repo's `segment-lit` is 12%. Known (M) #26 (Progress chip: demo 13%, built 12%).

**Suggest:** name one in the system: track tonal 6% with a 3px inset, thumb white 13%, 30px tall (range chips 28). Change the 12% demos. Settings' control is Apple's own, so it is exempt.

**A5. Tonal capsules at 8% where the system says tonal is 6%.**
- At 8%:
  - the skip sheet's reason pills (Live, 32px)
  - the Swap sheet's "Add reason" pill (Live, 32px), which the README says is "as the skip sheet's"
  - Exercise Detail's Equipment menu capsule (36px), which the README says is the "36pt tonal capsule"
- Exercise Detail's Paste button is 10%, 32px, 14/600.
- Known (M) #11 (skip pill: demo 8%, built 6%).

**Suggest:** change those demos to 6%. The README already says tonal, and Detail · Swap · Note and search are 6%. The alternative is to name a "capsule 8%" in the system if Ben prefers the slightly brighter look.

**A6. Card title.** The system names Card name 14/700 and nothing larger for a card's title.
- 20/800 −0.3px:
  - the session name on Home's Today card, the Live header, Session Detail's top card and Workout Landing
  - "No Active Program" on Home and Workout Landing
  - Home's paused card, "Since Thu, Aug 20"
- 20/700 for the program names on Programs (Library). This value is written in the README's Programs paragraph.
- 17/700 for Overview's paused card, "Since Thu, Aug 20". The README says Home shows "the same card", but Home draws it 20/800 (see B).
- 16/700 for Calendar's day card title (`{{ o.d.title }}`).
- 24/800 −0.4 for Workout Landing's "Rest day".

**Suggest:** add "Card title 20/800 −0.3" to the system (the repo already has it as `card-title`). Decide whether Programs' 20/700 joins it. Unsure whether Calendar's day card and the Rest day line count as the same element, so ask Ben.

**A7. Stat rows** (a number with its label, behind a hairline).
- Session Detail, Live's Workout complete and Exercise Detail's embedded session card: 18/800 −0.2 number, 11/700 uppercase eyebrow label.
- Home program card: 18/800 number, 11/400 #8F9098 sentence-case label (Adherence, PRs, Sessions).
- Progress metrics: 18/700 number, 11/600 #7C7E86 label (Strength, Consistency, Protocols).
- Programs, Overview and Preview: 15/700 number, 11/600 label (Weeks, Days a week, Started, Ends, Level). The README says these are "as Progress's metrics", but Progress uses 18/700.
- Run's Last run (Time · Pace · Pain · After): 18/700 number, 12/500 label.
- The system has no stat style. The repo has `stat-value` 18/800 and `metric-label` 11/600.

**Suggest:** name two in the system:
- "Stat": 18/800 with an eyebrow label, for a session's top card
- "Metric": 15/700 with an 11/600 label, for centred stats

Then move Home's labels to the Stat form, Progress to Metric (or name Progress's 18/700 explicitly), and Run's labels to one of them.

**A8. The 12px rule.** "12px text is 12/500 in any colour, tappable chips included" (Final Pass c3a). These still break it:
- 12/600:
  - Live ×12: "Undo" in the progression line, the superset side label `{{ m.side }}`, closed-row meta `{{ r.meta }}`, `{{ st.b }}`
  - Workout Landing ×4: "Tomorrow ·", `{{ r.a2 }}`
- 12/700:
  - Session Detail top card ×8: the unit letters beside the numbers, "h", "m", "/ 20"
  - Exercise Detail ×3: the same card, embedded
  - Live ×3: "RPE ≤ 8" and the target line
- 12/400:
  - Exercise Detail ×11 and Accessory ×3: dates such as "Oct 15"
  - Session Detail ×5: the target line `{{ e.tgt }}`
  - Run: "Pickups or repeats in this run"
  - Live: "The workout carries on underneath…"
  - Settings ×5: footers, which are system list footers (see C)
- The repo's token `footnote` 12/600 also breaks the rule.

**Suggest:** change the demos to 12/500. The units beside a number may deserve their own name (as Denominator was named), so ask.

**A9. The note at the right of a section label.** README: "uppercase in the same style" as the eyebrow (owner 2026-11-25).
- Session Detail ×9 draws it 11/600 sentence case #7C7E86: "5" beside Exercises, "78%" beside That day, Notes, "Tap to change", "Swipe a set to delete". So does the Session card embedded in Exercise Detail.
- Program Summary's PR count "9" beside Recent PRs: 11/600. Known (M) #23 (demo 11/600, built 11/700).
- Live, Run, Progress, Workout Landing and Calendar all draw the note as the uppercase eyebrow.

**Suggest:** change Session Detail and Program Summary to the eyebrow. That settles (M) #23 for the README rule and against "follow the mock". Flag this to Ben, since decide.md recommends following the mock.

**A10. The old muted grey #55575F.** The README says it was raised to #7C7E86.
- Still used:
  - Live: the header progress bar fill ×10, the RPE slider's stop dots ×15, the skip sheet's grabber
  - Run: the RPE and pain slider stops, and the legend dots "each week" / "each run"
  - Exercise Detail: the Add link field's placeholder text
- foundations/colors.html still lists text-muted as #55575F.

**Suggest:** change the demos (placeholder text → #7C7E86). For the progress fill and slider stops, pick a named dim (the repo has `text-dim` #5C5F68) and name it. Fix colors.html.

**A11. Sheets.** The system says "large detent glass sheet". spacing.html and tokens say sheets are radius 10.
- Every standard sheet in the demos: 34px corners, `#181A1F` at 94–98%, rim white 12%.
- History's filter sheet: `rgba(28,30,36,0.92)`.
- Home's check-in sheet and Live's skip sheet: 16px top corners, a `#2C3039` border, and their own fills (the card gradient, and `rgba(26,29,35,0.97)`).
- Ruled (D): sheets are opaque `#181A1F`.

**Suggest:** name it in the system as "Sheet: 34 corners, #181A1F solid, 1px white 12% rim". Change History's fill and the two 16px sheets to it. The README says the skip sheet is "the standard sheet".

**A12. Radius.** The system has three radii: card 10 · nested 6 ("tap targets, quiet buttons, chips") · pill 999. spacing.html also says "Cards and sheets get 10px".
- What the demos draw:
  - In-card buttons and fields are 10: Start Workout, View session, Add set, Session Detail's value fields, Run's form card, the All Exercises match list.
  - Chips are pills (999).
  - The Overview and Preview day tiles, Run's sheet fields and Session Detail's edit fields (44px rows) are 8.
  - Link thumbnails and a few of Live's small boxes (Workout complete's ✓ line, the keyboard bar) are 6.
  - Sheets 34, menus 22, alerts 26.

**Suggest:** change the system text to what is drawn: card, in-card buttons and fields 10 · small tiles 8 (or move them to 6) · pill 999 · sheet 34 · menu 22. Drop "sheets 10" and "chips 6".

**A13. Divider inside set rows.**
- Exercise Detail, Session Detail and Live draw the line between set rows as `#1A1D22`.
- Every other row divider is the border `#20232A`, which the system says is the divider colour.
- Known (M) #14 ("its row line").

**Suggest:** change the demos to #20232A, or name `#1A1D22` as "hairline inside a card" if the softer line is wanted.

**A14. Off-scale sizes used more than once, with no name in the system.**
- 13/400 explanatory lines:
  - Exercise Detail: "The most you could lift for one rep…"
  - All Exercises and History: empty states
  - the Program Review's lines
- 13/500 prompt lines: "Felt easy. Go to …" (Live), and the time range "6:12 am – 7:21 am" (Exercise Detail, Session Detail).
- 14/400 note text: Session Detail ×5 and Exercise Detail ×2. Known (M) #17, and (M) #14's 14/400 protocol name.
- 11.5/600: Home's "30-day avg 68%", Run's `{{ lrSub }}`.
- 15/400 row labels: Run's sheet rows (Where, Intervals, Note) and Settings' rows (these are system rows).

**Suggest:** name in the system Note 14/400, Prompt 13/500 and Explain 13/400, or move them to Helper 12/500. Change 11.5 to 11 or 12. The repo already has `note`, `meta` and `stat-note`.

**A15. Large-title tracking.** Every demo's large title is 28/800 −0.4px. The README's Type line says "Tab title 28/800" with no tracking. tokens.json, tokens.css and typography.html all say −0.4px. The repo's `tab-title` has none.

**Suggest:** add −0.4px to the README line. In the app, tell the repo to add it (section E).

---

## B · Per screen, single mismatches

**Workout session (Live)**
- "Workout complete" large title (the title of the finished page) · 26/800 −0.4 · system and tab titles 28/800 · known (M) #10, which recommends following the mock. **Suggest:** decide in the system: either name a 26 "earned title" or move it to 28. The README says "at the large-title size", which is 28.
- Tab bar labels ("Home", "Workout", "Progress", "Run") · 11/600 · 10/600 in every other demo and in the README · change Live.
- The bar's back circle ("‹", 3 header variants, `visibility:{{ backVis }}`) · a tonal 6% circle with an 8% border · the README says a workout session has "No back button" and other back circles are glass. Unsure whether it is ever visible. Check, and delete it if it isn't.

**Home**
- The paused card's title "Since Thu, Aug 20" · 20/800 −0.3 · Overview's paused card 17/700, and the README says Home shows "the same card" · pick one (A6).
- "30-day avg 68%" · 11.5/600 · not on the scale · 11/600 or 12/500 (A14).

**Program overview**
- The paused card's title · 17/700 · Home's is 20/800 · see Home.

**Program summary**
- Block names in the top card ("Hypertrophy", "Strength", "Peak") · 11/700 uppercase +0.9px · eyebrow +0.6px (the Final Pass fixed the same thing on Home but missed this) · change the demo.
- The PR count "9" beside Recent PRs · 11/600 · eyebrow 11/700 uppercase · see A9.

**Session detail**
- Note text (`{{ d_wnote }}`) · 14/400 · not on the scale (built as 14/500) · known (M) #17 · A14.
- Protocol name (`{{ pi.n }}`) · 14/400 · not on the scale · known (M) #14 · A14.
- Add exercise search, a stand-in ("Search exercises") · 15/400 · 14/500 in All Exercises, History and Live · low priority: the demo marks this sheet as a stand-in.

**History**
- The filter sheet's main button (`{{ o.showLabel }}`) · drawn once as a 10px-corner rectangle, and twice as a capsule in the same demo · the README says a sheet's primary is a capsule · change the rectangle.
- A bottom search field, 56px glass, 16/500 ("Search") · this is History 3c, which the README parks ("only if search spreads") · unsure whether it is reachable in the demo. If it is, either remove it or mark it as an alternate.

**All exercises**
- The "Archived" tag · 11/600 · 11/700 elsewhere · A3.

**Run**
- Last run's distance, the hero (`{{ lrDist }}`) · 30/800 −0.5 (Record large) · the README calls it "the hero"; Hero numeral is 34/800 · unsure whether Record large is intended. Ask, then name it either way.
- A run's tag (`{{ r.tag }}`) · 7% fill, 11/600 · tag 8%, 11/700 · A3.
- The calendar's selected day · accent 18% · 10%, or 14% under A1.

**Programs (Library)**
- "Week 3 of 11" tag · accent 12% · 10% · A1.
- Program name · 20/700 · card title 20/800 elsewhere · A6, ask.

**Exercise detail**
- Add link field placeholder · #55575F · #7C7E86 · A10.
- Paste button · 32px, 10% fill, 14/600 · the tonal capsule is 6% · A5.

**Workout landing**
- PR tag · 10/700 · 11/700 (A2).
- "Rest day" · 24/800 −0.4 · probably card title 20/800, but unsure it is the same element (A6).

**Calendar**
- Two leftover title sizes for "Calendar": 26/800 −0.4 in the content and 20/800 −0.3 in the bar row, besides the 28/800 large and 17/700 small titles · unsure whether either is visible in the shipped states. Remove them if they are not.

**Program review**
- Story numbers 72/800 −1.5px, the program name 52/800 −1px and the denominators 28/700 · not on the scale. The README states only the review's eyebrows as the exception (c4a) · **Suggest:** add "Story numeral 72/800 −1.5 · Story name 52/800 · Story denominator 28/700" to the exception line.

---

## C · Custom-drawn controls versus system controls

1. **Skip reasons (Live).** The demo draws them as the app's 220px, radius-22 menu, which is the README's picture of the system menu. The README says "the reasons open in the standard menu", which is Apple's `Menu`. **Suggest:** Apple's menu. The drawn one is only the demo's stand-in, so "follow the mock" and the README agree here. Known (M) #12 recommends the drawn menu; this audit disagrees.
2. **The Archive question (Exercise detail).**
   - The demo draws a bottom action sheet (inset 8px, radius 26, `rgba(44,46,53,0.94)`).
   - Overview's End and Pause are drawn the same way.
   - Session Detail's deletes are drawn a third way (radius 16, 56px rows, inset 8px).
   - The alerts in All Exercises, Preview, Run and Settings are drawn as centred 270px, radius-26 boxes.

   The README says these are always Apple's own (`.alert` / `.confirmationDialog`). On iOS 26/27, a confirmation dialog from a toolbar button appears as a bubble anchored to the button. **Suggest:** Apple's. Ask Claude Design to redraw the three bottom-sheet drawings as that bubble, so demos and system agree. Known (M) #28.
3. **Month arrows (Calendar).** Drawn glyphs ‹ ›, 24px (big) or 18px, in 44pt boxes. Session Detail's date editor draws its own ‹ › at 20/400 accent with 14px tracking. The README says dates use the graphical calendar, which is the system picker with its own chevrons. **Suggest:** inside date pickers, Apple's. Calendar's own month header is a custom screen, so name its arrow size in the system. Known (M) #13.
4. **Segmented controls.** The README says Settings' Weight and Distance are "Apple's segmented control". Every other segmented control is drawn, in two styles (A4). **Suggest:** say in the system which ones are Apple's and which are the app's.
5. **The RPE slider (Live, Run).** It is drawn: a 2px track, #55575F stops and a 16px thumb. Ben ruled on 2026-12-02 that it is the system `Slider` (D). **Suggest:** redraw the demo to the system slider, or mark it as an approximation.
6. **The filter rollers (All Exercises).** These are system wheel pickers; the system draws their type. Known (M) #32 (shrink to 19/16/14). The script could not find a 19/16/14 set in the demo, so the sizes are probably set by a template. Checking needs a render. **Suggest:** leave them to the system.
7. **System parts drawn as stand-ins** (keyboards, status bar, home indicator, switches `rgba(120,120,128,0.32)`, grabbers). This is noise and needs no change. One exception: the skip sheet's grabber is #55575F where all the others are `rgba(237,238,240,0.3)` (A10).

---

## D · Already ruled on by Ben (don't redo)

- **2026-11-29.** A week opens on Sunday. The demos still draw M T W … starting Monday.
- **2026-11-30.** Block bars are as wide as their weeks. A name never sets a width, and names drop to a short form or to nothing. The demos still use `min-width:88px`.
- **2026-11-30.** Sheets are not see-through: `#181A1F` solid. The demos draw 94–98% over a blur (A11).
- **2026-11-30.** The bar's small wordmark is 20 with the subheader line under it. The README says 17.
- **2026-11-30 and 2026-12-01.** Cards take their demo's padding; a pushed page's content-top stays 24. The system still says 14×16. The demos use 16; 16 16 14; 0 16 (rows); 12 16 and others. The system text should say so (E).
- **2026-12-01.** Home's today ring follows the mock's 14% fill ("Align to the mock", triage #134 item 12). This supports A1.
- **2026-12-01.** The overview's lift sheet keeps the mock's 8% tint where the build had 10% ("aligned is right").
- **2026-12-01.** A deload tag reads " · Deload", 11/600 grey. The demo uses a bare 6px gap.
- **2026-12-01.** Continue and Finish workout are pinned above the tab bar. The demo has them at the end of the content.
- **2026-12-01.** Every ••• menu item has an icon. The demos draw text alone.
- **2026-12-01.** The set editor's All sets becomes Remaining sets.
- **2026-12-02.** The RPE row is the system Slider (C5).
- **2026-12-02, Final Pass c1a–c4a (already in this export).**
  - c1a: the line under a sheet title is Helper 12/500.
  - c2a: Denominator 20/700 is named.
  - c3a: History's chips are 12/500.
  - c4a: the review's eyebrows stay 12/700 +1.2px.

None of decide.md's "(M)" items is answered yet. They are folded in above: #10 and #11 in B and A5; #12, #13, #28 and #32 in C; #14 and #17 in A13 and A14; #23 in A9; #26 in A4. These are not value mismatches, so they are left out of this list: #2 and #21 (Recovery bars growing, motion), #3 (54 min vs 54:12, copy), #22 (the length of the main lifts list), #31 (17 vs 10 muscles, data). These are only in Home Explorations 13c/15a, not in the Home demo, so they are not checkable here: #4 (Evening's 10/9 pt labels), #5 (Program complete's 6 pt pills) and #9 (Change schedule "Rest" 14/600). Fix them in the Explorations, or confirm that 13c/15a are the source.

---

## E · The design system disagrees with itself, and with the repo

1. **Set number.** The DS tokens.json and typography.html say "index 11/700: set numbers". The README's set rows say "the set number is 13/700". The Live demo uses 13/700, and 11/700 in one layout. The repo has `set-number` 13/700. **Fix the DS tokens.**
2. **Tints.** The DS tokens say `logged-tint` 10% is for "New and PR tags", while every demo draws 14% (A2). The repo has a separate `moss-tag` at 14%.
3. **Radius.** The DS tokens, tokens.css and spacing.html say "sheets 10" and "chips 6". The README and every demo say otherwise (A11, A12). spacing.html also still calls the spacing scale "proposed", although the README locks it (2026-11-25).
4. **colors.html** still lists text-muted as #55575F. The tokens and README say #7C7E86.
5. **Repo `design/tokens.json` against the DS tokens.json.**
   - Colours: all 18 DS colours are in the repo under other names: `border-lt` → `border-top`, `text-2` → `text-secondary`, `logged` → `moss`, `tonal` → `tonal-fill`, `chart-series-light` → `chart-series`. The repo has 26 colours the DS lacks:
     - `ring-planned` #3A3D45, `superset-rail` #4A4D56, `text-dim` #5C5F68, `text-soft` #C9CAD0, `accent-pressed` #5688B3
     - `accent-wash` 4%, `accent-edge` 40%, `moss-tag` 14%, `moss-wash` 13%, `moss-edge` 40%, `edge-light` #BEF0D2
     - `prompt-button` 8%, `tile-lit` 10%, `segment-lit` 12%, `tag-fill` 8%
     - `graph-column`, `graph-outline`, `graph-deload`, `graph-block-low/mid/high`
     - `sheet` #181A1F, `sheet-rim` white 12%, `bar-plain` #3A3F4A, `bar-paused`, `pill-text-picked` #8FB6D9
   - Type:
     - `tab-title` lacks the DS's −0.4px.
     - The repo has no `index`, `chart-label` or `wordmark`. It has `graph-label` 10/600 and `graph-block` 9.5/600 instead of chart-label.
     - It has 27 styles the DS lacks: celebration-title 32/800, earned-title 24/800, card-title 20/800, program-name 20/700, day-title 16/700, earned-stat 17/600, button 15/700, mini-title 15/700, set-number 13/700, lead 15/600, button-secondary 14/600, superset-rest 13/800, stat-note 11.5/600, footnote 12/600, metric-label 11/600, graph-label, graph-block, record-tag 10/700, lock-numeral 44/800, lock-meta 13/400, stat-value 18/800, sheet-heading 18/800, meta 13/500, prompt-strong 13/700, field 14/500, block-label 11/600 +0.6, note 13/400.
     - Of these, `footnote` 12/600 breaks the 12px rule.
     - `record-tag` 10/700 breaks the 11px minimum and differs from Exercise Detail's 11/700.
     - The DS has no Denominator 20/700 token, although the README names it.
   - Spacing and radius values match (the names differ). The repo adds `content-top` 24.

Scripts and raw tallies are in this folder: extract.py → recs.json, then type.txt, colors.txt, pills.txt, radius.txt and jscols.txt. The `_old` files are from the earlier export.
