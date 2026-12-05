import ScreenModels
import SwiftUI

/// A session laid out: its warm-up, its exercises and its post-workout protocols, each one card of rows under its
/// label. A superset stays inside the Exercises card: a Superset label with its rounds over its rows, which a
/// line down their left side joins. Design: APEX README, Workout tab, session preview (owner 2026-11-24); the
/// measurements are the Workout demo's (design/export/app/workout.dc.html).
struct SessionPlanView: View {
    let plan: SessionPlan

    private enum Metric {
        static let supersetTop: CGFloat = 12
        static let supersetBottom: CGFloat = 10
        static let rail: CGFloat = 2
        static let railToRows: CGFloat = 12
        static let labelToRows: CGFloat = 2
    }

    private static let supersetLabel = "Superset"

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
            ForEach(plan.sections) { section in
                VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                    SectionLabel(text: section.title, note: section.note)
                    Card(padding: .cardRows) {
                        VStack(spacing: 0) {
                            ForEach(Array(section.groups.enumerated()), id: \.offset) { index, group in
                                if index > 0 {
                                    Hairline()
                                }
                                switch group {
                                case .rows(let rows):
                                    list(rows, isInSuperset: false)
                                case .superset(let rounds, let rows):
                                    superset(rows, rounds: rounds)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func list(_ rows: [PlanRow], isInSuperset: Bool) -> some View {
        ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
            if index > 0 {
                Hairline()
            }
            ListRow(name: row.name, amount: row.amount, note: row.note, isInSuperset: isInSuperset)
        }
    }

    private func superset(_ rows: [PlanRow], rounds: String?) -> some View {
        VStack(spacing: Metric.labelToRows) {
            HStack(alignment: .firstTextBaseline) {
                Eyebrow(text: Self.supersetLabel)
                Spacer(minLength: 0)
                if let rounds {
                    Eyebrow(text: rounds)
                }
            }
            VStack(spacing: 0) {
                list(rows, isInSuperset: true)
            }
        }
        .padding(.leading, Metric.rail + Metric.railToRows)
        .overlay(alignment: .leading) {
            Tokens.Color.supersetRail.frame(width: Metric.rail)
        }
        .padding(.top, Metric.supersetTop)
        .padding(.bottom, Metric.supersetBottom)
    }
}
