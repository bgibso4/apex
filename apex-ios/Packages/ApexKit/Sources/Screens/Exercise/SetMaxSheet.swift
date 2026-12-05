import ScreenModels
import SwiftUI

/// Set est. 1RM (exercise-decisions turn 54, e2a): a sheet only as tall as its field, ✕ and a blue ✓ greyed until
/// a weight is typed. One tonal box ringed in the accent: the lift's name over the number, typed on the decimal
/// pad with the keyboard up at once, and "lb" grey after it; under it, centred, what the sets say and how long his
/// number lasts. Start's ask (e4a) is the same sheet titled Start <program>, its heading and line over the box. A
/// write that fails is said over it, and it stays.
/// Design: `shots/exercise-t54-e2a.png` (a picture: no measures came with it; the number is `heroNumeral`, the
/// box's padding the card's).
struct SetMaxSheet: View {
    @Bindable var model: SetMaxModel
    @FocusState private var typing: Bool
    @Environment(\.takesFocusOnAppear) private var takesFocusOnAppear

    private enum Metric {
        static let nameToNumber: CGFloat = 2
        static let numberToUnit: CGFloat = 4
        static let boxToLine: CGFloat = 12
        static let headingToLine: CGFloat = 4
        static let boxVertical: CGFloat = 14
    }

    var body: some View {
        SheetFrame(title: model.title, line: nil, height: .content, done: model.save, canBeDone: model.canSave) {
            VStack(spacing: Metric.boxToLine) {
                // Start's ask (e4a): its heading and line over the box; Set est. 1RM's (e2a): the line under it.
                if let heading = model.heading {
                    VStack(spacing: Metric.headingToLine) {
                        Text(heading)
                            .font(Tokens.Typography.lead)
                            .foregroundStyle(Tokens.Color.text)
                        line
                    }
                    box
                } else {
                    box
                    line
                }
            }
            .keyboardForm($typing)
        }
        .onAppear { typing = takesFocusOnAppear }
        .failureAlert(model.failureTitle, failure: $model.failure)
    }

    private var line: some View {
        Text(model.line)
            .font(Tokens.Typography.helper)
            .foregroundStyle(Tokens.Color.textMuted)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var box: some View {
        VStack(spacing: Metric.nameToNumber) {
            Text(model.liftName.uppercased())
                .font(Tokens.Typography.eyebrow)
                .tracking(Tokens.Typography.eyebrowTracking)
                .foregroundStyle(Tokens.Color.accent)
            HStack(alignment: .firstTextBaseline, spacing: Metric.numberToUnit) {
                TextField("", text: $model.draft)
                    .keyboardType(.decimalPad)
                    .focused($typing)
                    .font(Tokens.Typography.heroNumeral)
                    .tracking(Tokens.Typography.heroNumeralTracking)
                    .foregroundStyle(Tokens.Color.text)
                    .fixedSize()
                    .accessibilityIdentifier("setMax.pounds")
                Text(model.unit)
                    .font(Tokens.Typography.meta)
                    .foregroundStyle(Tokens.Color.textMuted)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Metric.boxVertical)
        .editFieldLook(isFocused: true, focusFill: .accentTint)
        .keyboardClearField()
        .contentShape(Rectangle())
        .onTapGesture { typing = true }
    }
}
