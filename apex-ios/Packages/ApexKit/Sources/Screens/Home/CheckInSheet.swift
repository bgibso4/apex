import ScreenModels
import SwiftUI

/// The check-in's sheet, as tall as its content and with no title row (the demo draws none): "Check-in · Workout
/// yesterday", the question, the workout it asks about, the value as the hero numeral ("–" dim until the scale is
/// touched) with "/ 10" beside it, the scale, Save in moss (an earned action, turn 20), at 35% and doing nothing until
/// a value is picked, and Not now. The handle, the dimmed screen and a swipe close it as Not now does. A Save that
/// fails is said over the sheet, which stays.
/// Design: home-decisions turn 21b (Locked); the Home demo's check-in sheet (design/export/app/home.dc.html), whose
/// measurements these are.
struct CheckInSheet: View {
    @Bindable var model: CheckInModel
    /// The card it was opened on: its own copy, so its words stay while it closes after a Save.
    let card: CheckInCard

    private enum Metric {
        /// The title `margin-top:6px`, the line under it 4, the numeral's row 14, its `gap:6px`.
        static let eyebrowToTitle: CGFloat = 6
        static let titleToLine: CGFloat = 4
        static let lineToValue: CGFloat = 14
        static let valueGap: CGFloat = 6
        /// Save `margin-top:16px`, Not now 6 under it.
        static let scaleToSave: CGFloat = 16
        static let saveToNotNow: CGFloat = 6
        /// Save's `opacity: 0.35` until a value is picked.
        static let unpicked = 0.35
    }

    var body: some View {
        SheetFrame(title: nil, line: nil, height: .content) {
            content(card)
        }
        .failureAlert(model.failureTitle, failure: $model.failure)
        // Each step of the scale (APEX README, Haptics: "check-in slider steps").
        .sensoryFeedback(.selection, trigger: model.pain)
    }

    private func content(_ card: CheckInCard) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Eyebrow(text: card.sheetEyebrow)
            Text(card.title)
                .font(Tokens.Typography.sheetHeading)
                .tracking(Tokens.Typography.sheetHeadingTracking)
                .foregroundStyle(Tokens.Color.text)
                .padding(.top, Metric.eyebrowToTitle)
            Text(card.sheetContext)
                .font(Tokens.Typography.value)
                .foregroundStyle(Tokens.Color.textSecondary)
                .padding(.top, Metric.titleToLine)
            HStack(alignment: .firstTextBaseline, spacing: Metric.valueGap) {
                Text(model.pain.map(String.init) ?? card.unpicked)
                    .font(Tokens.Typography.heroNumeral)
                    .tracking(Tokens.Typography.heroNumeralTracking)
                    .foregroundStyle(model.pain == nil ? Tokens.Color.textMuted : Tokens.Color.text)
                Text(card.outOf)
                    .font(Tokens.Typography.value)
                    .foregroundStyle(Tokens.Color.textMuted)
            }
            .padding(.top, Metric.lineToValue)
            PainScale(value: model.pain, lowEnd: card.lowEnd, highEnd: card.highEnd, pick: model.pick)
            Button(card.save, action: model.save)
                .buttonStyle(.earned)
                .opacity(model.canSave ? 1 : Metric.unpicked)
                .animation(Tokens.Motion.quick, value: model.canSave)
                .disabled(!model.canSave)
                .padding(.top, Metric.scaleToSave)
            Button(card.notNow, action: model.notNow)
                .buttonStyle(.secondary)
                .padding(.top, Metric.saveToNotNow)
        }
    }
}
