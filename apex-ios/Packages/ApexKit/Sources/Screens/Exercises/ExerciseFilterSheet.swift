import ScreenModels
import SwiftUI

/// All exercises' filter (r8c): the short sheet, Filter with the blue ✓ that applies, the three rollers' labels
/// over them (`ExerciseRollers`) and Reset under them, which puts all three back on All without applying. Design:
/// the All Exercises Demo's sheet (design/export/app/exercises.dc.html: `padding:0 20px 8px`; the labels 11/700
/// uppercase, 6 above the rollers, 14 under the header; the rollers 150 tall; Reset's 44 px row 14 under them,
/// 13/600 in the second grey). Picks are kept on the sheet until ✓ (`applyF`).
struct ExerciseFilterSheet: View {
    @Binding var filter: ExerciseFilter
    @State private var draft: ExerciseFilter
    @Environment(\.dismiss) private var dismiss

    private enum Metric {
        static let labelsTop: CGFloat = 14
        static let labelToRollers: CGFloat = 6
        static let rollers: CGFloat = 150
        static let resetTop: CGFloat = 14
        static let resetRow: CGFloat = 44
        static let shares: [CGFloat] = [1, 1.2, 1.05]
        /// A label's line: 11 px type.
        static let labelRow: CGFloat = 14
    }

    init(filter: Binding<ExerciseFilter>) {
        _filter = filter
        _draft = State(initialValue: filter.wrappedValue)
    }

    var body: some View {
        SheetFrame(title: "Filter", line: nil, height: .content, done: apply) {
            VStack(spacing: 0) {
                labels
                    .padding(.top, Metric.labelsTop)
                    .padding(.bottom, Metric.labelToRollers)
                ExerciseRollers(filter: $draft)
                    .frame(height: Metric.rollers)
                    .overlay { dividers }
                Button("Reset") { draft = ExerciseFilter() }
                    .font(Tokens.Typography.buttonSecondary)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: Metric.resetRow)
                    .padding(.top, Metric.resetTop)
            }
        }
        .sensoryFeedback(.selection, trigger: draft)
    }

    private func apply() {
        filter = draft
        dismiss()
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
