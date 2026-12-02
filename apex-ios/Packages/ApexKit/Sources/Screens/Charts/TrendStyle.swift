import CoreGraphics

/// The est. 1RM graph's measurements, shared by both renderers. All read off the Exercise detail mock at 3× (the
/// 1Y drag crop, `crop_exercise_1Y_drag.png`): a plot 288 × 150, the scale's labels in a 30-wide column at its
/// right, the block strip 13 high under it, the months under that. The snap distance is the mocks' 6pt (APEX
/// README, Est. 1RM graph: "still to settle on device").
nonisolated enum TrendStyle {
    static let plotHeight: CGFloat = 150
    static let labelColumn: CGFloat = 32
    static let stripHeight: CGFloat = 14
    static let stripGap: CGFloat = 6
    static let monthsHeight: CGFloat = 12
    static let lineWidth: CGFloat = 2
    static let bestWidth: CGFloat = 1.5
    static let gridWidth: CGFloat = 1
    static let ruleWidth: CGFloat = 1
    static let dotDiameter: CGFloat = 7
    static let snapDistance: CGFloat = 6
    static let segmentGap: CGFloat = 3
    static let segmentRadius: CGFloat = 4
    static let outlineWidth: CGFloat = 1

    /// The whole graph: the plot, the strip and the months.
    static var height: CGFloat { plotHeight + stripGap + stripHeight + stripGap + monthsHeight }
    /// From the plot's foot to the months' labels: what Swift Charts' axis labels are pushed down by.
    static var monthsDrop: CGFloat { stripGap + stripHeight + stripGap }
}
