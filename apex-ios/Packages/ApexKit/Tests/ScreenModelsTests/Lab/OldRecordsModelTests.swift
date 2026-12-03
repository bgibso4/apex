#if DEBUG
    import Core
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

        /// Issue 234: what the fixes added to the report shows as it is written: the exercises added, the capped
        /// workouts, and the run and the program left out, by name.
        @Test func theReportShowsWhatTheRealImportNeeded() throws {
            let report = CarryOverReport(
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
            let model = OldRecordsModel(importer: FakeImporter(result: .success(report)), zone: { Self.zone })

            model.bringOver(from: Self.file)

            #expect(
                model.lines == [
                    "Read 3 programs · 9 sessions · 40 sets",
                    "Wrote 1 runs · 8 workouts · 40 sets · 0 est. 1RMs · 3 exercises added",
                    "0 RPEs · 0 protocols · 0 notes · 0 progressions",
                    "2 workouts capped at two hours",
                    "Left out Never Run · never started (not brought over)",
                    "Left out a run of Old Program · Mar 2 – Apr 10, 2026 · 6 sessions (a program this build does not have)",
                ])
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
