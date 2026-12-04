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
/// WHOOP its not-connected Connect, and Export no last export, since none of them has happened.
/// Design: the Settings demo (design/export/app/settings.dc.html); the words are its own.
struct SettingsScreen: View {
    @Bindable var model: SettingsModel
    @Environment(\.scenePhase) private var scenePhase

    private enum Metric {
        /// The unit controls' width and segment height (`width:110px`, `height:28px`).
        static let unitsWidth: CGFloat = 110
        static let segmentHeight: CGFloat = 28
        /// The label's `margin-top:14px` and the page's `gap:8px`, between one group's foot and the next label.
        static let groupGap: CGFloat = 22
        /// Cardio focus's value and its chevron (`gap:6px`).
        static let menuGap: CGFloat = 6
    }

    var body: some View {
        PushedPage(title: "Settings") {
            Group {
                switch (model.units, model.switches) {
                case (.loaded(let units), .loaded):
                    VStack(spacing: Metric.groupGap) {
                        general(units)
                        notifications
                        connections
                        backup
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
        .failureAlert("Could not bring the old records over", failure: Bindable(model.bringOver).failure)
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
            segmentHeight: Metric.segmentHeight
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
            footer: "WHOOP brings recovery, sleep and strain. Apple Health gets your workouts and runs."
        ) {
            SettingsRow(name: "WHOOP") {
                Button("Connect") {}
                    .font(Tokens.Typography.lead)
                    .buttonStyle(.borderless)
                    .tint(Tokens.Color.accent)
                    .disabled(true)
            }
            SettingsRow(name: "Apple Health") { waitingSwitch }
        }
    }

    private var backup: some View {
        SettingsGroup(label: "Backup") {
            if model.offersBringOver { bringOver }
            SettingsRow(name: "Export backup") { waitingIcon("square.and.arrow.up") }
            SettingsRow(name: "Import backup", hint: "Replaces everything with the backup") {
                waitingIcon("square.and.arrow.down")
            }
        }
    }

    /// Bring over old records (Ben's pick 8, 2026-12-04), while APEX holds no record: the old app's Export Backup,
    /// picked in the system's file importer. What came over is pushed over Settings by Home, not tied to this row,
    /// which the import's own write takes away. No mock draws it; its words are the plan's, for Ben's eye.
    private var bringOver: some View {
        @Bindable var bringOver = model.bringOver
        return SettingsRow(name: "Bring over old records", hint: "From the old app's Export Backup") {
            Button {
                bringOver.isPicking = true
            } label: {
                Image(systemName: "square.and.arrow.down")
                    .font(Tokens.Typography.lead)
            }
            .buttonStyle(.borderless)
            .tint(Tokens.Color.accent)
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

    /// A row's blue icon whose action is not built: dimmed, taking no tap.
    private func waitingIcon(_ symbol: String) -> some View {
        Button {
        } label: {
            Image(systemName: symbol)
                .font(Tokens.Typography.lead)
        }
        .buttonStyle(.borderless)
        .tint(Tokens.Color.accent)
        .disabled(true)
    }
}
