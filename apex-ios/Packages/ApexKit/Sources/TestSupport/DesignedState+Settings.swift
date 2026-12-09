import Core
import ScreenModels
import Store
import Training

/// iOS allowing APEX to notify, as the Settings demo draws its switches on.
private struct AllowedNotifications: Notifications {
    func permission() async -> NotificationPermission { .allowed }
    func ask() async -> NotificationPermission { .allowed }
    func replace(_ kind: Notice.Kind, with notice: Notice?) async -> Bool { true }
}

// Settings' designed states: the Settings demo as it opens (lb, mi), and with "kg" and "km" tapped; APEX holding no
// record, with Bring over old records; and what it brought over.
extension DesignedState {
    @MainActor func settings() -> AppModel {
        // Home as its demo opens, the gear tapped; with no program and no record for Bring over old records. The
        // version is the demo's sample, so the picture does not change with the build's.
        let programs = ProgramsModel.samples(
            run: self == .settingsEmpty ? nil : .pillars, today: .mockToday, now: Self.backupNow
        ) { store in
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
        // WHOOP connected, as the demo opens (`whoop: 'on'`): a stand-in that reaches nothing.
        home.recoveryAccount = StandInAccount(.connected)
        // Data's Backup row with the last copy tonight (pick B1): a stand-in that reaches nothing.
        home.backups = Self.standInBackups()
        home.openSettings()
        if case .settings(let settings) = home.path.last { settings.permission = .allowed }
        if self == .settingsBringOverReport { home.path.append(.bringOverReport(Self.broughtOver)) }
        return AppModel(home: home)
    }

    /// A made-up import of a few months of training, with most kinds of line it can say: not Ben's records.
    private static let broughtOver = BringOverReport(
        CarryOverReport(
            read: ["programs": 3, "sessions": 64, "set_logs": 1_310],
            written: CarryOver.Counts(
                runs: 2,
                workouts: 58,
                sets: 1_204,
                ratings: 410,
                protocols: 96,
                notes: 12,
                answers: 9,
                estimatedMaxes: 6,
                exercises: 2,
                loggedRuns: 26,
                links: 4,
                addedToWorkouts: 3),
            leftOut: [
                .neverStarted(name: "Sample Strength"): 1,
                .neverDone: 4,
                .notDone: 37,
                .doneTwice: 1,
                .noHome("weekly_checkins"): 8,
            ],
            daysThatDisagree: 0,
            capped: 2))
}
