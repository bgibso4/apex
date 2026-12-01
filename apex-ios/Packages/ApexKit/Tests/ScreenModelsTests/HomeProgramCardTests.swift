import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Home's Program card: the program's name, and at its right where the run is, or how long it ran once it is past
/// its last week (Ben's review of Home, 2026-11-30, issue 134). The run is the Home demo's: the sample Pillars,
/// eleven weeks from Monday 2026-08-03.
struct HomeProgramCardTests {
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }

    /// Home on `iso`, as it reads the store.
    private func home(on iso: String) throws -> HomeRun {
        let today = try day(iso)
        let model = HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today })
        guard case .loaded(.active(let home)) = model.program else {
            Issue.record("Home does not show an active program: \(model.program)")
            throw NoProgram()
        }
        return home
    }

    private struct NoProgram: Error {}

    /// "It doesn't say the program name. It just says program." The card is headed by the name.
    @Test func theCardIsHeadedByItsProgramsName() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        let home = try home(on: "2026-08-20")

        #expect(home.card.name == "Pillars")
        #expect(home.programNote == "Week 3 of 11")
    }

    @Test func aPausedRunSaysSoAtTheCardsRight() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))

        #expect(try home(on: "2026-08-27").programNote == "Paused · Week 3 of 11")
    }

    /// Past its last week the run has no week to say: the card says how long the program ran and when, as the
    /// design's card for a finished program does (Home Explorations 13f: "11 weeks · Aug 3 – Oct 18").
    @Test func aFinishedRunSaysHowLongItRanAndWhen() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        let home = try home(on: "2026-10-19")

        #expect(home.card.name == "Pillars")
        #expect(home.programNote == "11 weeks · Aug 3 – Oct 18")
        #expect(home.subheader == "Pillars · Complete")
    }

    /// The days are the run's own: a week of pause moved its last day a week on.
    @Test func aFinishedRunThatWasPausedEndsOnTheDayItReallyDid() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.pauseRun(on: try day("2026-08-20"))
        try store.resumeRun(on: try day("2026-08-27"))

        #expect(try home(on: "2026-10-25").programNote == "Week 11 of 11")
        #expect(try home(on: "2026-10-26").programNote == "11 weeks · Aug 3 – Oct 25")
    }

    /// A phone whose date went back: the run has not begun, and the card has nothing to say of it yet.
    @Test func beforeItsFirstDayTheCardSaysNothingAtItsRight() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        #expect(try home(on: "2026-08-01").programNote == nil)
    }
}
