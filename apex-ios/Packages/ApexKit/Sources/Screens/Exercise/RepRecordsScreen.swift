import ScreenModels
import SwiftUI

/// Rep records, Show all's page: the latest record over every other tracked count, then History by year with a
/// menu to narrow it to one count; each row opens the workout that set it (exercise turn 18a; exercise-detail-notes,
/// "Rep records").
/// Design: design/export/app/exercise.dc.html (the latest's card `padding:16px 16px 14px`, centred, its value 30/800
/// 6 under the eyebrow, its line 13/600 2 under; the others 14 under it over a hairline 12 above them, `gap:20px`,
/// each `min-width:44px`, 11/600 over 15/700; History's row `margin:24px 2px 4px;min-height:44px`, the menu's pill
/// 36 tall `padding:0 12px 0 16px` 14/600; a year 12/500 with a rule, `margin:2px 2px 8px`).
struct RepRecordsScreen: View {
    @Bindable var model: ExerciseDetailModel

    private enum Metric {
        static let latest = EdgeInsets.card(top: 16, bottom: 14)
        static let eyebrowToValue: CGFloat = 6
        static let valueToUnit: CGFloat = 5
        static let valueToLine: CGFloat = 2
        static let lineToOthers: CGFloat = 14
        static let ruleToOthers: CGFloat = 12
        static let othersGap: CGFloat = 20
        static let other: CGFloat = 44
        static let historyTop: CGFloat = 14
        static let historyRow: CGFloat = 44
        static let pill: CGFloat = 36
        static let pillLeading: CGFloat = 16
        static let pillTrailing: CGFloat = 12
        static let pillGap: CGFloat = 10
        static let yearGap: CGFloat = 10
        static let yearToCard: CGFloat = 8
        static let row: CGFloat = 48
    }

    var body: some View {
        PushedPage(title: "Rep records") {
            VStack(alignment: .leading, spacing: Tokens.Spacing.cardGap) {
                switch model.page {
                case .loaded(let page): content(page.records)
                case .failed(let failure): StorageFailedView(failure: failure)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
        .onAppear { model.appear() }
    }

    @ViewBuilder
    private func content(_ records: RepRecords) -> some View {
        if let latest = records.latest {
            latestCard(latest, others: records.others)
        }
        historyHeading
            .padding(.top, Metric.historyTop)
        ForEach(records.years(reps: model.recordsReps), id: \.year) { year in
            VStack(alignment: .leading, spacing: Metric.yearToCard) {
                HStack(spacing: Metric.yearGap) {
                    Text(year.year)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textMuted)
                    Hairline()
                }
                Card(padding: .card(top: 0, bottom: 0)) {
                    VStack(spacing: 0) {
                        ForEach(Array(year.records.enumerated()), id: \.offset) { index, record in
                            if index > 0 { Hairline() }
                            Button {
                                model.open(record)
                            } label: {
                                historyRow(record)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func latestCard(_ latest: RepRecords.Record, others: [RepRecords.Count]) -> some View {
        Card(padding: Metric.latest) {
            VStack(spacing: 0) {
                Eyebrow(text: "Latest record")
                HStack(alignment: .firstTextBaseline, spacing: Metric.valueToUnit) {
                    Text(latest.weightText)
                        .font(Tokens.Typography.recordLarge)
                        .tracking(Tokens.Typography.recordLargeTracking)
                        .foregroundStyle(Tokens.Color.text)
                    Text(latest.unit)
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textMuted)
                }
                .padding(.top, Metric.eyebrowToValue)
                HStack(spacing: 0) {
                    Text("\(latest.repsText) · \(latest.dayText) · ")
                        .foregroundStyle(Tokens.Color.textSecondary)
                    Text(latest.gainText)
                        .foregroundStyle(latest.gain == nil ? Tokens.Color.textSecondary : Tokens.Color.moss)
                }
                .font(Tokens.Typography.value)
                .padding(.top, Metric.valueToLine)
                VStack(spacing: Metric.ruleToOthers) {
                    Hairline()
                    HStack(spacing: Metric.othersGap) {
                        ForEach(others, id: \.reps) { count in
                            VStack(spacing: 1) {
                                Text(count.repsText)
                                    .font(Tokens.Typography.metricLabel)
                                    .foregroundStyle(Tokens.Color.textMuted)
                                Text(count.weight ?? "–")
                                    .font(Tokens.Typography.recordValue)
                                    .foregroundStyle(count.weight == nil ? Tokens.Color.textMuted : Tokens.Color.text)
                            }
                            .frame(minWidth: Metric.other)
                        }
                    }
                }
                .padding(.top, Metric.lineToOthers)
            }
            .frame(maxWidth: .infinity)
        }
    }

    /// History, with Apple's menu to narrow it: All reps, then every tracked count.
    private var historyHeading: some View {
        HStack {
            Eyebrow(text: "History")
            Spacer(minLength: 0)
            Menu {
                pick(nil, "All reps")
                ForEach(RepRecords.trackedCounts, id: \.self) { reps in
                    pick(reps, RepRecords.repsText(reps))
                }
            } label: {
                HStack(spacing: Metric.pillGap) {
                    Text(model.recordsReps.map(RepRecords.repsText) ?? "All reps")
                        .foregroundStyle(Tokens.Color.text)
                    Image(systemName: "chevron.up.chevron.down")
                        .foregroundStyle(Tokens.Color.textSecondary)
                }
                .font(Tokens.Typography.buttonSecondary)
                .padding(.leading, Metric.pillLeading)
                .padding(.trailing, Metric.pillTrailing)
                .frame(height: Metric.pill)
                .background(Tokens.Color.tonalFill, in: .capsule)
            }
            .menuOrder(.fixed)
        }
        .frame(minHeight: Metric.historyRow)
    }

    private func pick(_ reps: Int?, _ title: String) -> some View {
        Button {
            model.recordsReps = reps
        } label: {
            if model.recordsReps == reps {
                Label(title, systemImage: "checkmark")
            } else {
                Text(title)
            }
        }
    }

    /// History's row: as the card's, with what it beat by ("+10", "First") where New was.
    private func historyRow(_ record: RepRecords.Record) -> some View {
        RepRecordRow(record: record, showsGain: true)
            .frame(minHeight: Metric.row)
            .contentShape(.rect)
    }
}
