#if DEBUG
    import Foundation
    import ScreenModels
    import Synchronization
    import Testing
    import Training

    /// The lab's Old records: a picked file is brought over in the phone's zone, and the report is shown, or why
    /// nothing was.
    struct OldRecordsModelTests {
        private static let file = URL(filePath: "/old/apex.db")
        private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt

        @Test func aPickedFileIsBroughtOverInTheZoneAndTheReportShown() {
            let importer = FakeImporter(result: .success(Self.report))
            let model = OldRecordsModel(importer: importer, zone: { Self.zone })

            model.bringOver(from: Self.file)

            #expect(importer.calls.withLock { $0 } == [Self.file.path + " America/Chicago"])
            #expect(model.lines == Self.report.lines)
            #expect(model.failure == nil)
        }

        @Test func anImportRefusedShowsWhyAndNoReport() {
            let model = OldRecordsModel(
                importer: FakeImporter(result: .failure(Refused())), zone: { Self.zone })

            model.bringOver(from: Self.file)

            #expect(model.lines.isEmpty)
            #expect(model.failure != nil)
        }

        private static let report = CarryOverReport(
            read: ["sessions": 2],
            written: CarryOver.Counts(runs: 1, workouts: 1),
            leftOut: [.neverDone: 1],
            daysThatDisagree: 0)

        private struct Refused: Error {}

        private final class FakeImporter: OldRecordsImport {
            let result: Result<CarryOverReport, any Error>
            let calls = Mutex<[String]>([])

            init(result: Result<CarryOverReport, any Error>) { self.result = result }

            func bringOver(from file: URL, zone: TimeZone) throws -> CarryOverReport {
                calls.withLock { $0.append(file.path + " " + zone.identifier) }
                return try result.get()
            }
        }
    }
#endif
