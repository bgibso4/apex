import ScreenModels
import SwiftUI

/// The Backup page, pushed from Settings' Backup row (Ben's pick B, 2026-12-08, B2 and B4; "Make a copy now" placed
/// as option 1): the status card, its footer, then every copy, each opening its own page. After a restore the card
/// says so, and Undo restore and Make a copy now split its foot. Undo asks Apple's dialog first.
/// Design: `docs/decisions/2026-12-08-backup-copy-button/page.html`, option 1; its words are the page's.
struct BackupScreen: View {
    @Bindable var model: BackupModel

    var body: some View {
        PushedPage(title: "Backup") {
            VStack(spacing: GroupMetric.groupGap) {
                VStack(alignment: .leading, spacing: 0) {
                    BackupStatusCard(model: model)
                    if !model.card.offersUndo {
                        Text(Self.keeping)
                            .groupFooter()
                    }
                }
                copies
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
        .task { await model.read() }
        .failureAlert(model.failureTitle, failure: $model.failure)
        .alert("Undo the restore?", isPresented: $model.asksUndo) {
            Button("Undo restore", role: .destructive) { Task { await model.undo() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(model.undoMessage)
        }
    }

    /// When copies are made and which are kept (`BackupSchedule`, `BackupKeeping`), in the mock's words.
    private static let keeping =
        "A copy is made after each workout and when you leave APEX after a change. APEX keeps the last 10, and one "
        + "a day for 30 days."

    @ViewBuilder private var copies: some View {
        switch model.copies {
        case .loaded(let rows) where !rows.isEmpty:
            SettingsGroup(label: "Copies") {
                ForEach(rows) { row in
                    Button {
                        model.open(row)
                    } label: {
                        SettingsRow(name: row.moment) {
                            HStack(spacing: Metric.valueToChevron) {
                                Text(row.size)
                                    .font(Tokens.Typography.lead.weight(.regular))
                                    .foregroundStyle(Tokens.Color.textSecondary)
                                RowChevron()
                                    .foregroundStyle(Tokens.Color.textDim)
                            }
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
        case .failed(let failure):
            SettingsGroup(label: "Copies", footer: failure.reason) {
                SettingsRow(name: "Could not read the copies") { EmptyView() }
            }
        case .loaded, nil:
            EmptyView()
        }
    }

    private enum Metric {
        /// A row's value and its chevron (`.rv`'s `gap:6px`).
        static let valueToChevron: CGFloat = 6
    }
}
