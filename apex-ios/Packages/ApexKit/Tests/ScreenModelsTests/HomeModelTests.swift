import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Home against the real store in memory, through the Programs model it owns.
struct HomeModelTests {
    private let store: Store
    private let gmt: Calendar

    init() throws {
        store = try Store(.inMemory)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        gmt = calendar
    }

    @Test func withNoRunHomeSaysNoProgramAndWhichEnded() throws {
        let ended = EndedProgram(name: "Pillars", endedOn: try date(2026, 8, 20, hour: 12, in: gmt))

        let model = try home(today: "2026-08-20", lastEnded: ended)

        #expect(model.program == .loaded(.none(eyebrow: "Pillars ended Aug 20")))
    }

    @Test func thereIsNoEyebrowWhenNoProgramHasEnded() throws {
        #expect(try home(today: "2026-08-20").program == .loaded(.none(eyebrow: nil)))
    }

    @Test func theDayAProgramEndedIsTheCalendarsNotGMTs() throws {
        let ended = EndedProgram(name: "Pillars", endedOn: try date(2026, 8, 21, hour: 2, in: gmt))
        var toronto = gmt
        toronto.timeZone = try #require(TimeZone(identifier: "America/Toronto"))

        let model = try home(today: "2026-08-20", lastEnded: ended, calendar: toronto)

        #expect(model.program == .loaded(.none(eyebrow: "Pillars ended Aug 20")))
    }

    @Test func homeShowsTheActiveProgram() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        let model = try home(today: "2026-08-20")

        guard case .loaded(.active(let card)) = model.program else {
            Issue.record("Home does not show the active program: \(model.program)")
            return
        }
        #expect(card.name == "Pillars")
        #expect(card.tag == "Week 3 of 11")
    }

    /// A read that fails must never look like "No Active Program": the phone has no console to say otherwise.
    @Test func aReadThatFailsIsShownAsAFailureNeverAsNoProgram() throws {
        let today = try day("2026-08-20")
        let storage = FailingStorage(store, failsReads: true)
        let programs = ProgramsModel(programs: Program.samples, storage: storage) { today }

        let model = HomeModel(programs: programs, lastEnded: nil, calendar: gmt)

        #expect(model.program == .failed(StorageFailure(reason: "Failed()")))
    }

    /// Not "no program": Ben is on one, and this build cannot say which.
    @Test func aRunOfAProgramThisBuildDoesNotHaveIsAFailure() throws {
        try store.startRun(of: "retired", on: try day("2026-08-03"))

        let model = try home(today: "2026-08-20")

        let reason = "The current run is of a program this build does not have: retired"
        #expect(model.program == .failed(StorageFailure(reason: reason)))
    }

    @Test func refreshFollowsTheStore() throws {
        let model = try home(today: "2026-08-20")

        try store.startRun(of: "summit", on: try day("2026-08-20"))
        model.refresh()

        #expect(try activeTag(of: model) == "Week 1 of 12")
    }

    @Test func refreshFollowsTheDay() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        var today = try day("2026-08-09")
        let programs = ProgramsModel(programs: Program.samples, storage: store) { today }
        let model = HomeModel(programs: programs, lastEnded: nil, calendar: gmt)
        #expect(try activeTag(of: model) == "Week 1 of 11")

        today = try day("2026-08-10")
        model.refresh()

        #expect(try activeTag(of: model) == "Week 2 of 11")
    }

    @Test func openingProgramsPushesItOnce() throws {
        let model = try home(today: "2026-08-20")
        #expect(model.path.isEmpty)

        model.openPrograms()
        model.openPrograms()

        #expect(model.path == [.programs])
    }

    @Test func openingAProgramPushesItsPreview() throws {
        let model = try home(today: "2026-08-20")
        model.openPrograms()

        model.openPreview(of: "summit")

        #expect(model.path.count == 2)
        #expect(model.path.first == .programs)
        #expect(try preview(on: model).title == "Summit")
    }

    /// The active program opens its overview, which is not built yet: its card opens nothing.
    @Test func openingTheActiveProgramPushesNothing() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let model = try home(today: "2026-08-20")
        model.openPrograms()

        model.openPreview(of: "pillars")

        #expect(model.path == [.programs])
    }

    @Test func startingFromThePreviewGoesHomeToTheProgram() throws {
        let model = try home(today: "2026-08-20")
        model.openPrograms()
        model.openPreview(of: "summit")

        try preview(on: model).start()

        #expect(model.path.isEmpty)
        #expect(try activeTag(of: model) == "Week 1 of 12")
    }

    /// The preview on top of Home's path.
    private func preview(on model: HomeModel) throws -> ProgramPreviewModel {
        guard case .preview(let preview) = model.path.last else {
            throw NoPreview()
        }
        return preview
    }

    private struct NoPreview: Error {}

    private func home(today: String, lastEnded: EndedProgram? = nil, calendar: Calendar? = nil) throws -> HomeModel {
        let today = try day(today)
        let programs = ProgramsModel(programs: Program.samples, storage: store) { today }
        return HomeModel(programs: programs, lastEnded: lastEnded, calendar: calendar ?? gmt)
    }

    private func activeTag(of model: HomeModel) throws -> String? {
        guard case .loaded(.active(let card)) = model.program else {
            Issue.record("Home does not show an active program: \(model.program)")
            return nil
        }
        return card.tag
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int, in calendar: Calendar) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour)))
    }
}
