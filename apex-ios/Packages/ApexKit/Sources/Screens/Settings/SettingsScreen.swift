import Core
import ScreenModels
import SwiftUI

/// Settings, pushed from Home's gear: one page, the controls in the rows, grouped cards with iOS footers
/// (settings-decisions 1a, 2b, 3a; README "Settings"). Weight and Distance work: each is stored as it is picked and
/// switches the whole app. Rest timer and Pain check-in are live switches: Rest timer asks Apple's permission the
/// first time it is switched on, and a declined answer shows a line under the group linking to iOS Settings (Ben,
/// 2026-12-03; the words are not designed, NEEDS BEN). The other rows are drawn as the demo draws them and wait on
/// work not built yet
/// (`docs/areas/settings.md`): each is disabled, so iOS dims its control and it takes no tap; a switch shows off,
/// since none of them has happened. Data's Backup row opens the Backup page (Ben's pick B, 2026-12-08).
/// Design: the Settings demo (design/export/app/settings.dc.html); the words are its own.
struct SettingsScreen: View {
    @Bindable var model: SettingsModel
    /// Backup's Bring over old records: its file importer and its failure.
    @Bindable private var bringOver: BringOverModel
    @Environment(\.scenePhase) private var scenePhase

    init(model: SettingsModel) {
        self.model = model
        bringOver = model.bringOver
    }

    private enum Metric {
        /// The unit controls' width (`width:110px`); their segments are `size.segment-compact` (`height:28px`).
        static let unitsWidth: CGFloat = 110
        /// Cardio focus's value and its chevron (`gap:6px`).
        static let menuGap: CGFloat = 6
    }

    var body: some View {
        PushedPage(title: "Settings") {
            Group {
                switch (model.units, model.switches) {
                case (.loaded(let units), .loaded):
                    VStack(spacing: GroupMetric.groupGap) {
                        general(units)
                        notifications
                        connections
                        data
                        about
                    }
                case (.failed(let failure), _), (_, .failed(let failure)):
                    StorageFailedView(failure: failure)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
        .failureAlert(model.failureTitle, failure: $model.failure)
        // On the page, not the row: the row goes the moment anything is recorded.
        .failureAlert("Could not bring the old records over", failure: $bringOver.failure)
        // Read again each time it shows, and when the app comes back from iOS Settings.
        .task { await model.appear() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await model.appear() } }
        }
    }

    private func general(_ units: Units) -> some View {
        SettingsGroup(
            label: "General",
            footer: "Weight and distance each change everywhere in the app. Cardio focus sets the fourth tab; "
                + "Running for now."
        ) {
            SettingsRow(name: "Weight") {
                unitSwitch(WeightUnit.allCases, chosen: units.weight, pick: { model.setWeight($0) })
            }
            // The stored unit, for the journey that picks it.
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("settings.weight.\(units.weight.rawValue)")
            SettingsRow(name: "Distance") {
                unitSwitch(DistanceUnit.allCases, chosen: units.distance, pick: { model.setDistance($0) })
            }
            SettingsRow(name: "Cardio focus") {
                // The system pull-down, its one kind ticked (3a). Nothing reads it yet, so nothing is stored.
                Menu {
                    Button("Running", systemImage: "checkmark") {}
                } label: {
                    HStack(spacing: Metric.menuGap) {
                        Text("Running")
                            .font(Tokens.Typography.lead.weight(.regular))
                            .foregroundStyle(Tokens.Color.textSecondary)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(Tokens.Typography.helper)
                            .foregroundStyle(Tokens.Color.textMuted)
                    }
                }
            }
        }
    }

    private func unitSwitch<Unit: RawRepresentable & Hashable>(
        _ units: [Unit], chosen: Unit, pick: @escaping @MainActor @Sendable (Unit) -> Void
    ) -> some View where Unit.RawValue == String {
        SegmentSwitch(
            segments: units.map { ($0.rawValue, $0) },
            selection: Binding(get: { chosen }, set: pick),
            segmentHeight: Tokens.Size.segmentCompact
        )
        .frame(width: Metric.unitsWidth)
    }

    private var notifications: some View {
        SettingsGroup(
            label: "Notifications",
            footer: "Rest timer: when a rest ends with APEX closed. Pain check-in: the morning after a run.",
            notice: model.isDeclined ? Self.declined : nil
        ) {
            SettingsRow(name: "Rest timer") {
                liveSwitch(isOn: model.restTimer) { isOn in Task { await model.setRestTimer(isOn) } }
            }
            SettingsRow(name: "Pain check-in") {
                liveSwitch(isOn: model.painCheckIn) { isOn in Task { await model.setPainCheckIn(isOn) } }
            }
        }
    }

    /// iOS declined: the way back is iOS Settings, which only it can change. The words are not in the demo.
    private static var declined: AttributedString {
        var link = AttributedString("Allow them in iOS Settings.")
        link.link = URL(string: UIApplication.openNotificationSettingsURLString)
        return AttributedString("Notifications are off for APEX. ") + link
    }

    /// A switch that shows the model's answer: a flip it does not take (declined) springs back.
    private func liveSwitch(isOn: Bool, set: @escaping @Sendable (Bool) -> Void) -> some View {
        Toggle("", isOn: Binding(get: { isOn }, set: set))
            .labelsHidden()
            .tint(Tokens.Color.accent)
    }

    private var connections: some View {
        SettingsGroup(
            label: "Connections",
            footer: "WHOOP brings recovery, sleep and strain. Apple Health gets your workouts and runs.",
            notice: model.connection?.line.map { AttributedString($0) }
        ) {
            if let connection = model.connection {
                ConnectionRow(model: connection)
            } else {
                ConnectionRow.waiting("WHOOP")
            }
            SettingsRow(name: "Apple Health") { waitingSwitch }
        }
    }

    /// Data (Ben's pick B, 2026-12-08, B1): one Backup row with the last copy's time, or "Failed" with a dot,
    /// opening the Backup page; and while APEX is empty, Bring over old records. With no backup (a UI test) and a
    /// record, the group is left out.
    @ViewBuilder private var data: some View {
        if model.backupRow != nil || model.offersBringOver {
            SettingsGroup(
                label: "Data", footer: model.backupRow == nil ? nil : "Copies in iCloud Drive, made by themselves."
            ) {
                if model.offersBringOver { bringOverRow }
                if let row = model.backupRow { backupRow(row) }
            }
        }
    }

    private func backupRow(_ row: BackupRow) -> some View {
        Button {
            model.openBackup()
        } label: {
            SettingsRow(name: "Backup") {
                HStack(spacing: Metric.menuGap) {
                    if row.hasFailed { FailureDot() }
                    Text(row.value)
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

    /// Bring over old records (Ben's pick 8, 2026-12-04), while APEX holds no record: the old app's Export Backup,
    /// picked in the system's file importer. What came over is pushed over Settings by Home, not tied to this row,
    /// which the import's own write takes away. No mock draws it; its words are the plan's, for Ben's eye.
    private var bringOverRow: some View {
        SettingsRow(name: "Bring over old records", hint: "From the old app's Export Backup") {
            rowIcon("square.and.arrow.down") { bringOver.isPicking = true }
        }
        .fileImporter(isPresented: $bringOver.isPicking, allowedContentTypes: [.data]) { result in
            if case .success(let file) = result { bringOver.bringOver(from: file) }
        }
    }

    private var about: some View {
        // The mock's Privacy policy row is hidden until its page has an address (Ben, 2026-12-03: "Hide it until you
        // give an address for the privacy policy").
        SettingsGroup(label: "About") {
            SettingsRow(name: "Version") {
                Text(model.version)
                    .font(Tokens.Typography.lead.weight(.regular))
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
        }
    }

    /// A switch whose setting is not built: off, dimmed, taking no tap.
    private var waitingSwitch: some View {
        Toggle("", isOn: .constant(false))
            .labelsHidden()
            .tint(Tokens.Color.accent)
            .disabled(true)
    }

    /// A row's blue icon, its tap the row's action.
    private func rowIcon(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(Tokens.Typography.lead)
        }
        .buttonStyle(.borderless)
        .tint(Tokens.Color.accent)
    }
}
