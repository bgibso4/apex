import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Which card is at the top of Home: the screen fades the card in when this changes, so it must change with the
/// program's state and with nothing else.
struct HomeTopCardTests {
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    @Test func withNoProgramItIsTheNoProgramCard() throws {
        #expect(try home().topCard == .noProgram)
    }

    @Test func aProgramStartedOrEndedChangesIt() throws {
        let model = try home()

        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        model.refresh()
        #expect(model.topCard == .program("pillars"))

        try store.endRun(on: try day("2026-08-20"))
        model.refresh()
        #expect(model.topCard == .noProgram)
    }

    @Test func anotherProgramIsAnotherCard() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let model = try home()

        try store.startRun(of: "summit", on: try day("2026-08-20"))
        model.refresh()

        #expect(model.topCard == .program("summit"))
    }

    /// The card's week moves with the day; the card is the same card.
    @Test func theDayDoesNotChangeIt() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        var today = try day("2026-08-20")
        let model = HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today })
        let before = model.topCard

        today = try day("2026-08-24")
        model.refresh()

        #expect(model.topCard == before)
        #expect(before == .program("pillars"))
    }

    /// The paused card and Up next take Today's place: each is a card of its own, so it fades in.
    @Test func pausedAndPastItsLastWeekAreCardsOfTheirOwn() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        var today = try day("2026-08-20")
        let model = HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today })

        try store.pauseRun(on: today)
        model.refresh()
        #expect(model.topCard == .paused("pillars"))

        try store.resumeRun(on: today)
        model.refresh()
        #expect(model.topCard == .program("pillars"))

        today = try day("2026-10-19")
        model.refresh()
        #expect(model.topCard == .upNext("pillars"))
    }

    /// A workout day and a rest day are the same card: the day alone never fades it.
    @Test func aRestDayIsTheSameCardAsAWorkoutDay() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        var today = try day("2026-08-19")
        let model = HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today })
        let resting = model.topCard

        today = try day("2026-08-20")
        model.refresh()

        #expect(model.topCard == resting)
    }

    @Test func aReadThatFailsIsACardOfItsOwn() throws {
        let today = try day("2026-08-20")
        let storage = FailingStorage(store, failsReads: true)

        let model = HomeModel(programs: ProgramsModel(programs: Program.samples, storage: storage) { today })

        #expect(model.topCard == .failed)
    }

    private func home() throws -> HomeModel {
        let today = try day("2026-08-20")
        return HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today })
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
