# Why the app looks less crisp than the mock

Worker `crisp`, 2026-11-30, for the lead. Ben's review 2 (issue 130): "the text is just slightly brighter and slightly crisper. The cards seem to ... stand out a little bit more", and of the sheets, "95% of the way there".

An investigation. The changes it brought are to the comparison only: `make compare` draws both sides at their own pixels, and `make mocks` draws text with the Mac's font smoothing off, so every mock was rendered again (proposal 2, approved by the lead). No token, component or reference picture changed. Where this report says "the mock as committed", it means the mocks before that change, drawn with the smoothing on.

## The answer

The app draws the colours, the font, the sizes and the weights the design system states. What differs, largest first:

1. **The mock's text is drawn heavier than its own CSS says, by the Mac.** `make mocks` renders in Chrome on macOS, which thickens light text on a dark ground (font smoothing). Across 141 strings drawn with the same font, size, weight and colour on both sides, the mock has 18.7% more ink than the app (5% to 35%). Rendered again with the smoothing off, it has 0.0% more. An iPhone has no such smoothing, so the mock on a phone would look as the app does. This is what Ben saw as brighter and crisper text, and it is in every side-by-side.
2. **Short sheets are drawn at 96% size by iOS** (a block's sheet, Change schedule). Their text is 4% smaller and resampled: 45% of its inked pixels reach the text's full colour, against 67% on a large sheet. A card's 3-pixel border covers 2.9. The large sheet is not affected.
3. **The mock's sheet has a rim the app's does not**: 1 pt of white at 12%, lighter still along the top. The fill itself is the same colour to one level.
4. **`make compare` drew the mock 3.5% larger than the app.** Fixed on this branch.
5. **The top card's top edge is softened on every pushed page at rest**, by the bar's soft edge. The README says the bar has none at rest. A plain mistake.
6. **Cards have less room inside than the demos'** (section 6, added at the lead's request with Ben's review of the Workout tab). On every card, the app's content is 1 pt nearer each edge, because the app draws the 1 pt border inside the padding and CSS draws it outside. On top of that, nine kinds of card have a demo padding other than the README's 14 × 16: `workout.noProgram`'s card has 7 pt less room above its eyebrow in the app, Home's Today card 3 pt. Cards are 2 to 9 pt shorter. The gaps inside a card (eyebrow to title, title to line, line to button, button to the link) agree with the demos' to within 1 pt.
7. **"Smaller" is mostly the comparison, and "shifted down" is the system's bar** (section 7). At the same pixels a point, every string is the mock's width to within 1 pt; the app's cards are 12 pt wider, as its screen is. What is really smaller is the cards' height (6) and the short sheets (2). On pushed pages the content starts 12 pt lower than the mock's.

Nothing was measured on a phone. What follows says where that matters.

## How it was measured

- Every colour is read from the picture after CoreGraphics converts it to sRGB, so the app's Display P3 picture and the mock's sRGB one are in one space. Differences are CIE76 ΔE; under 1 cannot be seen.
- The mock's CSS is read from the demo itself: the page `make mocks` loads, with one more step that writes out the computed style of everything on screen. That page reproduced all 19 committed mocks byte for byte before anything was read from it.
- Text is compared by its ink: the area the glyphs cover, in pixels, counting a half-covered pixel as half. Both sides are 3 pixels a point, so the same string in the same font should cover the same area. The app's strings are found with Vision's text recognition, the mock's from the demo's layout.
- The app as the screen shows it: real simulator screenshots (`simctl io screenshot`) of the running app, which matched the reference pictures everywhere but the status bar, the glass buttons' rims and the tab bar.
- The tools are in the worker's scratchpad and are not committed (see Debt).

## 1. Is the comparison fair?

No. Two steps favoured the mock, and one is fixed. Colour is handled correctly.

| Step | What it does | Favours |
|---|---|---|
| The reference picture | 1206 × 2622, 16-bit, Display P3. Its stored bytes are not sRGB values: the accent is stored `#719AC4` and is `#659BC8` once converted | No one, while it is converted |
| `compare-snapshot.swift`, colour | Draws both into an sRGB context. The app's half equals the picture converted to sRGB to within 0.16 of a level in every pixel. The mock has no profile and is read as sRGB | No one. The P3 picture is converted, not shown as if it were sRGB |
| `compare-snapshot.swift`, scale, before | Scaled both to one height. The app's picture was the taller, so it was drawn 1:1 and the mock was enlarged from 1170 to 1211 pixels wide and resampled: 3.105 pixels a point against the app's 3 | The mock: everything on it 3.5% larger, text included |
| `compare-snapshot.swift`, scale, now | Each side at its own pixels, tops level. The mock's half is the mock's file, every pixel unchanged | No one |
| The review page | `sips` to 1700 pixels high (65%), JPEG. App 1.945 pixels a point, mock 2.014. Both lose the same sharpness: the share of a stroke at full strength falls from 0.91 to 0.76 (app) and 0.93 to 0.76 (mock) on 12 pt text, and the resampling overshoots (`#EDEEF0` text peaks at `#FBFEFF`) | No one more than the step before. But neither side is crisp in it: on a Mac each phone is shown at about 60% of its pixels, on a phone at about 45% |
| `make mocks` | Headless Chrome on macOS, 3x, sRGB. Chrome leaves the Mac's font smoothing on (`-webkit-font-smoothing: auto`; the demos never set it; this Mac has it at the default) | The mock: text 19% heavier (below) |

![The same band of the overview: the app, the mock as compare drew it, as it draws it now, and with font smoothing off](2026-11-30-crispness/1-comparison-before-after.png)

## 2. Colour, element by element

`overview.weeks` and `overview.lift`. Each value is the median of a patch with no text in it.

| Element | Token | App draws | Mock draws | ΔE | Cause |
|---|---|---|---|---|---|
| Page field | `field-base` `#090A0C` | `#090A0C` | `#090A0C` | 0.0 | |
| Halo, top centre | gradient | `#12151C` | `#12171E` | 1.0 | Same recipe; the screens differ in size |
| Halo, centre at 110 pt | gradient | `#0E1216` | `#0E1116` | 0.8 | |
| Card fill, top | `card-top` `#14161B` | `#14161B` | `#14161B` | 0.0 | |
| Card fill, bottom | `card-base` `#0E1013` | `#0E1013` | `#0E1013` | 0.0 | |
| Card border | `border` `#20232A` | `#20232A` | `#20232A` | 0.0 | |
| Card top edge, a card down the page | `border-top` `#2C3039` | `#2B2F38` | `#2C3039` | 0.5 | |
| **Card top edge, the top card** | `border-top` `#2C3039` | `#22252C`, spread over 6 pixels | `#2C3039`, 3 pixels | **5.3** | The bar's soft edge is drawn at rest (section 4) |
| Primary text | `text` `#EDEEF0` | `#EDEEF0` | `#EDEEF0` | 0.0 | Brightest pixel of a glyph |
| Secondary text | `text-secondary` `#8F9098` | `#8F9098` | `#8F9098` | 0.0 | |
| Eyebrow | `text-muted` `#7C7E86` | `#7C7E86` | `#7C7E86` | 0.0 | |
| Week bar, done | `bar-done` `#A4A5AC` | `#A4A5AC` | `#A4A5AC` | 0.1 | |
| Week bar, this week | `accent` `#659BC8` | `#659BC8` | `#659BC8` | 0.1 | |
| Week bar, upcoming | `bar-upcoming` `#2C3039` | `#2C3039` | `#2C3039` | 0.0 | |
| Lit day tile | `tile-lit`, 10% | `#27292C` | `#27292B` | 0.7 | |
| Segment track | `tonal-fill`, 6% | `#161719` | `#161719` | 0.0 | |
| Segment, chosen | `segment-lit`, 12% | `#303133` | `#303133` | 0.0 | |
| Sheet fill | `sheet` `#181A1F` | `#181A1F` | `#181A1F` low, `#17191F` by the title | 0 to 0.9 | The demo's 96% fill lets 4% of the page through |
| **Sheet's rim** | none | none: `#181A1F` meets the dim | `#34353A` round the edge, `#46484C` along the top, 1 pt each, and 1 pt of black outside | n/a | The demo draws it; no token holds it (section 4) |
| Sheet's card fill | `card-top`, `card-base` | `#14161B`, `#0E1013` | `#14161B`, `#0E1013` | 0.0 | |
| Tint behind this week's row | `accent-tint`, 10% | `#1A2129` | `#171D25` | 1.9 | The demo draws 8% here (`rgba(101,155,200,0.08)`); the README says tints are 10%. The app's is the stronger |
| Dimmed page behind a sheet | system | white text at `#7B7C7D` | `#767778` | 1.9 | The system's dim against the demo's 50% black |
| Tab bar labels | system | `#FCFCFD` to `#FFFFFF`; Home `#70A7D5` to `#82BAE9` | `#EDEEF0`; `#659BC8` | 4 to 9 | The system's glass tab bar; the README keeps it the system's |

No token is wrong, and the colour space is not a cause anywhere. Ben's "slightly cooler on the mock" is not in the sheet's fill, which is the same colour. What the mock's sheet has is a light, slightly blue rim and heavier text.

## 3. Type

**Font.** The demos load no font for text: `font-family: -apple-system, "system-ui", "SF Pro Text", sans-serif`, which Chrome on a Mac resolves to SF, the font `Font.system` gives the app. The README says "System stack (SF)". 141 strings are the same width on both sides to within 3 pixels (1 pt), so the family, size, weight and tracking agree. CSS 400 to 800 are the app's regular to heavy. The wordmark is Exo 2 on both.

**Font smoothing.** The same strings, same font, size, weight and colour, by style (median):

| Style | Strings | Mock's ink over the app's, as committed | With Chrome's smoothing off |
|---|---|---|---|
| 24/800 | 2 | +4.9% | −5.8% (the app tracks it −0.3) |
| 17/700 | 6 | +16.6% | −0.2% |
| 15/700 | 6 | +18.0% | −0.3% |
| 14/700 | 18 | +18.0% | −0.6% |
| 13/600 | 45 | +23.4% | +0.5% |
| 12/500 | 24 | +19.5% | −2.3% |
| 11/600 | 10 | +17.8% | +0.3% |
| 11/700 | 23 | +13.0% | −0.1% |
| All | 141 | **+18.7%** (5% to 35%) | **0.0%** |

In Chrome, one weight step adds 12% to 17% of ink at these sizes, and the smoothing adds 17% to 26%: the mock is drawn about one and a half weights heavier than it states. Its colour is not brighter: the brightest pixel of a glyph is the token on both sides. Thicker strokes put more pixels at full colour, and that reads as brighter.

**Where the demo and the app state different type.** Each is the demo against the design system, not a mistake against a token:

| Text | Demo | App | In the app it is |
|---|---|---|---|
| Day tile letters | 12/600 | `helper` 12/500 | One weight lighter (noted in `DayTiles.swift`) |
| This week's name in a lift's sheet | 13/700 | `value` 13/600 | One weight lighter |
| A sheet's line under its title | 13/400 | `helper` 12/500 | 1 pt smaller, one weight heavier (noted in `SheetFrame.swift`) |
| The overview's "Week 3" | 24/800, no tracking | `readout` 24/800, −0.3 | 3 pixels narrower. The README states −0.3 |
| Digits in running text ("of 11", "Week 10", an eyebrow's "4×8") | proportional; tabular only in number columns | tabular everywhere | 5 to 14 pixels wider, with loose 1s. The README: "Numerals always tabular" |
| A session's exercise names (`session.preview`) | 14/600 | `card-name` 14/700 | One weight heavier |
| Tab bar labels | 10/600, +0.1 | the system's | 4% narrower, brighter |

Line heights were not compared beyond row heights, which agree.

**Short sheets.** Text on a sheet as tall as its content is 4% to 4.5% narrower in the app than the same style elsewhere ("Week 9, no step-ups", 13/600: 371 pixels against 389). Section 4 has the cause.

## 4. Edges

A card's recipe is the same on both sides: the gradient, the 1 pt border, the lighter top edge, the halo behind (table above). Four things differ.

**The top card's top edge is softened at rest.** `PushedPage` rests with its large title scrolled out of sight, so to the system content is under the bar, and it draws the soft edge over the first 2 pt of the top card. The edge that is `#2C3039` over 3 pixels on every other card is `#22252C` over 6 there. The README: "While the page sits where it opened the bar has no soft edge; it comes in once content scrolls under the bar." Hidden until the page is scrolled past rest (5 lines in `PushedPage`, scratch only), the edge is `#2C3039`, `#2B2F38`, `#2B2F38`.

![The top card's top-left corner, six times enlarged](2026-11-30-crispness/5-top-edge-x6.png)

**The mock's sheet has a rim.** The demo's sheet is `rgba(24,26,31,0.96)` over a blur, with `border: 1px rgba(255,255,255,0.12)`, an inset top highlight of white at 20% and an outer 1 pt of black at 50%. It is also inset 8 pt from the screen's sides at every height. The app's sheet took the fill (solid, as Ben asked) and none of the edge, and at full height runs to the screen's sides, as the system's does. A rim of white at 12% drawn in the sheet's background follows its corners and measures `#34353A`, the mock's value (scratch only).

**Short sheets are drawn at 96%.** iOS 27 draws a sheet shorter than the screen inset from the sides, and does it by scaling the whole sheet: 386 pt wide for a 402 pt layout. Everything in it is resampled. Measured in the app's picture and in a real screenshot of the running app, three seconds after launch and still:

| | Large sheet (a lift) | Short sheet (a block) |
|---|---|---|
| Sheet's width | 400 of 402 pt (99.5%) | 386 of 402 pt (96%) |
| A card's 1 pt border | 3 pixels of `#20232A` | 2 pixels of `#20232A` between 2 of part strength |
| 13/600 white text against the same text unscaled | same ink (within 1%) | 14% less ink |
| Share of a stroke at full strength | 0.93 | 0.87 |
| Inked pixels at the text's full colour | 67% | 45% |
| The committed mock's ink over the app's | +23% | +43% |

This is the system's doing, in the simulator. It is the largest loss of crispness found in the app itself, and it is on the two sheets Ben has most recently looked at.

![A block's sheet: the app, with the demo's rim, and the mock](2026-11-30-crispness/4-short-sheet.png)

**The glass.** The bar buttons and the tab bar are the system's material, as the README asks. The demo draws its own recipe, with a bright inner rim, which the system's does not have at rest. Not a mistake; noted because it is part of what stands out in the mock.

## 5. The phone

Not measured: no picture was taken from the phone.

- **Same pixels.** An iPhone 16 Pro is 402 × 874 points at a true 3x, 1206 × 2622 pixels: the simulator's grid exactly. The layout and every glyph should be the simulator's, pixel for pixel. The real screenshots matched the reference pictures everywhere but the status bar, the glass rims and the tab bar. High confidence, not verified.
- **Same colours, another display.** The app's sRGB colours are converted for the P3 panel, so they are the same colours. But everything that separates a card from the page is near black: the field is L* 2.7, a card 4.6 to 7.2, a sheet 9.3, a border 13.7. An OLED phone at evening brightness and a Mac's display in a lit room do not show those steps alike, and True Tone and Night Shift warm the phone's white. Either could be Ben's "slightly cooler on the mock" if the mock was on the Mac. Plausible, not measured.
- **The mock in a browser.** On this Mac, any browser draws the demo's text with the smoothing, as the mock images have it. On an iPhone, Safari does not. So the demo opened on the phone should match the app's text weight. That is the cheapest test there is, and Ben can do it: open a demo on the phone and hold it against the app.
- **Is his "95%" on the phone the same cause as the side-by-sides?** Partly. The side-by-sides are the Mac's smoothing and the 3.5%. On the phone the smoothing is not on the screen at all; it is in his memory of the mock and in every picture of it. What is on the phone's screen: the short sheets at 96%, the sheet without its rim, and the top card's softened edge. If the sheet he meant was a block's or Change schedule, the 96% is the likely cause; which sheet it was is not known.

## 6. Spacing: the room inside every card

Measured the same way on both sides, in all 19 designed states: each card found by its border, and inside it the bands of rows that hold something. "Top" is from the card's outer top edge to the first ink (the top of the eyebrow's capitals, say), so it includes the font's own room above its glyphs, which is the same on both sides. The demo's CSS padding is read from the demo. Two cards a state, at most, are fully on screen on both sides; sheets' cards were left out where the two sides' sheets could not be paired (their rows agree: 35.0 against 34.7 pt a row).

| State | Card | Demo's CSS padding | App's padding (code) | Top, app / mock | Bottom | Left | Height, app / mock |
|---|---|---|---|---|---|---|---|
| `workout.noProgram` | No Active Program | 20 16 16 | 14 × 16 | 16.3 / **23.3** | 20.3 / 23.0 | 16.0 / 17.0 | 199 / **208** |
| `home.noProgram`, `home.paused` | No Active Program, Paused | 16 | 14 × 16 | 16.3 / **19.3** | 20.3 / 23.0 | 16.0 / 17.0 | 199 / 204 |
| `home.workoutDay` | Today | 16 | 14 × 16 | 16.3 / **19.3** | 22.7 / 25.3 | 16.0 / 17.0 | 199 / 204 |
| `home.workoutDay` | This week, Program (below the fold) | 14 16 16; 16 | 14 × 16 | not on screen | | | |
| `programs.active` | every program | 16 16 14 | 14 × 16 | 14.0 / 17.0 | 14.0 / 13.0 | 16.0 / 17.0 | 200 / 204 |
| `preview.*` | top card | 14 16 | 14 × 16 | 16.3 / **22.0** | 14.0 / 13.0 | 16.0 / 17.0 | 211 / 218 |
| `overview.*` | top card | 14 16 | 14 × 16 | 19.7 / 20.7 | 14.0 / 13.0 | 16.0 / 17.0 | 200.3 / 199 |
| `overview.paused` | Paused | 14 16 16 | 14 × 16 | 16.3 / 17.3 | 16.0 / 17.0 | 16.0 / 17.0 | 154 / 155.3 |
| `workout.today`, `otherDay`, `restDay` | the week strip and the day | 14 16 16 | 14 × 16 | 16.3 / 17.3 | 16.0 / 17.0 | 16.0 / 17.0 | 246.3 / 247 |
| `session.preview` | the day's card | 14 16 | 14 × 16 | 16.3 / 17.3 | 17.0 / 17.3 | 16.3 / 17.3 | 91 / 86 |
| every list card | rows (This week, a week, Main lifts, Warm-up, …) | 0 16 | 0 × 16 | 16.3 / 17.7 | 14.7 / 15.0 | 16.3 / 17.3 | 2 pt shorter (224 / 226) |
| `preview.lift`, `overview.lift` | a lift's weeks | **0 14** | 0 × 16 | not paired | | | |

Read across it:

- **The 1 pt everywhere.** Left is 16.0 against 17.0 on every card, top and bottom 1 pt more in the mock wherever the paddings agree, and every list card 2 pt taller. CSS draws a 1 px border outside the padding, so the demo's 14 × 16 is 15 × 17 from the card's edge. `Card` strokes its border inside the padding (`strokeBorder` in an overlay), so the app's 14 × 16 is 14 × 16 from the edge. The README writes "card padding 14×16" and "border #20232A" in CSS terms, so I read this as the app's mistake in translating it, not a disagreement. Every card in every picture.
- **The paddings the README does not name.** Nine cards draw something other than 14 × 16 (the table's bold rows and the column of CSS). Home's action cards are 16 all round (issue 95, point 4); `workout.noProgram`'s is 20 at the top; Programs' 16 at the top; the paused card, the week strip and Home's This week 16 at the bottom; a lift's sheet 14 at the sides.
- **The preview's top card** has 4.7 pt more above its eyebrow than its 14 pt padding and border give (the eyebrow's box starts 19.7 pt into the card). Something above it draws nothing; I did not find what. Medium confidence that it is meant.
- **Inside a card the demos and the app agree.** Gaps between the bands, app / mock: eyebrow to title 11.7 / 11.3, title to line 7.3 / 6.7, line to button 16.7 / 16.0, button to the secondary link 22.3 / 22.3 (Home's and the Workout tab's action cards); a top card's headline to bars 16.7 / 16.0, bars to names 8.3 / 8.3, tiles to stats 27.0 / 27.0; a list's rows 31.7 / 31.7. The app is up to 0.7 pt looser, from the type (section 3), not from spacing. One exception: `session.preview`'s day card, 10.7 and 7.3 in the app against 8.0 and 6.3.
- **Between cards.** Stacked cards are 12 / 12 on Home and the Workout tab. The demos draw 8 between Programs' cards and between the paused card and the overview's top card, where the README says 12 ("every card stacked directly on another card"). A section label sits 10.7 / 10.0 above its card (the README's 8, measured to the label's ink). From one section's card to the next section's card: 45.3 / 45.0 on the Workout tab, 45.3 / 41.0 on Programs, 45.3 / 39.0 on `session.preview`, so those two demos use less than the README's section gap of 24.
- **Under a tab's large title**, the first card is 5 pt nearer the title in the app on the Workout tab (12.7 / 17.7) and 3.6 pt nearer on `workout.noProgram` (27.7 / 31.3).

![The card on workout.noProgram and Home's Today, app and mock, each aligned on its card's top edge, at their own pixels](2026-11-30-crispness/6-card-padding.png)

**Every place where the README's number and a demo's differ**, for Ben to settle as one rule:

| What | README | Demos | Where | Pictures that change if the demos win |
|---|---|---|---|---|
| Where the border is | (CSS: outside the padding) | outside | every card | all 19 (the app's mistake; no decision needed beyond saying yes) |
| Card padding | 14 × 16 | 16 all round | Home's top cards (Today, No Active Program, Paused), Home's Program card | 3 (`home.*`) |
| | | 20 16 16 | `workout.noProgram` | 1 |
| | | 16 16 14 | Programs' cards | 1 |
| | | 14 16 16 | the paused card, the Workout tab's strip card, Home's This week | 4 (`overview.paused`, `workout.today`, `otherDay`, `restDay`) |
| | | 0 14 | a lift's sheet | 2 (`preview.lift`, `overview.lift`) |
| | | 12 16 | Home's Check-in card | 0 (not built) |
| Card gap | 12 | 8 | Programs, the paused card over the top card | 2 (`programs.active`, `overview.paused`) |
| Section gap | 24 | about 20 and 18 | Programs, `session.preview` | 2 (`programs.active` counted above; `session.preview`) |
| Title to first card on a tab | content-top 24 | 5 pt more | the Workout tab | 4 (`workout.*`) |
| The preview's top card | 14 top | 4.7 pt more above the eyebrow | `preview.*` | 4 |

If the demos' values win as they are: 15 of the 19 pictures, all 19 with the border. As one rule rather than card by card, three readings:

1. **The README's numbers, measured as CSS measures them** (border outside the padding). One change in `Card`; all 19 pictures; no card's own number changes. Every card grows 2 pt and its content moves 1 pt in.
2. **One more README number: 16 all round for a card that leads its screen** (Home's action cards, the paused card, `workout.noProgram`'s), 14 × 16 for the rest. It covers most of the bold rows with one token; `workout.noProgram`'s 20 and the lift sheet's 14 would come down to it. Plus reading 1.
3. **The demo's own padding, card by card.** Six values, each a token or a named constant. Closest to the mocks; the rule is then "the demo wins", which is the reverse of the rule the plans follow today.

My recommendation is 1, which needs no decision, then 2 for Ben to approve as the rule.

## 7. Size and shift

**Smaller.** The app's picture is 402 pt wide and the mock 390. Shown at one width, everything in the app is drawn 3.0% smaller (390 / 402); shown at one height, as `make compare` did, 3.4% smaller (the mock enlarged by 2622 / 2532). Either way that is the comparison. At the same pixels a point, which `make compare` now shows:

- **Text: not smaller.** 141 strings are the same width on both sides to within 1 pt (section 3). It looks smaller because the mock's is heavier.
- **Cards: wider, and shorter.** The app's cards are 362 pt wide against 350, as its screen is 12 pt wider. They are 2 to 9 pt shorter (section 6), which is real and is part of "smaller".
- **Short sheets: 4% smaller** (section 4), real.

So the 3% was the whole of the "smaller" in the side-by-sides, and on the phone what is left is the cards' lost height and the short sheets.

**Shifted down**, measured on four pushed screens and two tabs, app against mock:

| | App | Mock | App lower by |
|---|---|---|---|
| Bar buttons, centre | 83.8 pt | 80.0 pt | 3.8 pt |
| A pushed screen's small title, top of its ink | 77.0 pt | 72.7 pt | 4.3 pt |
| A pushed screen's first card | 140.0 pt | 128.0 pt | **12.0 pt** |
| A tab's large title (Home's wordmark, Workout) | 125.0, 132.3 pt | 113.3, 120.3 pt | 11.7, 12.0 pt |

The bar's buttons are 4 pt lower: the iPhone 17's status bar is taller than the demo's. The content is 12 pt lower: those 4 pt, and 8 pt more because the system's navigation bar ends lower under its buttons than the demo's 44 pt row (102 pt from the top in the demo) does, while the app keeps the README's 24 pt content-top under the system's bar. (The lead's note says the bar is 54 pt; measured from the pictures the difference it makes is 8 pt, not 10.) Issue 95 point 6 took the system's height as the default. The README asks for "Apple's standard large-title navigation bar" and the 24 pt; the demo's 128 pt from the top cannot be had with both. A smaller content-top under the system bar (14 pt instead of 24) would put the first card where the demo's is; that is a README number and Ben's.

## What was found, by kind

| # | Difference | Size | Kind | How sure |
|---|---|---|---|---|
| 1 | Mock text heavier (Mac font smoothing in `make mocks`) | +18.7% ink, about 1.5 weights | Artefact of the comparison, and a question for Ben: it is how he has always seen his design | Measured, both ways. That an iPhone does not smooth is known, not measured |
| 2 | Short sheets drawn at 96% | Text 4% smaller, 14% less ink, soft borders | The system's; Ben's call whether to live with it | Measured in the simulator; not on the phone |
| 3 | Sheet has no rim | 1 pt, `#34353A` against `#181A1F` (ΔE 12) | The demo draws it; the README names it only for the tab bar. Ben asked for "our mock" on sheets | Measured |
| 4 | `make compare` enlarged the mock | 3.5% | Artefact of the comparison. **Fixed** | Measured, tested |
| 5 | Top card's top edge softened at rest | ΔE 5.3 on one 1 pt line | **Plain mistake** against the README | Measured; the fix is proven in a scratch build |
| 6 | Day tile letters, this week's name in a lift's sheet | One weight lighter | The demo against the README; Ben's call | Read from the CSS |
| 7 | Tabular digits in running text | 2 to 5 pt wider | The demo against the README; Ben's call | Measured |
| 8 | This week's tint | 10% against the demo's 8% (ΔE 1.9) | The demo against the README; Ben's call | Measured |
| 9 | Review page images | 65% size, JPEG | Artefact of the comparison | Measured |
| 10 | Card border inside the padding | 1 pt on every side of every card; cards 2 pt shorter | **Plain mistake** in translating the README's CSS | Measured on all 19 states |
| 11 | Card paddings the README does not name | up to 7 pt (`workout.noProgram`'s top), 3 pt on Home's top cards | The demos against the README; **Ben's rule** | Measured, and read from the CSS |
| 12 | Card gap 8 and section gaps of 18 to 20 in two demos | 4 pt; 4 to 6 pt | The demos against the README; Ben's | Measured |
| 13 | Content 12 pt lower on pushed screens | 12 pt | The system's bar against the demo's row; a README number could absorb it; Ben's | Measured |
| 14 | "Smaller" in the side-by-sides | 3.0 to 3.4% | Artefact of the comparison (fixed in `make compare`); what is real is 10, 11 and the short sheets | Measured |

## What I would change, most effect first

"Pictures" are the 19 references on `main` today; a change to a shared component also re-records whatever the three workers in flight have added.

| | Change | Moves the app toward the mock | Pictures re-recorded | Whose call |
|---|---|---|---|---|
| 1 | **Decide the text weight on the phone.** Put the two in the device lab: type as stated, and one weight heavier. One step heavier brings the mock's lead from +17% to −2% on the overview (scratch build B), and makes text 2% to 4% wider, so some lines will need checking for fit. Before that, Ben opens a demo on his phone: if it looks like the app, he may want nothing | Most, if he picks heavier | None to try it. All 19 if he picks it | Ben |
| 2 | **Render the mocks with the smoothing off** (`-webkit-font-smoothing: antialiased`, one rule in `scripts/mock-frame.html`), so a side-by-side shows what a phone would draw. Until 1 is decided this is the honest comparison; if he picks heavier, leave the mocks as they are | Nothing in the app; every comparison stops flattering the mock | 0 references; all 19 mocks are rendered again | Lead |
| 3 | **The sheet's rim**: 1 pt of white at 12% in `SheetFrame`'s background, and its lighter top if wanted. One new colour token | The sheets, clearly | 5 (the two lift sheets, the two block sheets, Change schedule) | Ben said "our mock" for sheets; a token is new, so the lead's |
| 4 | **Short sheets at 96%.** Options, none tried: show these three sheets at full height; keep them and accept the system's scaling; or look for a presentation the system does not scale. Needs a look on the phone first | The two short sheets, most of all | 3 | Ben, after a look |
| 5 | **Hide the bar's soft edge at rest** in `PushedPage` | One line on every pushed page | 12 (every picture but Home's three and the Workout tab's four) | No decision: the README says so |
| 5a | **The card's border outside its padding** in `Card` (reading 1 in section 6) | Every card 2 pt taller, its content 1 pt further in | all 19 | No decision, by my reading; the lead's to confirm, as it touches every picture |
| 5b | **The rule for card padding** (reading 2 or 3 in section 6) | Most of what Ben saw on `workout.noProgram` and Home | 9 to 15 | Ben, once, as a rule |
| 6 | The small ones: day tile letters to 12/600, this week's name to 13/700, the row's tint to 8%, proportional digits in running text | Little, each | 10, 1, 1, most | Ben, as one list |
| 7 | The review page: link the full-size comparison, or show crops at their own pixels, instead of a 65% JPEG | Nothing in the app | 0 | Lead |

Done on this branch: `make compare` draws both sides at their own pixels, and the mocks are drawn with the smoothing off (2); each has a test that failed before its change.

## One state, three ways

The overview, from real simulator screenshots, nothing resampled. Scratch A is the top edge and the rim; scratch B adds every type weight one step heavier. Neither is committed.

![The overview: today, scratch A, scratch B, the mock as committed, the mock with smoothing off](2026-11-30-crispness/2-overview-today-proposed-mock.png)

![A lift's sheet: today, with the rim, with heavier type, the mock twice](2026-11-30-crispness/3-large-sheet.png)

## Debt, and what was not checked

- **Nothing was measured on the phone.** Sections 2 to 4 are the simulator; section 5 is reasoning.
- **That iOS does not smooth text as the Mac does** is known behaviour, not something measured here. Ben's test in section 5 settles it.
- **The short sheet's 96%** was seen in the reference pictures and in a live screenshot of the simulator. Whether a phone does the same was not checked, and no way round it was tried.
- **The type audit pairs strings by text recognition.** It kept 141 pairs of 246 found; the rest were dimmed behind a sheet, on a short sheet, or not the same element. A string the recogniser missed was not compared.
- **Line heights and paragraph spacing** were not compared.
- **The measuring tools are not committed.** They are scratch: Python with numpy in a virtual environment, two small Swift tools, the patches for scratch A and B. They are in the worker's scratchpad, which a restart clears: `/private/tmp/claude-501/-Users-ben--herdr-worktrees-apex-chore-ios-crispness-investigation/e2f9ce7d-e8bc-4756-b1cf-52b97f14a12b/scratchpad/` (`tools/`, `scratch-a.patch`, `scratch-b.patch`).
- **The figures are PNG crops, 1.4 MB together**, committed beside this file so the pixels are the evidence.
