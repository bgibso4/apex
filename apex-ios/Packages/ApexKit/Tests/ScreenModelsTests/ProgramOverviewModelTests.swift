import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The overview of the active program, against the real store in memory, made the way the app makes it: by the
/// Programs model, from the run its last read found.
struct ProgramOverviewModelTests {
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    @Test func itIsTheActiveProgramsOnTheDayItIs() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let today = try day("2026-08-20")

        let overview = try #require(ProgramsModel(programs: Program.samples, storage: store) { today }.overview {})

        #expect(overview.title == "Pillars")
        #expect(overview.card == OverviewCard(try .pillars()))
        #expect(overview.content.thisWeek?.map(\.day) == ["Mon 17", "Tue 18", "Thu 20", "Fri 21", "Sat 22"])
        #expect(overview.content.tab == .weeks)
    }

    @Test func withNoProgramActiveThereIsNoOverview() throws {
        let today = try day("2026-08-20")

        #expect(ProgramsModel(programs: Program.samples, storage: store) { today }.overview {} == nil)
    }

    /// A read that failed found no run: nothing is made from a guess.
    @Test func whenTheRunCouldNotBeReadThereIsNoOverview() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let today = try day("2026-08-20")
        let programs = ProgramsModel(programs: Program.samples, storage: FailingStorage(store, failsReads: true)) {
            today
        }

        #expect(programs.overview {} == nil)
    }

    /// Review focus: the day changes under an open overview, as it does under an app left open overnight.
    @Test func refreshShowsTheRunOnTheDayItIsNow() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        var today = try day("2026-08-20")
        let overview = try #require(ProgramsModel(programs: Program.samples, storage: store) { today }.overview {})
        overview.content.tab = .progression

        today = try day("2026-08-24")
        overview.refresh()

        #expect(overview.card.headline == "Week 4")
        #expect(overview.content.thisWeek?.first == SessionLine.fixture(day: "Mon 24", note: "Today"))
        #expect(overview.content.tab == .progression)
    }

    @Test func browseProgramsAsksForPrograms() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let today = try day("2026-08-20")
        var asked = 0
        let overview = try #require(
            ProgramsModel(programs: Program.samples, storage: store) { today }.overview { asked += 1 })

        overview.browsePrograms()

        #expect(asked == 1)
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}

extension SessionLine {
    /// The sample Pillars' Monday session, as a week's list shows it.
    fileprivate static func fixture(day: String, note: String?) -> SessionLine {
        SessionLine(day: day, name: "Lower Strength · Squat", note: note, isPast: false)
    }
}
