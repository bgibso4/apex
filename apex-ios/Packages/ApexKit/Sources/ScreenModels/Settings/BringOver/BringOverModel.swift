import Foundation
import OSLog
import Observation
import Training

/// Settings' Bring over old records (Ben's pick 8, 2026-12-04; plan import-in-the-real-app, PR 2): the old app's
/// Export Backup, picked in the system's file importer, is brought over into APEX while it holds no record, and the
/// report is shown. The store refuses a database that holds one, so a second import can never write over his data.
@Observable public final class BringOverModel {
    /// The file importer showing.
    public var isPicking = false
    /// An import that failed or was refused, for the alert.
    public var failure: StorageFailure?

    /// Shows what an import that went through brought over and left out: Home pushes it over Settings. Not tied
    /// to the row, which the import's own write has already taken away by then.
    package var showReport: (BringOverReport) -> Void = { _ in }

    private let importer: any OldRecordsImport
    private let zone: () -> TimeZone
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    /// Every moment comes over in `zone`, the phone's: the old app kept none.
    public init(importer: any OldRecordsImport, zone: @escaping () -> TimeZone) {
        self.importer = importer
        self.zone = zone
    }

    public func bringOver(from file: URL) {
        // A file picked in Files is reached only while its access is held.
        let reached = file.startAccessingSecurityScopedResource()
        defer { if reached { file.stopAccessingSecurityScopedResource() } }
        var carried: CarryOverReport?
        failure = StorageFailure.writing("Could not bring the old records over", logger: logger) {
            carried = try importer.bringOver(from: file, zone: zone())
        }
        guard let carried else { return }
        let made = carried.written
        logger.info(
            "Old records brought over: \(made.workouts) workouts, \(made.sets) sets, \(made.loggedRuns) runs")
        showReport(BringOverReport(carried))
    }
}
