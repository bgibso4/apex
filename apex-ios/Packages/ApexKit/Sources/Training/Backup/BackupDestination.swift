import Foundation

/// Where the copies are kept (issue 224): the backup's gateway. The engine (`Backups`) talks only to this; the one
/// place that knows the place is iCloud Drive is `ICloudDrive.swift`.
public protocol BackupDestination: Sendable {
    /// Moves the finished copy at `file` into place as `name`. A copy appears under its name whole or not at all.
    func save(_ file: URL, as name: String) throws
    /// Every copy there, in no order. A file not named as a copy is left out, and never removed.
    func copies() throws -> [BackupCopy]
    /// Puts `copy` at `file` on the phone, downloading it first if it is only in the cloud.
    func fetch(_ copy: BackupCopy, to file: URL) throws
    func remove(_ copy: BackupCopy) throws
}

/// Why a backup could not be made or put back, said as Ben would see it.
nonisolated enum BackupFailure: Error, Equatable, CustomStringConvertible {
    /// iCloud Drive is off for the app, or no one is signed in to iCloud.
    case iCloudUnavailable
    /// No room left on the phone for the copy.
    case full
    /// Undo restore with nothing kept aside.
    case nothingToUndo

    var description: String {
        switch self {
        case .iCloudUnavailable: "iCloud Drive is off, or no one is signed in to iCloud."
        case .full: "There is no room left on the phone for the copy."
        case .nothingToUndo: "No restore to undo: nothing was kept aside."
        }
    }
}
