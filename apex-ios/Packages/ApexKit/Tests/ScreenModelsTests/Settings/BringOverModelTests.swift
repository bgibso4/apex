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
        let (model, shown) = Self.model(importer)

        model.bringOver(from: Self.file)

        #expect(importer.calls.withLock { $0 } == [Self.file.path + " America/Chicago"])
        #expect(shown.reports == [BringOverReport(Self.report)])
        #expect(model.failure == nil)
    }

    @Test func anImportRefusedShowsWhyAndNoReport() {
        let (model, shown) = Self.model(FakeImporter(result: .failure(Refused())))

        model.bringOver(from: Self.file)

        #expect(shown.reports.isEmpty)
        #expect(model.failure != nil)
    }

    /// A try that went through after one refused clears the refusal: the alert is of the last try.
    @Test func aTryThatGoesThroughAfterARefusalShowsNoFailure() {
        let importer = FakeImporter(result: .failure(Refused()))
        let (model, shown) = Self.model(importer)
        model.bringOver(from: Self.file)
        importer.result.withLock { $0 = .success(Self.report) }

        model.bringOver(from: Self.file)

        #expect(shown.reports == [BringOverReport(Self.report)])
        #expect(model.failure == nil)
    }

    /// Issue 234, as the lab showed it, in Settings' words: the exercises added, the capped workouts, and the run
    /// and the program left out, by name.
    @Test func theReportSaysWhatTheRealImportNeeded() throws {
        let carried = CarryOverReport(
            read: ["programs": 3, "sessions": 9, "set_logs": 40],
            written: CarryOver.Counts(runs: 1, workouts: 8, sets: 40, exercises: 3),
            leftOut: [
                .programNotHere(
                    CarryOverReport.LeftOutRun(
                        name: "Old Program",
                        firstDay: try #require(Day(iso: "2026-03-02")),
                        lastDay: try #require(Day(iso: "2026-04-10")),
                        sessions: 6)): 1,
                .neverStarted(name: "Never Run"): 1,
            ],
            daysThatDisagree: 0,
            capped: 2)
        let (model, shown) = Self.model(FakeImporter(result: .success(carried)))

        model.bringOver(from: Self.file)

        let report = try #require(shown.reports.first)
        #expect(report.read == "The old app held 3 programs · 9 sessions · 40 sets")
        #expect(report.figures.map { "\($0.label) \($0.value)" } == ["Workouts 8", "Sets 40", "Est. 1RMs 0", "Runs 0"])
        #expect(
            report.broughtOver == [
                "1 program", "3 exercises APEX did not have, now in your library",
                "2 workouts longer than two hours, ended at two hours",
            ])
        #expect(
            report.leftOut == [
                "Never Run, never started",
                "Old Program, Mar 2 – Apr 10, 2026, 6 sessions: a program APEX does not have",
            ])
    }

    private static let report = CarryOverReport(
        read: ["sessions": 2],
        written: CarryOver.Counts(runs: 1, workouts: 1),
        leftOut: [.neverDone: 1],
        daysThatDisagree: 0)

    private struct Refused: Error {}

    /// The reports the model asked to show.
    private final class Shown {
        var reports: [BringOverReport] = []
    }

    private static func model(_ importer: FakeImporter) -> (BringOverModel, Shown) {
        let model = BringOverModel(importer: importer, zone: { Self.zone })
        let shown = Shown()
        model.showReport = { shown.reports.append($0) }
        return (model, shown)
    }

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
