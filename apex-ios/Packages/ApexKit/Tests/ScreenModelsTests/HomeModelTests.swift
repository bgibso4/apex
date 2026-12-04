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

    init() throws {
        store = try Store(.inMemory)
    }

    /// What ended is read from the store: the program by its name, and the day the run got as its last.
    @Test func withNoRunHomeSaysNoProgramAndWhichEnded() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        try store.endRun(on: try day("2026-08-20"))

        let model = try home(today: "2026-08-20")

        #expect(model.program.map(\.endedLine) == .loaded("Pillars ended Aug 20"))
    }

    /// Ben, 2026-12-03 (decisions page, card 1): a run scheduled ahead and ended before it begins is never run. No
    /// eyebrow, no This week, no card: Home is as it was before it was scheduled.
    @Test func aRunEndedBeforeItBeginsLeavesHomeAsIfItNeverRan() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-24"))
        try store.endRun(on: try day("2026-08-20"))

        #expect(try home(today: "2026-08-20").program == .loaded(.none))
    }

    @Test func thereIsNoEyebrowWhenNoProgramHasEnded() throws {
        #expect(try home(today: "2026-08-20").program == .loaded(.none))
    }

    /// What ended is said only while no program is active, so it is read only then: a read of it that would
    /// fail is never made while one is, and Home shows the program.
    @Test func whileAProgramIsActiveWhatEndedIsNotRead() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let today = try day("2026-08-20")
        let storage = FailingStorage(store)
        storage.failsEndedRead = true

        let model = HomeModel(programs: ProgramsModel(programs: Program.samples, storage: storage) { today })

        #expect(try activeTag(of: model) == "Week 3 of 11")
    }

    /// The line is context, and Ben is no longer on that program: Home stays, without it.
    @Test func aLastEndedRunOfAProgramThisBuildLacksLeavesTheLineOut() throws {
        try store.startRun(of: "retired", on: try day("2026-08-03"))
        try store.endRun(on: try day("2026-08-20"))

        #expect(try home(today: "2026-08-20").program == .loaded(.none))
    }

    /// Not "no program has ever ended": the read that would say which did not work.
    @Test func aReadOfWhatEndedThatFailsIsAFailure() throws {
        let today = try day("2026-08-20")
        let storage = FailingStorage(store)
        storage.failsEndedRead = true
        let programs = ProgramsModel(programs: Program.samples, storage: storage) { today }

        #expect(HomeModel(programs: programs).program == .failed(StorageFailure(reason: "Failed()")))
    }

    @Test func homeShowsTheActiveProgram() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))

        let model = try home(today: "2026-08-20")

        guard case .loaded(.active(let home)) = model.program else {
            Issue.record("Home does not show the active program: \(model.program)")
            return
        }
        #expect(home.card.name == "Pillars")
        #expect(home.card.tag == "Week 3 of 11")
    }

    /// A read that fails must never look like "No Active Program": the phone has no console to say otherwise.
    @Test func aReadThatFailsIsShownAsAFailureNeverAsNoProgram() throws {
        let today = try day("2026-08-20")
        let storage = FailingStorage(store, failsReads: true)
        let programs = ProgramsModel(programs: Program.samples, storage: storage) { today }

        let model = HomeModel(programs: programs)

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
        let model = HomeModel(programs: programs)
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

        model.open(program: "summit")

        #expect(model.path.count == 2)
        #expect(model.path.first == .programs)
        #expect(try preview(on: model).title == "Summit")
    }

    @Test func aProgramThatIsNoProgramOpensNothing() throws {
        let model = try home(today: "2026-08-20")
        model.openPrograms()

        model.open(program: "no-such-program")

        #expect(model.path == [.programs])
    }

    // MARK: The overview

    @Test func homesCardOpensTheActiveProgramsOverview() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let model = try home(today: "2026-08-20")

        model.openOverview()

        #expect(model.path.count == 1)
        #expect(try overview(on: model).title == "Pillars")
        #expect(try overview(on: model).card.headline == "Week 3")
    }

    @Test func withNoProgramActiveNoOverviewOpens() throws {
        let model = try home(today: "2026-08-20")

        model.openOverview()

        #expect(model.path.isEmpty)
    }

    /// Review focus: a fast double tap on Home's card is still one overview.
    @Test func openingTheOverviewTwiceLeavesOne() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let model = try home(today: "2026-08-20")

        model.openOverview()
        let first = try overview(on: model)
        model.openOverview()

        #expect(model.path == [.overview(first)])
    }

    @Test func browseProgramsPutsProgramsOverTheOverview() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let model = try home(today: "2026-08-20")
        model.openOverview()
        let overview = try overview(on: model)

        overview.browsePrograms()

        #expect(model.path == [.overview(overview), .programs])
    }

    /// Review focus: the active program's card in Programs, with its overview already under Programs, goes back
    /// to that overview. It never stacks a second one.
    @Test func theActiveProgramsCardGoesBackToTheOverviewUnderPrograms() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let model = try home(today: "2026-08-20")
        model.openOverview()
        let overview = try overview(on: model)
        overview.browsePrograms()

        model.open(program: "pillars")

        #expect(model.path == [.overview(overview)])
    }

    /// Programs can be on the path with no overview under it: the active program's card then pushes one.
    @Test func theActiveProgramsCardPushesTheOverviewWhenNoneIsUnderPrograms() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let model = try home(today: "2026-08-20")
        model.openPrograms()

        model.open(program: "pillars")

        #expect(model.path.count == 2)
        #expect(model.path.first == .programs)
        #expect(try overview(on: model).title == "Pillars")
    }

    @Test func anotherProgramsCardStillOpensItsPreviewAndStartingItGoesHome() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let model = try home(today: "2026-08-20")
        model.openOverview()
        try overview(on: model).browsePrograms()

        model.open(program: "summit")
        #expect(model.path.count == 3)
        let preview = try preview(on: model)
        #expect(preview.title == "Summit")

        try store.stateEveryMainLift(of: "summit")
        preview.start()
        preview.confirmStart()

        #expect(model.path.isEmpty)
        #expect(try activeTag(of: model) == "Week 1 of 12")
    }

    /// Review focus: the day changes under an open overview. Home's refresh, which the app calls when it comes
    /// back from the background, reaches the overview on the path.
    @Test func refreshReachesAnOpenOverview() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        var today = try day("2026-08-20")
        let programs = ProgramsModel(programs: Program.samples, storage: store) { today }
        let model = HomeModel(programs: programs)
        model.openOverview()
        #expect(try overview(on: model).card.headline == "Week 3")

        today = try day("2026-08-24")
        model.refresh()

        #expect(try overview(on: model).card.headline == "Week 4")
        #expect(try activeTag(of: model) == "Week 4 of 11")
    }

    /// A read that fails takes what was shown off the screen: an overview left on top would go on showing a run
    /// the app could no longer read, over a Home that says so.
    @Test func aReadThatFailsUnderAnOpenOverviewLeavesHomeWithTheFailure() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let today = try day("2026-08-20")
        let storage = FailingStorage(store)
        let programs = ProgramsModel(programs: Program.samples, storage: storage) { today }
        let model = HomeModel(programs: programs)
        model.openOverview()
        try overview(on: model).browsePrograms()
        #expect(model.path.count == 2)

        storage.failsReads = true
        model.refresh()

        #expect(model.path.isEmpty)
        #expect(model.program == .failed(StorageFailure(reason: "Failed()")))
    }

    /// An overview is of the run the app is on. When a read finds another run, the overview of the old one goes.
    @Test func whenTheRunIsNoLongerTheOverviewsTheOverviewGoes() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let model = try home(today: "2026-08-20")
        model.openOverview()

        try store.startRun(of: "summit", on: try day("2026-08-20"))
        model.refresh()

        #expect(model.path.isEmpty)
        #expect(try activeTag(of: model) == "Week 1 of 12")
    }

    @Test func startingFromThePreviewGoesHomeToTheProgram() throws {
        let model = try home(today: "2026-08-20")
        model.openPrograms()
        model.open(program: "summit")
        try store.stateEveryMainLift(of: "summit")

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

    /// The overview on Home's path.
    private func overview(on model: HomeModel) throws -> ProgramOverviewModel {
        for case .overview(let overview) in model.path {
            return overview
        }
        throw NoOverview()
    }

    private struct NoOverview: Error {}

    private func home(today: String) throws -> HomeModel {
        let today = try day(today)
        return HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { today })
    }

    private func activeTag(of model: HomeModel) throws -> String? {
        guard case .loaded(.active(let home)) = model.program else {
            Issue.record("Home does not show an active program: \(model.program)")
            return nil
        }
        return home.card.tag
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
