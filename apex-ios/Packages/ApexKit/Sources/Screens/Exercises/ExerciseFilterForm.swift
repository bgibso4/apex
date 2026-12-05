import ScreenModels
import SwiftUI

/// What the Filter holds, in All exercises' sheet and on Add exercise's Filter page: the three rollers' labels over
/// them (`ExerciseRollers`), on Add exercise the Sort under them (Recent · A to Z · Most done), and Reset, which puts
/// every roller back on All, and the sort on Recent, without applying. Design: the All Exercises Demo's sheet
/// (design/export/app/exercises.dc.html: the labels 11/700 uppercase, 6 above the rollers, 14 under the header; the
/// rollers 150 tall; Reset's 44 px row 14 under them, 13/600 in the second grey); the live demo's Sort
/// (design/export/app/live.dc.html, `aSortSeg`: its label `margin:18px 2px 8px`, a 3 px track of 30 px segments).
struct ExerciseFilterForm: View {
    @Binding var filter: ExerciseFilter
    /// Add exercise's order; nil on All exercises, which has no Sort.
    var order: Binding<ExercisePicker.Order>?

    private enum Metric {
        static let labelsTop: CGFloat = 14
        static let labelToRollers: CGFloat = 6
        static let rollers: CGFloat = 150
        static let sortTop: CGFloat = 18
        static let sortToSwitch: CGFloat = 8
        static let sortInset: CGFloat = 2
        static let resetTop: CGFloat = 14
        static let resetRow: CGFloat = 44
        static let shares: [CGFloat] = [1, 1.2, 1.05]
        /// A label's line: 11 px type.
        static let labelRow: CGFloat = 14
    }

    var body: some View {
        VStack(spacing: 0) {
            labels
                .padding(.top, Metric.labelsTop)
                .padding(.bottom, Metric.labelToRollers)
            ExerciseRollers(filter: $filter)
                .frame(height: Metric.rollers)
                .overlay { dividers }
            if let order {
                Eyebrow(text: "Sort")
                    .padding(.horizontal, Metric.sortInset)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, Metric.sortTop)
                    .padding(.bottom, Metric.sortToSwitch)
                SegmentSwitch(segments: ExercisePicker.Order.allCases.map { ($0.rawValue, $0) }, selection: order)
            }
            // Sized in the label, so the whole of it takes a tap (issue 378); the button keeps its own style.
            Button {
                filter = ExerciseFilter()
                order?.wrappedValue = .recent
            } label: {
                Text("Reset")
                    .font(Tokens.Typography.buttonSecondary)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: Metric.resetRow)
                    .contentShape(.rect)
            }
            .padding(.top, Metric.resetTop)
        }
        .sensoryFeedback(.selection, trigger: filter)
    }

    private var labels: some View {
        GeometryReader { proxy in
            HStack(spacing: 0) {
                ForEach(Array(["Body part", "Equipment", "Lift type"].enumerated()), id: \.offset) { place, text in
                    Eyebrow(text: text)
                        .frame(width: proxy.size.width * Metric.shares[place] / Metric.shares.reduce(0, +))
                }
            }
        }
        .frame(height: Metric.labelRow)
    }

    /// The hairlines between the columns.
    private var dividers: some View {
        GeometryReader { proxy in
            let total = Metric.shares.reduce(0, +)
            ForEach(1..<Metric.shares.count, id: \.self) { column in
                Hairline(.vertical)
                    .offset(x: proxy.size.width * Metric.shares.prefix(column).reduce(0, +) / total)
            }
        }
        .allowsHitTesting(false)
    }
}
