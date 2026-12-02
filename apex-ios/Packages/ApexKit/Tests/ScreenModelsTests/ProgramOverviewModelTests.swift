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

        let overview = try #require(
            ProgramsModel(programs: Program.samples, storage: store) { today }.overview(browse: {}, changed: {}))

        #expect(overview.title == "Pillars")
        #expect(overview.card == OverviewCard(try .pillars()))
        #expect(overview.content.thisWeek?.map(\.day) == ["Mon 17", "Tue 18", "Thu 20", "Fri 21", "Sat 22"])
        #expect(overview.content.tab == .weeks)
    }

    @Test func withNoProgramActiveThereIsNoOverview() throws {
        let today = try day("2026-08-20")

        #expect(
            ProgramsModel(programs: Program.samples, storage: store) { today }.overview(browse: {}, changed: {}) == nil)
    }

    /// A read that failed found no run: nothing is made from a guess.
    @Test func whenTheRunCouldNotBeReadThereIsNoOverview() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let today = try day("2026-08-20")
        let programs = ProgramsModel(programs: Program.samples, storage: FailingStorage(store, failsReads: true)) {
            today
        }

        #expect(programs.overview(browse: {}, changed: {}) == nil)
    }

    /// Review focus: the day changes under an open overview, as it does under an app left open overnight.
    @Test func refreshShowsTheRunOnTheDayItIsNow() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        var today = try day("2026-08-20")
        let overview = try #require(
            ProgramsModel(programs: Program.samples, storage: store) { today }.overview(browse: {}, changed: {}))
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
            ProgramsModel(programs: Program.samples, storage: store) { today }.overview(
                browse: { asked += 1 }, changed: {}))

        overview.browsePrograms()

        #expect(asked == 1)
    }

    /// The menu's End program asks first, and until the answer nothing is written.
    @Test func askingToEndWritesNothing() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let today = try day("2026-08-20")
        var ended = 0
        let overview = try #require(
            ProgramsModel(programs: Program.samples, storage: store) { today }
                .overview(browse: {}, changed: { ended += 1 }))
        #expect(overview.endQuestion == nil)

        overview.askToEnd()

        #expect(overview.endQuestion == EndQuestion(try .pillars()))
        #expect(try store.currentRun() != nil)
        #expect(ended == 0)
    }

    /// The question is asked on the day it is, which may not be the day the overview was opened.
    @Test func theQuestionNamesTheWeekItIsNow() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        var today = try day("2026-08-20")
        let overview = try #require(
            ProgramsModel(programs: Program.samples, storage: store) { today }.overview(browse: {}, changed: {}))

        today = try day("2026-08-24")
        overview.askToEnd()

        #expect(overview.endQuestion?.message == "You’re in week 4 of 11. Your workouts stay in History.")
    }

    /// Review focus: End tapped on another day than the overview was opened. The run's last day is the day of
    /// the tap.
    @Test func confirmingEndsTheRunOnTheDayItIs() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        var today = try day("2026-08-20")
        var ended = 0
        let overview = try #require(
            ProgramsModel(programs: Program.samples, storage: store) { today }
                .overview(browse: {}, changed: { ended += 1 }))
        overview.askToEnd()

        today = try day("2026-08-21")
        overview.confirmEnd()

        #expect(try store.currentRun() == nil)
        #expect(try store.lastEndedRun().map { "\($0.programID) \($0.endedOn.iso)" } == "pillars 2026-08-21")
        #expect(overview.endQuestion == nil)
        #expect(overview.failure == nil)
        #expect(ended == 1)
    }

    /// Review focus: the write fails. It is said, nothing has ended, and nobody is told it has.
    @Test func anEndThatCannotBeWrittenIsSaidAndEndsNothing() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let today = try day("2026-08-20")
        var ended = 0
        let storage = FailingStorage(store, failsWrites: true)
        let overview = try #require(
            ProgramsModel(programs: Program.samples, storage: storage) { today }
                .overview(browse: {}, changed: { ended += 1 }))
        overview.askToEnd()

        overview.confirmEnd()

        #expect(overview.failure == StorageFailure(reason: "Failed()"))
        #expect(overview.failureTitle == "Could not end Pillars")
        #expect(overview.endQuestion == nil)
        #expect(try store.currentRun() == ProgramRun(programID: "pillars", startedOn: try day("2026-08-03")))
        #expect(ended == 0)
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}

extension SessionLine {
    /// The sample Pillars' Monday session in week 4, as a week's list shows it.
    fileprivate static func fixture(day: String, note: String?) -> SessionLine {
        SessionLine(id: .init(week: 4, index: 0), day: day, name: "Lower Strength · Squat", note: note, isPast: false)
    }
}
