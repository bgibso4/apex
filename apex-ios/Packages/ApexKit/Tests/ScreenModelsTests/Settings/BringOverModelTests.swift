import Core
import Foundation
import ScreenModels
import Synchronization
import Testing
import Training

/// Settings' Bring over old records (Ben's pick 8, 2026-12-04): a picked file is brought over in the phone's zone,
/// and the report is shown, or why nothing was. Moved from the lab's Old records.
struct BringOverModelTests {
    private static let file = URL(filePath: "/old/apex.db")
    private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt

    @Test func aPickedFileIsBroughtOverInTheZoneAndTheReportShown() {
        let importer = FakeImporter(result: .success(Self.report))
        let model = BringOverModel(importer: importer, zone: { Self.zone })

        model.bringOver(from: Self.file)

        #expect(importer.calls.withLock { $0 } == [Self.file.path + " America/Chicago"])
        #expect(model.report == BringOverReport(Self.report))
        #expect(model.failure == nil)
    }

    @Test func anImportRefusedShowsWhyAndNoReport() {
        let model = BringOverModel(importer: FakeImporter(result: .failure(Refused())), zone: { Self.zone })

        model.bringOver(from: Self.file)

        #expect(model.report == nil)
        #expect(model.failure != nil)
    }

    /// A second try that is refused takes the first report away: a report on screen is of the last try.
    @Test func aTryRefusedAfterOneThatWentThroughShowsNoReport() {
        let importer = FakeImporter(result: .success(Self.report))
        let model = BringOverModel(importer: importer, zone: { Self.zone })
        model.bringOver(from: Self.file)
        importer.result.withLock { $0 = .failure(Refused()) }

        model.bringOver(from: Self.file)

        #expect(model.report == nil)
        #expect(model.failure != nil)
    }

    private static let report = CarryOverReport(
        read: ["sessions": 2],
        written: CarryOver.Counts(runs: 1, workouts: 1),
        leftOut: [.neverDone: 1],
        daysThatDisagree: 0)

    private struct Refused: Error {}

    private final class FakeImporter: OldRecordsImport {
        let result: Mutex<Result<CarryOverReport, any Error>>
        let calls = Mutex<[String]>([])

        init(result: Result<CarryOverReport, any Error>) { self.result = Mutex(result) }

        func bringOver(from file: URL, zone: TimeZone) throws -> CarryOverReport {
            calls.withLock { $0.append(file.path + " " + zone.identifier) }
            return try result.withLock { $0 }.get()
        }

        func holdsRecords() throws -> Bool { false }
    }
}
