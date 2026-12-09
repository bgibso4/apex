import Core
import Foundation
import ScreenModels
import Training

// The Backup screens' designed states (Ben's pick B, 2026-12-08; "Make a copy now" placed as option 1), drawn beside
// the pictures he picked from: the Backup page, after a restore, one copy's page, and Welcome back. Every copy,
// time and figure is made up, on the Thursday the mocks are drawn on.
extension DesignedState {
    /// 10:00 PM on the mocks' Thursday, in GMT, the samples' zone: the copies are "Today, 7:42 PM" and earlier.
    static let backupNow = Date(timeIntervalSince1970: 1_787_263_200)  // 2026-08-20T22:00:00Z

    @MainActor func backup() -> AppModel {
        let backups = Self.standInBackups(restored: self == .backupRestored)
        if self == .backupWelcome {
            // A fresh install: no program, no record, Home under the page.
            let app = AppModel(
                home: HomeModel(programs: .samples(today: .mockToday, now: Self.backupNow)))
            app.backups = backups
            app.welcomeBack(with: Self.copies[0], from: backups).show(Self.held)
            return app
        }
        let home = HomeModel(programs: .samples(run: .pillars, today: .mockToday, now: Self.backupNow))
        home.backups = backups
        home.openSettings()
        guard case .settings(let settings) = home.path.last else { fatalError("Settings did not open") }
        settings.openBackup()
        guard case .backup(let page) = home.path.last else { fatalError("The Backup page did not open") }
        page.show(Self.copies)
        if self == .backupCopy {
            guard case .loaded(let rows) = page.copies, let row = rows.last else { fatalError("No copies to open") }
            page.open(row)
            guard case .backupCopy(let copy) = home.path.last else { fatalError("The copy did not open") }
            copy.show(phone: Self.phone, copy: Self.held)
        }
        return AppModel(home: home)
    }

    /// The pictures' copies, newest first: tonight's, this morning's, last night's and Sunday's.
    private static let copies: [BackupCopy] = [
        copy(minutesAgo: 138, bytes: 2_100_000),  // Today, 7:42 PM
        copy(minutesAgo: 955, bytes: 2_100_000),  // Today, 6:05 AM
        copy(minutesAgo: 1_670, bytes: 2_000_000),  // Yesterday, 6:10 PM
        copy(minutesAgo: 5_909, bytes: 2_000_000),  // Sun, Aug 16, 7:31 PM
    ]

    /// What the phone holds: two workouts and a run more than the oldest copy.
    private static let phone = BackupContents(
        workouts: 50, runs: 12, programs: 2, latestWorkout: .fixture("2026-08-20"))
    /// What every copy holds.
    private static let held = BackupContents(
        workouts: 48, runs: 11, programs: 2, latestWorkout: .fixture("2026-08-16"))

    /// The stand-in: the last copy tonight; after a restore, Sunday's copy put back at 9:38 PM.
    static func standInBackups(restored: Bool = false) -> StandInBackups {
        let restore = BackupStatus.Restore(
            copyMadeAt: copies[3].madeAt, restoredAt: backupNow.addingTimeInterval(-22 * 60))
        return StandInBackups(
            status: BackupStatus(lastCopy: copies[0].madeAt, lastRestore: restored ? restore : nil),
            canUndoRestore: restored,
            copies: copies,
            phone: phone,
            held: Dictionary(uniqueKeysWithValues: copies.map { ($0.name, held) }))
    }

    private static func copy(minutesAgo: Double, bytes: Int) -> BackupCopy {
        let moment = backupNow.addingTimeInterval(-minutesAgo * 60)
        guard let copy = BackupCopy(name: BackupCopy.name(at: moment), bytes: bytes) else {
            fatalError("A sample copy's name did not read back")
        }
        return copy
    }
}
