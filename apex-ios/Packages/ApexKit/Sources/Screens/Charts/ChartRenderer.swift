/// Which library draws a chart (spike/ios-charts): Apple's Swift Charts, behind `SwiftCharts/`, or the app's own
/// shapes, in `Drawn/`. Every chart view in this folder takes one, so the device lab can show the two side by side.
nonisolated enum ChartRenderer: String, CaseIterable, Sendable {
    case swiftCharts
    case drawn

    var title: String {
        switch self {
        case .swiftCharts: "Swift Charts"
        case .drawn: "Drawn"
        }
    }
}
