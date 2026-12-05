import ScreenModels
import SwiftUI
import TestSupport

/// A session's preview: the day as the title, the session's card, then the session laid out. Read only, with no
/// button: nothing starts from here. Pushed from a session's row in a program's Weeks.
/// Design: calendar-decisions turn 8a; APEX README, Week circles ("back, the date as the title, the day's card,
/// then warm-up, exercises and post-workout as the Workout tab lists them; read-only, no Start").
struct SessionPreviewScreen: View {
    let preview: SessionPreview

    var body: some View {
        PushedPage(title: preview.title) {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
                Card {
                    CardHeading(
                        eyebrow: preview.card.eyebrow, title: preview.card.title, line: preview.card.line, size: .day)
                }
                switch preview.plan {
                case .loaded(let plan): SessionPlanView(plan: plan)
                case .failed(let failure): StorageFailedView(failure: failure)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
    }
}

#Preview("session.preview") {
    RootScreen(model: DesignedState.sessionPreview.appModel())
}
