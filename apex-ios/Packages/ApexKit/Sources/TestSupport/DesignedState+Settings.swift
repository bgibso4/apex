import Core
import ScreenModels
import Store

/// iOS allowing APEX to notify, as the Settings demo draws its switches on.
private struct AllowedNotifications: Notifications {
    func permission() async -> NotificationPermission { .allowed }
    func ask() async -> NotificationPermission { .allowed }
    func replace(_ kind: Notice.Kind, with notice: Notice?) async -> Bool { true }
}

// Settings' designed states: the Settings demo as it opens (lb, mi), and with "kg" and "km" tapped.
extension DesignedState {
    @MainActor func settings() -> AppModel {
        // Home as its demo opens, the gear tapped. The version is the demo's sample, so the picture does not change
        // with the build's.
        let programs = ProgramsModel.samples(run: .pillars, today: .mockToday) { store in
            if self == .settingsKilograms {
                try store.setWeightUnit(.kilograms)
                try store.setDistanceUnit(.kilometers)
            }
        }
        let home = HomeModel(programs: programs)
        home.version = "1.0 (42)"
        // Notifications allowed, as the demo draws Rest timer and Pain check-in on; set now, since the picture is
        // drawn before Settings' first read of it could answer.
        home.notifications = AllowedNotifications()
        home.openSettings()
        if case .settings(let settings) = home.path.last { settings.permission = .allowed }
        return AppModel(home: home)
    }
}
