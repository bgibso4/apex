import ScreenModels
import SwiftUI

/// The Backup page's status card (Ben's pick B; button placement option 1, 2026-12-08): its heading, the big line,
/// the grey one (or the last failure in its place, brighter with a dot), then under a hairline Make a copy now across
/// the card, or after a restore Undo restore and Make a copy now as an equal pair. A button at work shows the
/// system's spinner. Design: `docs/decisions/2026-12-08-backup-copy-button/page.html`, option 1 (`.home-c` with
/// `.sh`, `.big`, `.muted` at 13 px, `.btns` under `border-top` with `margin-top:14px; padding:14px 0 0`).
struct BackupStatusCard: View {
    let model: BackupModel

    private enum Metric {
        /// The card's padding all round (`.home-c`'s `padding:16px`).
        static let padding: CGFloat = 16
        /// Under the heading (`margin:0 0 4px`), and over the grey line (`margin:4px 0 0`).
        static let lineGap: CGFloat = 4
        /// The grey line to the hairline, and the hairline to the buttons.
        static let footGap: CGFloat = 14
        /// Between the pair (`.btns`'s `gap:10px`).
        static let buttonGap: CGFloat = 10
        /// The dot and the failure's words (`.ft.warn`'s `gap:6px`).
        static let dotGap: CGFloat = 6
    }

    var body: some View {
        let card = model.card
        Card(padding: .card(top: Metric.padding, bottom: Metric.padding, sides: Metric.padding)) {
            VStack(alignment: .leading, spacing: 0) {
                Eyebrow(text: card.heading)
                    .padding(.bottom, Metric.lineGap)
                Text(card.title)
                    .font(Tokens.Typography.backupTitle)
                    .tracking(Tokens.Typography.backupTitleTracking)
                    .foregroundStyle(Tokens.Color.text)
                line(card)
                    .padding(.top, Metric.lineGap)
                Hairline()
                    .padding(.vertical, Metric.footGap)
                HStack(spacing: Metric.buttonGap) {
                    if card.offersUndo {
                        button("Undo restore", isWorking: model.work == .undoing) { model.askUndo() }
                    }
                    button(card.copyButton, isWorking: model.work == .copying) {
                        Task { await model.copyNow() }
                    }
                }
            }
        }
    }

    private func line(_ card: BackupModel.Card) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Metric.dotGap) {
            if card.isFailure {
                FailureDot()
                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] }
            }
            Text(card.line)
                .font(Tokens.Typography.meta.weight(.regular))
                .foregroundStyle(card.isFailure ? Tokens.Color.textSoft : Tokens.Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func button(_ title: String, isWorking: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            WorkingLabel(title: title, isWorking: isWorking)
                .lineLimit(1)
        }
        .buttonStyle(TonalButtonStyle(isCapsule: true))
        .disabled(model.work != nil)
    }
}
