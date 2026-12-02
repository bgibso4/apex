#if DEBUG
    import ScreenModels
    import SwiftUI

    /// The charts spike's exhibit (spike/ios-charts, never merged): Exercise detail's est. 1RM graph and two of
    /// Progress's training tiles, drawn by Swift Charts or by the app's own shapes, to choose between them.
    ///
    /// For stills and recordings, launch arguments set where it starts (they go to `UserDefaults`' argument domain):
    /// `-chartsRenderer drawn`, `-chartsRange 1Y`, `-chartsDrag YES` (a press held at the Sep 24 PR) and
    /// `-chartsAutoToggle YES` (6M ↔ 1Y every 2 s).
    struct ChartsExhibit: View {
        @State private var renderer: ChartRenderer
        @State private var range: ChartSamples.Range
        @State private var pick: TrendSeries.Pick?
        private let autoToggle: Bool

        init() {
            let arguments = UserDefaults.standard
            _renderer = State(
                initialValue: ChartRenderer(rawValue: arguments.string(forKey: "chartsRenderer") ?? "") ?? .swiftCharts)
            _range = State(
                initialValue: ChartSamples.Range(rawValue: arguments.string(forKey: "chartsRange") ?? "") ?? .sixMonths)
            _pick = State(initialValue: arguments.bool(forKey: "chartsDrag") ? ChartSamples.recordPick : nil)
            autoToggle = arguments.bool(forKey: "chartsAutoToggle")
        }

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: Tokens.Spacing.cardGap) {
                    SegmentSwitch(segments: ChartRenderer.allCases.map { ($0.title, $0) }, selection: $renderer)
                    Card { TrendChart(series: ChartSamples.trend, renderer: renderer, pick: $pick) }
                    Toggle("Show drag at Sep 24", isOn: dragShown)
                        .font(Tokens.Typography.value)
                        .foregroundStyle(Tokens.Color.textSecondary)
                    SegmentSwitch(
                        segments: ChartSamples.Range.allCases.map { ($0.rawValue, $0) },
                        selection: $range.animation(Tokens.Motion.chartRange))
                    HStack(spacing: Tokens.Spacing.cardGap) {
                        tile("Sets / week") { BarsChart(bars: ChartSamples.sets(range), renderer: renderer) }
                        tile("Avg RPE") { SparkChart(series: ChartSamples.rpe(range), renderer: renderer) }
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
                    withAnimation(Tokens.Motion.chartRange) { range = range == .sixMonths ? .oneYear : .sixMonths }
                }
            }
        }

        private var dragShown: Binding<Bool> {
            Binding(get: { pick != nil }, set: { pick = $0 ? ChartSamples.recordPick : nil })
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
