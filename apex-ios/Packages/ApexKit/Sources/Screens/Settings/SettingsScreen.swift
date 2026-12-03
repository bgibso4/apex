import Core
import ScreenModels
import SwiftUI

/// Settings, pushed from Home's gear: one page, the controls in the rows, grouped cards with iOS footers
/// (settings-decisions 1a, 2b, 3a; README "Settings"). Weight and Distance work: each is stored as it is picked and
/// switches the whole app. The other rows are drawn as the demo draws them and wait on work not built yet
/// (`docs/areas/settings.md`): each is disabled, so iOS dims its control and it takes no tap; a switch shows off,
/// WHOOP its not-connected Connect, and Export no last export, since none of them has happened.
/// Design: the Settings demo (design/export/app/settings.dc.html); the words are its own.
struct SettingsScreen: View {
    @Bindable var model: SettingsModel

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
                switch model.units {
                case .loaded(let units):
                    VStack(spacing: Metric.groupGap) {
                        general(units)
                        notifications
                        connections
                        backup
                        about
                    }
                case .failed(let failure):
                    StorageFailedView(failure: failure)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
        .failureAlert(model.failureTitle, failure: $model.failure)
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
            footer: "Rest timer: when a rest ends with APEX closed. Pain check-in: the morning after a run."
        ) {
            SettingsRow(name: "Rest timer") { waitingSwitch }
            SettingsRow(name: "Pain check-in") { waitingSwitch }
        }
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
            SettingsRow(name: "Export backup") { waitingIcon("square.and.arrow.up") }
            SettingsRow(name: "Import backup", hint: "Replaces everything with the backup") {
                waitingIcon("square.and.arrow.down")
            }
        }
    }

    private var about: some View {
        SettingsGroup(label: "About") {
            SettingsRow(name: "Privacy policy") {
                Image(systemName: "chevron.right")
                    .font(Tokens.Typography.lead)
                    .foregroundStyle(Tokens.Color.textDim)
            }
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
