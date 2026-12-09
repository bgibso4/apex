import ScreenModels
import SwiftUI

/// Welcome back (Ben's pick B, 2026-12-08, B5 kept): on a fresh install, while APEX holds no record and a copy is in
/// iCloud Drive, a page of its own over the app before Home: the wordmark, "Welcome back", the newest copy in a card
/// with Restore and Start fresh under a hairline. Restore shows the system's spinner while the copy is fetched and
/// put back. Design: `docs/decisions/2026-12-08-backup-screens/page.html`, B5 (`padding-top:120px`, the title 22/700
/// with `margin:26px 0 6px`, the line 15 px with `margin:0 20px 26px`).
struct WelcomeBackScreen: View {
    @Bindable var model: WelcomeBackModel

    private enum Metric {
        /// The safe area's top to the wordmark: the page's `padding-top:120px` under its 54 pt status bar and the
        /// wordmark's own `padding-top:12px`, less the simulator's 8 pt taller status bar.
        static let top: CGFloat = 124
        static let wordmarkToTitle: CGFloat = 26
        static let titleToLine: CGFloat = 6
        static let lineSides: CGFloat = 20
        static let lineToCard: CGFloat = 26
        /// The hairline to the buttons, and under them (`padding-top:14px`, `.btns`'s `padding-bottom:16px`).
        static let footGap: CGFloat = 14
        static let footBottom: CGFloat = 16
        static let buttonGap: CGFloat = 10
    }

    var body: some View {
        VStack(spacing: 0) {
            Wordmark(place: .bar)
                .padding(.top, Metric.top)
            Text("Welcome back")
                .font(Tokens.Typography.backupTitle)
                .foregroundStyle(Tokens.Color.text)
                .padding(.top, Metric.wordmarkToTitle)
            Text("A copy of your training is in iCloud Drive.")
                .font(Tokens.Typography.lead.weight(.regular))
                .foregroundStyle(Tokens.Color.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Metric.lineSides)
                .padding(.top, Metric.titleToLine)
                .padding(.bottom, Metric.lineToCard)
            Card(padding: .cardRows) {
                VStack(spacing: 0) {
                    SettingsRow(name: model.moment, hint: model.detail) { EmptyView() }
                    Hairline()
                    HStack(spacing: Metric.buttonGap) {
                        Button {
                            Task { await model.restore() }
                        } label: {
                            WorkingLabel(title: "Restore", isWorking: model.isRestoring)
                        }
                        .buttonStyle(PrimaryButtonStyle(isCapsule: true))
                        Button("Start fresh") { model.startFresh() }
                            .buttonStyle(TonalButtonStyle(isCapsule: true, height: Tokens.Size.buttonPrimary))
                    }
                    .disabled(model.isRestoring)
                    .padding(.top, Metric.footGap)
                    .padding(.bottom, Metric.footBottom)
                }
            }
            Text("Older copies: Settings › Backup.")
                .groupFooter()
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Tokens.Spacing.screenPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { ScreenField() }
        .task { await model.read() }
        .failureAlert("Could not restore", failure: $model.failure)
    }
}
