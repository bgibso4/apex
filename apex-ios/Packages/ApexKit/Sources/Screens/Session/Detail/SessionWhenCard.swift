import ScreenModels
import SwiftUI

/// Edit session's When: Date, Start and Duration as grey pills, each opening its picker inline under its row (the
/// graphical calendar, wheels for Start and Duration), blue while open; one open at a time (session-decisions,
/// turn 9a, Locked: "grey pills, inline pickers"). Every value reads in the workout's zone.
/// Design: the demo's When card (`padding:0 16px`; rows `min-height:52px` under a hairline; the pill
/// `padding:6px 11px`, radius 8, 15/600; the wheels 180 high).
struct SessionWhenCard: View {
    @Binding var draft: SessionDraft

    private enum Row: CaseIterable {
        case date, start, duration
    }

    @State private var open: Row?

    private enum Metric {
        static let card = EdgeInsets.card(top: 0, bottom: 0)
        static let row: CGFloat = 52
        static let pill = EdgeInsets(top: 6, leading: 11, bottom: 6, trailing: 11)
        static let pillRadius: CGFloat = 8
        static let wheel: CGFloat = 180
        /// Duration's wheels: a day's hours (a workout left running overnight is put right here), every minute.
        static let hours = 0...23
        static let minutes = 0...59
    }

    var body: some View {
        Card(padding: Metric.card) {
            VStack(spacing: 0) {
                ForEach(Array(Row.allCases.enumerated()), id: \.element) { index, row in
                    if index > 0 { Hairline() }
                    line(row)
                    if open == row { picker(row) }
                }
            }
        }
        .environment(\.timeZone, draft.zone)
    }

    private func line(_ row: Row) -> some View {
        Button {
            withAnimation(Tokens.Motion.smooth) { open = open == row ? nil : row }
        } label: {
            HStack {
                Text(label(row))
                    .font(Tokens.Typography.lead.weight(.regular))
                    .foregroundStyle(Tokens.Color.text)
                Spacer(minLength: Tokens.Spacing.sectionLabelGap)
                Text(value(row))
                    .font(Tokens.Typography.lead)
                    .foregroundStyle(open == row ? Tokens.Color.accent : Tokens.Color.text)
                    .padding(Metric.pill)
                    .background(
                        open == row ? Tokens.Color.accentTint : Tokens.Color.tagFill,
                        in: RoundedRectangle(cornerRadius: Metric.pillRadius))
            }
            .frame(minHeight: Metric.row)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private func picker(_ row: Row) -> some View {
        switch row {
        case .date:
            DatePicker("Date", selection: $draft.day, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .tint(Tokens.Color.accent)
        case .start:
            DatePicker("Start", selection: $draft.timeOfDay, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .frame(height: Metric.wheel)
        case .duration:
            HStack(spacing: 0) {
                wheel("Hours", selection: $draft.durationHours, range: hours, unit: "h")
                wheel("Minutes", selection: $draft.durationRestMinutes, range: Metric.minutes, unit: "m")
            }
            .frame(height: Metric.wheel)
        }
    }

    /// A day's hours, or more for a workout already longer, so the wheel always holds its value.
    private var hours: ClosedRange<Int> { Metric.hours.lowerBound...max(Metric.hours.upperBound, draft.durationHours) }

    private func wheel(_ title: String, selection: Binding<Int>, range: ClosedRange<Int>, unit: String) -> some View {
        Picker(title, selection: selection) {
            ForEach(range, id: \.self) { Text("\($0) \(unit)").tag($0) }
        }
        .pickerStyle(.wheel)
    }

    private func label(_ row: Row) -> String {
        switch row {
        case .date: "Date"
        case .start: "Start"
        case .duration: "Duration"
        }
    }

    private func value(_ row: Row) -> String {
        switch row {
        case .date: draft.dateLabel
        case .start: draft.startLabel
        case .duration: draft.duration
        }
    }
}
