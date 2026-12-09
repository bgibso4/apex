import Foundation
import Training

/// Settings and the pages pushed over it: the Backup page and a copy's page (Ben's pick B, 2026-12-08).
extension HomeModel {
    /// Home's gear: Settings.
    public func openSettings() {
        let settings = programs.settings(
            version: version,
            notifications: notifications,
            account: recoveryAccount,
            backups: backups
        )
        settings.accountChanged = { [weak self] in
            self?.recoveryChanged()
            self?.updateRecovery()
        }
        settings.bringOver.showReport = { [weak self] in self?.path.append(.bringOverReport($0)) }
        settings.showBackup = { [weak self] in self?.openBackup() }
        path.append(.settings(settings))
    }

    /// Settings' Backup row: the Backup page, whose rows push a copy's page. A restore that went through closes the
    /// copy's page, back on the Backup page, which reads again and says so.
    func openBackup() {
        guard let backups else { return }
        let programs = programs
        let backup = BackupModel(
            backups: backups,
            isWorkoutOpen: { programs.openWorkout != nil },
            now: programs.now,
            zone: programs.zone
        )
        backup.openCopy = { [weak self] in self?.path.append(.backupCopy($0)) }
        backup.closeCopy = { [weak self] copy in self?.path.removeAll { $0 == .backupCopy(copy) } }
        path.append(.backup(backup))
    }
}
