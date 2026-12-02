import CoreGraphics

/// The est. 1RM graph's measurements, and the Weight graph's, which shares its plot, strip, months and legend
/// (accessory.dc.html). Design: design/export/app/exercise.dc.html, the graph's `<svg width="318" height="186">`: a
/// plot 150 high, the scale's labels right-aligned at the svg's edge, the strip `y="156"` 14 high with `rx="3"`, the
/// months' baseline at 184, PR dots `r="3.2"`, a session's dot `r="2.6"`, the picked dot `r="4"`.
/// Two depart from it (Ben, 2026-12-02, comparing the spike's renderers; `design/README.md`, "Decided by Ben"): the
/// label column is Swift Charts' 25 where the mock's is 30, and a PR dot is 8 across where the mock's is 6.4.
nonisolated enum TrendStyle {
    static let plotHeight: CGFloat = 150
    static let labelColumn: CGFloat = 25
    static let stripGap: CGFloat = 6
    static let stripHeight: CGFloat = 14
    /// The svg's foot, under the months' baseline.
    static let height: CGFloat = 186
    static let lineWidth: CGFloat = 2
    static let bestWidth: CGFloat = 1.3
    /// The best of a range with no PR: `stroke-width="1.1" stroke-dasharray="3 3"`.
    static let dashedWidth: CGFloat = 1.1
    static let dash: [CGFloat] = [3, 3]
    static let gridWidth: CGFloat = 1
    static let ruleWidth: CGFloat = 1
    static let recordDot: CGFloat = 8
    static let sessionDot: CGFloat = 5.2
    static let pickedDot: CGFloat = 8
    /// The rule over a picked PR, and over a picked session (`stroke-opacity` 0.8 and 0.7).
    static let recordRuleOpacity = 0.8
    static let sessionRuleOpacity = 0.7
    static let segmentRadius: CGFloat = 3
    /// Between two blocks of a program, and before a program's first block.
    static let blockGap: CGFloat = 1
    static let programGap: CGFloat = 3
    static let outlineWidth: CGFloat = 1
    /// The legend under the graph (`margin-top:10px`, entries `gap:14px`, a line's swatch 14 wide), the Weight
    /// graph's too.
    static let legendTop: CGFloat = 10
    static let legendSpacing: CGFloat = 14
    static let legendSwatch: CGFloat = 14
    /// The months' labels: their middle, 6 above the svg's foot (baseline 184 at 10 pt).
    static let monthsDrop: CGFloat = 6

    /// The months' labels' middle.
    static var monthsCentre: CGFloat { height - monthsDrop }
    /// The strip's top.
    static var stripTop: CGFloat { plotHeight + stripGap }
}
