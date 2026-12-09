import ScreenModels
import SwiftUI

/// One copy's page, pushed from the Backup page (Ben's pick B, 2026-12-08, B3): the phone against the copy in a
/// table, what differs bright, Restore this copy inside the card under a hairline, then Apple's dialog. While the
/// copy downloads and is checked, the table waits; while it is put back, the button shows the system's spinner.
/// Design: `docs/decisions/2026-12-08-backup-screens/page.html`, B3 (`.cmp`: `grid-template-columns:1fr 70px 70px`,
/// cells `padding:12px 0` under a hairline, the heads `padding:12px 0 2px`).
struct BackupCopyScreen: View {
    @Bindable var model: BackupCopyModel

    private enum Metric {
        /// Each of the two number columns (`70px`).
        static let column: CGFloat = 70
        static let cellPadding: CGFloat = 12
        /// Under a head (`padding:12px 0 2px`).
        static let headBottom: CGFloat = 2
        /// The table's last line to the hairline, and the hairline to the button (`.btns`'s `padding-top:14px`, its
        /// `padding-bottom:16px` under it).
        static let footGap: CGFloat = 14
        static let footBottom: CGFloat = 16
        /// The button's words to its ends (`.btn`'s `padding:0 22px`).
        static let buttonSides: CGFloat = 22
    }

    var body: some View {
        PushedPage(title: model.title) {
            VStack(alignment: .leading, spacing: 0) {
                Card(padding: .cardRows) {
                    VStack(spacing: 0) {
                        table
                        Hairline()
                        Button {
                            model.askRestore()
                        } label: {
                            WorkingLabel(title: "Restore this copy", isWorking: model.isRestoring)
                                .padding(.horizontal, Metric.buttonSides)
                        }
                        .buttonStyle(TonalButtonStyle(isCapsule: true))
                        // As wide as its words, centred, as B3 draws it.
                        .fixedSize()
                        .disabled(model.isRestoring || !model.canRestore)
                        .padding(.top, Metric.footGap)
                        .padding(.bottom, Metric.footBottom)
                    }
                }
                Text(Self.footer)
                    .groupFooter()
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
        .task { await model.read() }
        .failureAlert("Could not restore", failure: $model.failure)
        .alert(model.restoreQuestion, isPresented: $model.asksRestore) {
            Button("Restore", role: .destructive) { Task { await model.restore() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(Self.question)
        }
    }

    private static let footer =
        "Everything on the phone is replaced by the copy, never merged. What the phone holds now is kept aside, so "
        + "the restore can be undone."
    private static let question =
        "Everything in APEX is replaced by this copy. What is here now is kept aside, so you can undo this on the "
        + "Backup page."

    @ViewBuilder private var table: some View {
        switch model.lines {
        case .loaded(let lines):
            Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                GridRow {
                    Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                    head("Phone")
                    head("Copy")
                }
                ForEach(lines) { line in
                    Hairline().gridCellColumns(3)
                    GridRow {
                        Text(line.name)
                            .font(Tokens.Typography.lead.weight(.regular))
                            .foregroundStyle(Tokens.Color.text)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        number(line.phone, isBright: line.differs)
                        number(line.copy, isBright: false)
                    }
                    .padding(.vertical, Metric.cellPadding)
                }
            }
        case .failed(let failure):
            SettingsRow(name: "Could not read the copy", hint: failure.reason) { EmptyView() }
        case nil:
            ProgressView()
                .controlSize(.small)
                .frame(maxWidth: .infinity, minHeight: Tokens.Size.tapTarget)
                .padding(.vertical, Metric.cellPadding)
        }
    }

    private func head(_ text: String) -> some View {
        Eyebrow(text: text)
            .frame(width: Metric.column, alignment: .trailing)
            .padding(.top, Metric.cellPadding)
            .padding(.bottom, Metric.headBottom)
    }

    /// What differs is the phone's, a weight heavier (B3's `.diff`); the rest regular.
    private func number(_ text: String, isBright: Bool) -> some View {
        Text(text)
            .font(isBright ? Tokens.Typography.lead : Tokens.Typography.lead.weight(.regular))
            .foregroundStyle(Tokens.Color.text)
            .monospacedDigit()
            .frame(width: Metric.column, alignment: .trailing)
    }
}
