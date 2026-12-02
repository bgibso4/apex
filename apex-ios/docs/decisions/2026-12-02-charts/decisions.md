# How APEX draws its charts (2026-12-02)

**Asked:** before segment 12 (Progress · Charts), how the app draws its charts (roadmap, "Technology choices that go to Ben first"; asked for by Ben, 2026-11-29). Swift Charts was what July's spec expected.

**Shown:** `page.html`. Every chart in his designs was listed, and the hardest two were built both ways on the simulator, beside his mocks: Exercise detail's est. 1RM graph at rest and held on a PR, and Progress's training bars and Avg RPE sparkline morphing 6M to 1Y.

- A · Apple's Swift Charts, imported only in `Screens/Charts/SwiftCharts/`.
- B · drawn in SwiftUI (Path, Shape), as BlockBars, BlockColumns, StepLine and the Recovery bars are today. **Recommended.** Both reach the mock at rest. Only B does the locked range morph (Progress turn 23a): with A, the bars that go vanish, the outlined week jumps and the sparkline doesn't animate. A's month labels can't be centred on iOS 27, because `AxisValueLabel(anchor:)` is ignored (FB23354502).
- C · a third-party library (DGCharts, AAChartKit, SwiftUICharts, ChartView). Researched, not built: none does the morph or the strip.
- Either way, the gateway is `Screens/Charts/`: our own values (`TrendSeries`, `WeeklyBars`, `SparkSeries`) and one component per chart.

**The spike:** branch `spike/ios-charts` (pushed, never merged), lab exhibit `lab.charts`. Launch arguments: `-chartsRenderer drawn`, `-chartsRange 1Y`, `-chartsDrag YES`, `-chartsAutoToggle YES`.

**Decided:** asked; not answered.

**Left for whoever builds segment 12, once Ben answers:**
- Try the drag with a finger on the phone, along with the 6 pt snap and the PR haptic. Only a held selection was shown.
- Not built yet: PR dots under 7 px merging (exercise notes), and the accessory graph (weight over reps bars, 34a/38a).
- The spare bars in B's morph fold into the right edge and look busy mid-way. Tune that.
- Unknown: whether the iOS 27 BarMark bugs (FB23354502) are fixed in the released 27.x. This matters only for A.
- The spike added a `chart-range` motion token (600 ms ease-in-out) on its branch. Segment 12 adds it for real.
- The tile sparkline style (progress 11c/12a) was Ben's lean and was built, but it carries no Locked stamp.
