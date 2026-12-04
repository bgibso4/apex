import Core
import ScreenModels
import SwiftUI

/// Log a run and Edit run, the large sheet (run-decisions turns 12 to 21): ✕ keeps nothing, ✓ is blue once it can
/// keep the run. The date chip under the title opens the calendar under it, blue while open, no day after today. Then
/// the Distance | Time card with Pace at its foot, typed on the decimal pad and the number pad (the time's digits fill
/// from the right); Where; Intervals; Pain (Pain during and Pain after for a run before today); RPE; the Note. The
/// keyboard's bar steps between Distance, Time and the Note. A save that fails is said over the sheet, which stays.
/// Design: design/export/app/run.dc.html, `lsOpen` (the chip `margin:2px 0 14px;padding:6px 12px;border-radius:8px`;
/// the calendar's box `padding:10px 10px 8px;margin:0 0 14px`; a label `margin:16px 2px 8px`, its value 15/700 with
/// "/ 10" 12/500; Intervals `margin-top:10px;padding:0 12px 0 14px;min-height:48px`; RPE `margin-top:14px`, its
/// label `width:34px`, `gap:14px`, the value `width:24px`, 6 / 8 / 10 `margin-left:48px;margin-right:38px`).
struct LogRunSheet: View {
    @Bindable var form: RunFormModel

    /// The fields the keyboard's arrows walk, in order.
    enum Field: CaseIterable {
        case distance, time, note
    }

    @FocusState private var focus: Field?
    /// The phone's zone: the calendar's today is read there.
    @Environment(\.timeZone) private var timeZone
    @State private var isCalendarOpen = false
    /// Days picked on the calendar: each closes it after the demo's beat.
    @State private var picks = 0

    private enum Metric {
        static let chipTop: CGFloat = 2
        static let chipToCard: CGFloat = 14
        static let chip = EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
        static let chipRadius: CGFloat = 8
        static let calendar = EdgeInsets(top: 10, leading: 10, bottom: 8, trailing: 10)
        static let labelTop: CGFloat = 16
        static let labelToControl: CGFloat = 8
        static let labelInset: CGFloat = 2
        static let intervalsTop: CGFloat = 10
        static let intervals = EdgeInsets(top: 0, leading: 14, bottom: 0, trailing: 12)
        static let intervalsHeight: CGFloat = 48
        static let captionTop: CGFloat = 1
        static let rpeTop: CGFloat = 14
        static let rpeGap: CGFloat = 14
        static let rpeLabel: CGFloat = 34
        static let rpeValue: CGFloat = 24
        static let rpeStopsLeading: CGFloat = 48
        static let rpeStopsTrailing: CGFloat = 38
        /// The demo's 58 under the last field (`lsPadB`), less the 24 the sheet keeps under its content.
        static let bottomRoom: CGFloat = 34
        /// The demo closes the calendar 160 ms after a day is picked.
        static let pickBeat = Duration.milliseconds(160)
    }

    var body: some View {
        SheetFrame(title: form.title, line: nil, done: form.save, canBeDone: form.canSave) {
            VStack(alignment: .leading, spacing: 0) {
                dateChip
                if isCalendarOpen { calendar }
                numbers.padding(.top, Metric.chipToCard)
                label("Where")
                SegmentSwitch(
                    segments: [("Outside", .outside), ("Treadmill", .treadmill)],
                    selection: $form.place
                )
                intervals.padding(.top, Metric.intervalsTop)
                pain
                rpe.padding(.top, Metric.rpeTop)
                label("Note")
                SessionNoteField(id: Field.note, text: $form.note, focus: $focus)
            }
            .padding(.bottom, Metric.bottomRoom)
        }
        .failureAlert("Could not keep the run", failure: $form.failure)
        // Each step of a scale (APEX README, Haptics), as Home's check-in.
        .sensoryFeedback(.selection, trigger: form.painDuring)
        .sensoryFeedback(.selection, trigger: form.painAfter)
        .sensoryFeedback(.selection, trigger: form.rpe)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Button("Previous", systemImage: "chevron.up") { step(by: -1) }
                    .disabled(Field.allCases.first == focus)
                Button("Next", systemImage: "chevron.down") { step(by: 1) }
                    .disabled(Field.allCases.last == focus)
                Spacer()
                Button("Done") { focus = nil }
            }
        }
        .task(id: picks) {
            // A sleep that throws was cancelled by a newer pick, which closes the calendar itself.
            guard picks > 0, (try? await Task.sleep(for: Metric.pickBeat)) != nil else { return }
            withAnimation(Tokens.Motion.smooth) { isCalendarOpen = false }
        }
    }

    private var dateChip: some View {
        Button {
            focus = nil
            withAnimation(Tokens.Motion.smooth) { isCalendarOpen.toggle() }
        } label: {
            Text(form.dayText)
                .font(Tokens.Typography.lead)
                .monospacedDigit()
                .foregroundStyle(isCalendarOpen ? Tokens.Color.accent : Tokens.Color.text)
                .padding(Metric.chip)
                .background(
                    isCalendarOpen ? Tokens.Color.accentTint : Tokens.Color.tagFill,
                    in: RoundedRectangle(cornerRadius: Metric.chipRadius)
                )
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .padding(.top, Metric.chipTop)
    }

    /// The system's calendar in the phone's zone, so its "today" is his today (`Day.midnight(in:)`).
    private var calendar: some View {
        DatePicker(
            "Date",
            selection: Binding {
                form.day.midnight(in: timeZone)
            } set: {
                form.day = Day($0, in: timeZone)
                picks += 1
            },
            in: ...form.latestDay.midnight(in: timeZone),
            displayedComponents: .date
        )
        .datePickerStyle(.graphical)
        .labelsHidden()
        .tint(Tokens.Color.accent)
        .padding(Metric.calendar)
        .background(Tokens.Color.tonalFill, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
        .padding(.top, Metric.chipToCard)
    }

    private var numbers: some View {
        RunNumbersCard(pace: form.pace) {
            typed(.distance, label: "Distance", value: form.distance, placeholder: "0.0", unit: form.distanceUnit)
                .background { hiddenField(.distance, text: $form.distance) }
        } time: {
            typed(.time, label: "Time", value: form.timeShown ?? form.time, placeholder: "0:00", unit: nil)
                .background { hiddenField(.time, text: $form.time) }
        }
    }

    private func typed(_ field: Field, label: String, value: String, placeholder: String, unit: String?) -> some View {
        RunNumberCell(
            label: label,
            value: value.isEmpty ? placeholder : value,
            unit: unit,
            isEmpty: value.isEmpty,
            isFocused: focus == field
        )
        .contentShape(.rect)
        .onTapGesture {
            isCalendarOpen = false
            focus = focus == field ? nil : field
        }
    }

    /// The field the keys type into, unseen: the half above it says what was typed, as the demo draws it (the time as
    /// a clock while its digits fill from the right).
    private func hiddenField(_ field: Field, text: Binding<String>) -> some View {
        TextField(field == .distance ? "Distance" : "Time", text: text)
            .keyboardType(field == .distance ? .decimalPad : .numberPad)
            .focused($focus, equals: field)
            .opacity(0)
            .allowsHitTesting(false)
    }

    private var intervals: some View {
        Toggle(isOn: $form.hasIntervals) {
            VStack(alignment: .leading, spacing: Metric.captionTop) {
                Text("Intervals")
                    .font(Tokens.Typography.lead.weight(.regular))
                    .foregroundStyle(Tokens.Color.text)
                Text("Pickups or repeats in this run")
                    .font(Tokens.Typography.helper.weight(.regular))
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
        }
        .tint(Tokens.Color.accent)
        .padding(Metric.intervals)
        .frame(minHeight: Metric.intervalsHeight)
        .background(Tokens.Color.tonalFill, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
    }

    @ViewBuilder private var pain: some View {
        label(form.painLabel, value: outOfTen(form.painDuring))
        PainScale(value: form.painDuring, lowEnd: "0 · none", highEnd: "10 · worst") { form.painDuring = $0 }
        // Grows open as the date moves before today and folds as it comes back (motion u5): 450 ms soft, fading in
        // after 160 ms; to close, fading over 160 ms, folding over 400 ms after 100.
        GrowsOpen(
            item: form.showsPainAfter ? true : nil,
            opening: Tokens.Motion.runOpen,
            closing: Tokens.Motion.runAfterFold.delay(Tokens.Motion.Duration.runAfterFoldDelay),
            fadeIn: Tokens.Motion.runFadeIn.delay(Tokens.Motion.Duration.runFadeInDelay),
            fadeOut: Tokens.Motion.runAfterFadeOut
        ) { _ in
            VStack(alignment: .leading, spacing: 0) {
                label("Pain after", value: outOfTen(form.painAfter))
                PainScale(value: form.painAfter, lowEnd: "0 · none", highEnd: "10 · worst") { form.painAfter = $0 }
            }
        }
    }

    private var rpe: some View {
        VStack(spacing: 0) {
            HStack(spacing: Metric.rpeGap) {
                Eyebrow(text: "RPE")
                    .frame(width: Metric.rpeLabel, alignment: .leading)
                RPESlider(
                    rating: form.rpe,
                    rate: { form.rpe = $0 },
                    rateUntouched: {
                        if form.rpe == nil { form.rpe = LiveWorkoutModel.ratings.lowerBound }
                    }
                )
                Text(form.rpe.map(String.init) ?? "")
                    .font(Tokens.Typography.recordValue)
                    .foregroundStyle(Tokens.Color.text)
                    .monospacedDigit()
                    .frame(width: Metric.rpeValue, alignment: .trailing)
            }
            .frame(minHeight: Tokens.Size.tapTarget)
            HStack {
                Text("6")
                Spacer()
                Text("8")
                Spacer()
                Text("10")
            }
            .font(Tokens.Typography.metricLabel)
            .foregroundStyle(Tokens.Color.textMuted)
            .padding(.leading, Metric.rpeStopsLeading)
            .padding(.trailing, Metric.rpeStopsTrailing)
        }
    }

    /// A field's label, with its value at the right where it has one.
    private func label(_ text: String, value: Text? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Eyebrow(text: text)
            Spacer(minLength: 0)
            if let value {
                value
                    .font(Tokens.Typography.recordValue)
                    .foregroundStyle(Tokens.Color.text)
                    .monospacedDigit()
            }
        }
        .padding(.horizontal, Metric.labelInset)
        .padding(.top, Metric.labelTop)
        .padding(.bottom, Metric.labelToControl)
    }

    /// A pain's value: "2 / 10", "– / 10" until the scale is touched.
    private func outOfTen(_ value: Int?) -> Text {
        let scale = Text("/ 10").font(Tokens.Typography.helper).foregroundStyle(Tokens.Color.textMuted)
        return Text("\(value.map(String.init) ?? "–") \(scale)")
    }

    private func step(by offset: Int) {
        let order = Field.allCases
        guard let focus, let index = order.firstIndex(of: focus), order.indices.contains(index + offset) else { return }
        self.focus = order[index + offset]
    }
}
