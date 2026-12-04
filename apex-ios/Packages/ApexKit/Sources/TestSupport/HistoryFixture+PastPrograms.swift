import Core
import Foundation
import ScreenModels
import Store
import Training

extension HistoryFixture {
    /// Past programs' sample (fix1's mock, `docs/decisions/2026-12-04-past-programs/img/h-b-list.jpg`), none of it
    /// anyone's real training: Functional Athlete through 2025's autumn, Pillars from Mar 1 to May 16, Pillars
    /// Hypertrophy from Jun 7 ended early on Jul 2, each with a few sessions missed, before History's own sample.
    static let pastRuns = [
        PastRun("functional-athlete", "2025-10-05", "2025-12-20", missed: "2025-11-03", "2025-12-08"),
        PastRun("pillars", "2026-03-01", "2026-05-16", missed: "2026-03-17", "2026-04-08", "2026-05-11"),
        PastRun("pillars-hypertrophy", "2026-06-07", "2026-07-02", missed: "2026-06-16", "2026-06-24"),
    ]

    /// One of `pastRuns`: its program, its first and last days, and the days it missed.
    struct PastRun {
        let id: Program.ID
        let first: Day
        let end: Day
        let missed: Set<Day>

        init(_ id: Program.ID, _ first: String, _ end: String, missed: String...) {
            self.id = id
            self.first = .fixture(first)
            self.end = .fixture(end)
            self.missed = Set(missed.map(Day.fixture))
        }
    }

    /// The programs the sample runs: History's, with Ben's two built-in ones it lacks.
    static let pastPrograms =
        Program.samplesForHistory
        + Program.builtIn.filter { ["functional-athlete", "pillars-hypertrophy"].contains($0.id) }

    /// Writes `pastRuns`, each ended on its last day, into `store`.
    static func writePastRuns(into store: Store) throws {
        var writer = Writer(store: store, forSummary: false)
        for run in pastRuns {
            try writer.run(of: run.id, in: pastPrograms, from: run.first, through: run.end, missed: run.missed)
            try store.endRun(on: run.end)
        }
    }
}

extension DesignedState {
    /// A state drawn from Past programs' sample (`pastPrograms()`).
    var isPastPrograms: Bool {
        [.progressPastPrograms, .progressPastProgramsEmpty, .pastProgramsList].contains(self)
    }

    /// Past programs (issue 285; fix1's mocks, `docs/decisions/2026-12-04-past-programs/`): the Progress tab on Mon,
    /// Oct 19, the day after History's Pillars ended on its last day, over `HistoryFixture.pastRuns` and History's
    /// sample (whose Foundations ended when that Pillars began). `progress.pastPrograms` is the tab at its foot (p1),
    /// `pastPrograms.list` the page pushed from the card's All past programs row (h-b-list). With none ended
    /// (`progress.pastProgramsEmpty`, p1's empty card): History's Pillars alone, on Thursday Sep 24.
    @MainActor func pastPrograms() -> AppModel {
        let isEmpty = self == .progressPastProgramsEmpty
        let programs = ProgramsModel.samples(
            programs: HistoryFixture.pastPrograms, today: .fixture(isEmpty ? "2026-09-24" : "2026-10-19")
        ) { store in
            var writer = HistoryFixture.Writer(store: store, forSummary: false)
            if isEmpty {
                try writer.run(
                    of: "pillars",
                    in: HistoryFixture.pastPrograms,
                    from: HistoryFixture.pillarsStart,
                    through: HistoryFixture.last,
                    missed: HistoryFixture.missed
                )
                return
            }
            try HistoryFixture.writePastRuns(into: store)
            try HistoryFixture.write(
                into: store, programs: HistoryFixture.pastPrograms, through: .fixture("2026-10-18"))
            try store.endRun(on: .fixture("2026-10-18"))
        }
        let app = AppModel(selectedTab: .progress, home: HomeModel(programs: programs))
        app.progress.appear()
        if self == .pastProgramsList { app.progress.openPastPrograms() }
        return app
    }
}
