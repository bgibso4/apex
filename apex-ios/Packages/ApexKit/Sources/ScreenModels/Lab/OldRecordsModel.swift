#if DEBUG
    import Foundation
    import Observation
    import OSLog
    import Training

    /// The lab's Old records (segment 11): the old app's database file, picked in the system's file importer, is
    /// brought over into APEX Dev's database, which must be empty, and the report is shown. Segment 17 brings it to
    /// APEX.
    @Observable public final class OldRecordsModel {
        /// The file importer showing.
        public var isPicking = false
        /// The report of the last import that went through.
        public private(set) var lines: [String] = []
        /// An import that failed or was refused, for the alert.
        public var failure: StorageFailure?

        private let importer: any OldRecordsImport
        private let zone: () -> TimeZone
        private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

        /// Every moment comes over in `zone`, the phone's: the old app kept none.
        public init(importer: any OldRecordsImport, zone: @escaping () -> TimeZone) {
            self.importer = importer
            self.zone = zone
        }

        public func bringOver(from file: URL) {
            lines = []
            // A file picked in Files is reached only while its access is held.
            let reached = file.startAccessingSecurityScopedResource()
            defer { if reached { file.stopAccessingSecurityScopedResource() } }
            var report: CarryOverReport?
            failure = StorageFailure.writing("Old records", logger: logger) {
                report = try importer.bringOver(from: file, zone: zone())
            }
            lines = report?.lines ?? []
        }
    }
#endif
