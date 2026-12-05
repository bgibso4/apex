import ScreenModels
import SwiftUI

/// The set editor: the standard short sheet with the close button, "Set 1" and the blue ✓; the weight and the reps
/// (or meters) on two wheels with their captions, or a time on a wheel of minutes and one of seconds with a colon
/// between them and one caption, time (the time editor), or typed in two fields over the number pad (123); under them This
/// set · Remaining sets and ◎ · 123, drawn as the segmented control the session's tabs use. Close, a swipe down or a
/// tap outside keeps nothing; ✓ keeps the numbers. Design: APEX README, "Workout session, set editor"; the live demo's sheet.
struct SetEditorSheet: View {
    @Binding var editor: SetEditor
    let save: () -> Void

    private enum Field: Hashable {
        case weight
        case amount
    }

    @FocusState private var focus: Field?
    @Environment(\.takesFocusOnAppear) private var takesFocusOnAppear

    private enum Metric {
        /// The demo's wheels: five rows of 30, the chosen one in the middle.
        static let wheelHeight: CGFloat = 150
        static let captionGap: CGFloat = 6
        static let stripGap: CGFloat = 16
        static let fieldHeight: CGFloat = 52
        /// The demo's ◎ · 123 switch: 98 of the strip's 334 (`width:{{ teCapW }}` beside a flexible This set ·
        /// Remaining sets).
        static let modeWidth: CGFloat = 98
        /// The time editor's weight wheel: its own fixed 112 px on the left (APEX README, "time editor").
        static let timeWeightWidth: CGFloat = 112
    }

    var body: some View {
        SheetFrame(title: editor.title, line: nil, height: .content, done: save, canBeDone: editor.canKeep) {
            VStack(spacing: Metric.stripGap) {
                switch editor.mode {
                case .wheels: wheels
                case .typing: fields
                }
                HStack(spacing: Tokens.Spacing.cardGap) {
                    SegmentSwitch(
                        segments: [("This set", SetEditor.Scope.thisSet), ("Remaining sets", .remainingSets)],
                        selection: $editor.scope,
                        segmentHeight: SegmentSwitchMetric.tonalSegmentHeight
                    )
                    SegmentSwitch(
                        segments: [("◎", SetEditor.Mode.wheels), ("123", .typing)],
                        selection: $editor.mode,
                        segmentHeight: SegmentSwitchMetric.tonalSegmentHeight
                    )
                    .frame(width: Metric.modeWidth)
                }
            }
            .keyboardForm($focus, order: editor.takesWeight ? [.weight, .amount] : [.amount])
        }
        // As it opens on 123 only where a field may take focus by itself (`takesFocusOnAppear`); a switch to 123
        // always focuses.
        .onAppear { if takesFocusOnAppear { focusField(for: editor.mode) } }
        .onChange(of: editor.mode) { _, mode in focusField(for: mode) }
    }

    private func focusField(for mode: SetEditor.Mode) {
        focus = mode == .typing ? (editor.takesWeight ? .weight : .amount) : nil
    }

    @ViewBuilder
    private var wheels: some View {
        if editor.produces == .seconds { timeWheels } else { amountWheels }
    }

    private var weightWheel: some View {
        wheel(
            editor.weightCaption,
            Picker("Weight", selection: weight) {
                ForEach(editor.weights, id: \.self) { Text(editor.written($0)).tag($0) }
            })
    }

    /// The weight on its own fixed wheel behind a hairline, then minutes : seconds under one caption.
    private var timeWheels: some View {
        HStack(spacing: 0) {
            if editor.takesWeight {
                weightWheel.frame(width: Metric.timeWeightWidth)
                Hairline(.vertical).frame(height: Metric.wheelHeight)
            }
            VStack(spacing: Metric.captionGap) {
                HStack(spacing: 0) {
                    Picker("Minutes", selection: $editor.minutes) {
                        ForEach(editor.minuteWheel, id: \.self) { Text("\($0)").tag($0) }
                    }
                    Text(":")
                        .font(Tokens.Typography.readout)
                        .foregroundStyle(Tokens.Color.text)
                    Picker("Seconds", selection: $editor.seconds) {
                        ForEach(editor.secondWheel, id: \.self) { Text(String(format: "%02d", $0)).tag($0) }
                    }
                }
                .pickerStyle(.wheel)
                .frame(height: Metric.wheelHeight)
                Eyebrow(text: editor.amountCaption)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var amountWheels: some View {
        HStack(spacing: 0) {
            if editor.takesWeight { weightWheel }
            wheel(
                editor.amountCaption,
                Picker(editor.amountCaption, selection: amount) {
                    ForEach(editor.amounts, id: \.self) { Text("\($0)").tag($0) }
                })
        }
    }

    private func wheel(_ caption: String, _ picker: some View) -> some View {
        VStack(spacing: Metric.captionGap) {
            picker
                .pickerStyle(.wheel)
                .frame(height: Metric.wheelHeight)
            Eyebrow(text: caption)
        }
        .frame(maxWidth: .infinity)
    }

    private var fields: some View {
        HStack(spacing: Tokens.Spacing.cardGap) {
            if editor.takesWeight {
                field(editor.weightCaption, text: Binding(get: { editor.weightText }, set: { editor.type(weight: $0) }))
                    .keyboardType(.decimalPad)
                    .focused($focus, equals: .weight)
                    .keyboardClearField(Field.weight)
            }
            field(
                editor.amountCaption,
                text: Binding(get: { editor.amountText }, set: { editor.type(amount: $0) })
            )
            .keyboardType(.numberPad)
            .focused($focus, equals: .amount)
            .keyboardClearField(Field.amount)
        }
    }

    private func field(_ caption: String, text: Binding<String>) -> some View {
        VStack(spacing: Metric.captionGap) {
            TextField(caption, text: text)
                .font(Tokens.Typography.readout)
                .foregroundStyle(Tokens.Color.text)
                .multilineTextAlignment(.center)
                .frame(height: Metric.fieldHeight)
                .background(Tokens.Color.fieldBase, in: .rect(cornerRadius: Tokens.Radius.nested))
            Eyebrow(text: caption)
        }
        .frame(maxWidth: .infinity)
    }

    /// The wheel's weight: none yet reads as 0 on it, where its first move starts.
    private var weight: Binding<Double> {
        Binding(get: { editor.weight ?? 0 }, set: { editor.weight = $0 })
    }

    private var amount: Binding<Int> {
        Binding(get: { editor.amount ?? 0 }, set: { editor.amount = $0 })
    }
}
