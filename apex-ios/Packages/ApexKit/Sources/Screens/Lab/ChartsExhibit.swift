#if DEBUG
    import ScreenModels
    import SwiftUI

    /// The charts as the app draws them (Ben chose drawn in SwiftUI, 2026-12-02: docs/decisions/2026-12-02-charts):
    /// two of Progress's Training tiles over sample data, and the 6M | 1Y switch that morphs them. Exercise
    /// detail's est. 1RM graph joins it with segment 13.
    ///
    /// For stills and recordings, launch arguments set where it starts (they go to `UserDefaults`' argument
    /// domain): `-chartsRange 1Y`, and `-chartsAutoToggle YES` (6M ↔ 1Y every 2 s).
    struct ChartsExhibit: View {
        @State private var range: ChartSamples.Range
        private let autoToggle: Bool

        init() {
            let arguments = UserDefaults.standard
            let range = ChartSamples.Range(rawValue: arguments.string(forKey: "chartsRange") ?? "")
            _range = State(initialValue: range ?? .sixMonths)
            autoToggle = arguments.bool(forKey: "chartsAutoToggle")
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
                }
                .padding(.horizontal, Tokens.Spacing.screenPadding)
                .padding(.top, Tokens.Spacing.contentTop)
            }
            .background { ScreenField() }
            .navigationTitle(LabExhibit.charts.title)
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
