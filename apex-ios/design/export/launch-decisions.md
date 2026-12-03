# Launch screen — decisions log

Same rules as the other logs: every option in `Launch Screen Explorations.dc.html` carries a stamp. **Locked** = stands · **Rejected** = turned down · **Superseded** = replaced by a later turn. Only the owner locks or rejects. **Highest turn number wins.**

## Scoping · 2026-12-02
Checklist s06 "Launch screen". Ben (2026-12-02): "ill start reviewing the demos. Can you start the launch screen in the meantime?"
Today: apex-rn SplashScreen.tsx (mark + PEX 66px Exo 2 + italic creed, min 2s, scale-fade out). apex-ios: INFOPLIST_KEY_UILaunchScreen_Generation YES with no keys (plain black, dark only); the database opens before the first frame, so no load wait.

### Turn 1 · 2026-12-02 · what you see while APEX opens

| Id | Option | Stamp |
|---|---|---|
| 1a | Apple's launch screen: APEX's background + an empty tab bar, nothing else | Not picked (1b) |
| 1b | Apple's launch screen: the icon's A mark centered on the dark background (Claude's pick) | **Locked** · Ben: "Yeah B i think" |
| 1c | 1b, then today's splash (mark, PEX, creed) held ≥2s, scale-fade into Home | Not picked ("slows things down too much") |

Ben (2026-12-02): “Yeah B i think. I like the C option but i think it slows things down too much today. Not sure if we can incoporate this somehwere else though?”

### Turn 2 · 2026-12-02 · a place for the creed

| Id | Option | Stamp |
|---|---|---|
| 2a | The program review's last frame: creed line 1 as the headline, line 2 under it in grey, in place of "Week by week, it's all in the summary." (Claude's pick) | **Locked** · Ben: "yeah 2a" |
| 2b | The foot of Settings, under About: a small dimmed A mark and the creed in grey italics | Not picked (2a) |

Ben (2026-12-02): “yeah 2a” → 2a locked. Built into the Program Review Demo’s last frame (and the APEX App Demo); README updated.
