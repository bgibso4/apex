#if DEBUG
    import ScreenModels
    import SwiftUI

    /// The charts as the app draws them (Ben chose drawn in SwiftUI, 2026-12-02: docs/decisions/2026-12-02-charts):
    /// two of Progress's Training tiles over sample data, the 6M | 1Y switch that morphs them, and Exercise
    /// detail's est. 1RM graph over 6M, to press and drag.
    ///
    /// For stills and recordings, launch arguments set where it starts (they go to `UserDefaults`' argument
    /// domain): `-chartsRange 1Y`, `-chartsAutoToggle YES` (6M ↔ 1Y every 2 s), and `-chartsDrag YES` (the est.
    /// 1RM graph held on its last PR), `-chartsSweep YES` (a finger drawn across it and back, for a recording).
    struct ChartsExhibit: View {
        @State private var range: ChartSamples.Range
        @State private var pick: TrendPick?
        private let trend = ChartSamples.trend
        private let autoToggle: Bool
        private let sweep: Bool
        /// The sweep's plot width: an iPhone 17's card less its padding and the scale's column.
        private static let sweepWidth = 304.0

        init() {
            let arguments = UserDefaults.standard
            let range = ChartSamples.Range(rawValue: arguments.string(forKey: "chartsRange") ?? "")
            _range = State(initialValue: range ?? .sixMonths)
            autoToggle = arguments.bool(forKey: "chartsAutoToggle")
            sweep = arguments.bool(forKey: "chartsSweep")
            let lastRecord = trend.sessions.indices.last { trend.sessions[$0].isRecord }
            _pick = State(initialValue: arguments.bool(forKey: "chartsDrag") ? lastRecord.map { .records([$0]) } : nil)
        }

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: Tokens.Spacing.cardGap) {
                    SegmentSwitch(
                        segments: ChartSamples.Range.allCases.map { ($0.rawValue, $0) },
                        selection: $range.animation(Tokens.Motion.chartRange)
                    )
                    HStack(spacing: Tokens.Spacing.cardGap) {
                        tile("Sets / week") { BarsChart(bars: ChartSamples.sets(range)) }
                        tile("Avg RPE") { SparkChart(series: ChartSamples.rpe(range)) }
                    }
                    tile("Est. 1RM") {
                        Text(
                            pick.map { trend.readout(of: $0) }.map {
                                "\($0.label) · \($0.value) \(Measures.standard.weightUnit)"
                            }
                                ?? "Press and drag"
                        )
                        .font(Tokens.Typography.metricLabel)
                        .foregroundStyle(Tokens.Color.textMuted)
                        TrendChart(series: trend, pick: $pick)
                    }
                }
                .padding(.horizontal, Tokens.Spacing.screenPadding)
                .padding(.top, Tokens.Spacing.contentTop)
            }
            .background { ScreenField() }
            .navigationTitle(LabExhibit.charts.title)
            .task {
                guard sweep else { return }
                let stops = Array(stride(from: 0.0, through: Self.sweepWidth, by: 2))
                while !Task.isCancelled {
                    for finger in stops + stops.reversed() {
                        pick = trend.pick(at: finger, width: Self.sweepWidth)
                        // Cancelled when the exhibit closes: the loop's check ends it.
                        try? await Task.sleep(for: .milliseconds(40))
                    }
                }
            }
            .task {
                guard autoToggle else { return }
                while !Task.isCancelled {
                    // Cancelled when the exhibit closes: the loop's check ends it.
                    try? await Task.sleep(for: .seconds(2))
                    withAnimation(Tokens.Motion.chartRange) {
                        range = range == .sixMonths ? .oneYear : .sixMonths
                    }
                }
            }
        }

        private func tile(_ title: String, @ViewBuilder chart: () -> some View) -> some View {
            Card {
                VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                    Eyebrow(text: title)
                    chart()
                }
            }
        }
    }
#endif
