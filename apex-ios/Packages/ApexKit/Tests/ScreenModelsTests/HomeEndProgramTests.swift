import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Home when End program is tapped on the overview it pushed: against the real store in memory.
struct HomeEndProgramTests {
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    /// End program lands on the ended run's Program summary in the overview's place: Back goes to Home, which says
    /// what ended.
    @Test func endingFromTheOverviewLeavesItForHomeWhichSaysWhatEnded() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let model = try home(today: "2026-08-20")
        model.openOverview()
        let overview = try overview(on: model)

        overview.askToEnd()
        overview.confirmEnd()

        #expect(model.path.count == 1)
        if case .summary = model.path.first {} else { Issue.record("The summary is not in its place: \(model.path)") }
        #expect(model.program.map(\.endedLine) == .loaded("Pillars ended Aug 20"))
    }

    /// The summary End program leaves opens a lift's Exercise detail over it, as Home's cards' summary does.
    @Test func theSummaryEndProgramLeavesOpensExerciseDetail() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let model = try home(today: "2026-08-20")
        model.openOverview()
        let overview = try overview(on: model)
        overview.askToEnd()
        overview.confirmEnd()
        guard case .summary(let summary) = model.path.first else { throw NotOnThePath() }

        summary.open(try .sample("back-squat"))

        guard case .exercise(let detail, nil) = model.path.last else { throw NotOnThePath() }
        #expect(detail.title == "Back Squat")
    }

    /// Review focus: End with Programs pushed over the overview, through the menu's Browse programs.
    @Test func endingUnderProgramsLeavesOnlyTheSummaryOnThePath() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let model = try home(today: "2026-08-20")
        model.openOverview()
        let overview = try overview(on: model)
        overview.browsePrograms()
        #expect(model.path.count == 2)

        overview.askToEnd()
        overview.confirmEnd()

        #expect(model.path.count == 1)
        if case .summary = model.path.first {} else { Issue.record("The summary is not in its place: \(model.path)") }
        #expect(model.program.map(\.endedLine) == .loaded("Pillars ended Aug 20"))
    }

    /// Review focus: the run ended, and the read after it fails. The overview still goes, and Home shows the
    /// failure, never "No Active Program" from a read that found nothing.
    @Test func aReadThatFailsAfterTheEndLeavesHomeWithTheFailure() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let today = try day("2026-08-20")
        let storage = FailingStorage(store)
        let model = HomeModel(programs: ProgramsModel(programs: Program.samples, storage: storage) { today })
        model.openOverview()
        let overview = try overview(on: model)
        overview.askToEnd()

        storage.failsReads = true
        overview.confirmEnd()

        #expect(model.path.isEmpty)
        #expect(model.program == .failed(StorageFailure(reason: "Failed()")))
        #expect(try store.currentRun() == nil)
    }

    /// An end that could not be written leaves everything where it was: the overview up, the program Home's.
    @Test func anEndThatFailsLeavesTheOverviewUp() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let today = try day("2026-08-20")
        let storage = FailingStorage(store, failsWrites: true)
        let model = HomeModel(programs: ProgramsModel(programs: Program.samples, storage: storage) { today })
        model.openOverview()
        let overview = try overview(on: model)

        overview.askToEnd()
        overview.confirmEnd()

        #expect(model.path == [.overview(overview)])
        #expect(try activeTag(of: model) == "Week 3 of 11")
    }

    /// Review focus: ending is final. The program picked again is no longer the active one, so its card opens
    /// its preview, and Start begins a new run at week 1.
    @Test func aProgramThatEndedStartsAgainFromWeekOne() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let model = try home(today: "2026-08-20")
        model.openOverview()
        let overview = try overview(on: model)
        overview.askToEnd()
        overview.confirmEnd()

        model.openPrograms()
        model.open(program: "pillars")
        try store.stateEveryMainLift(of: "pillars")
        try preview(on: model).start()

        #expect(model.path.isEmpty)
        #expect(try activeTag(of: model) == "Week 1 of 11")
        #expect(try store.lastEndedRun().map { "\($0.programID) \($0.endedOn.iso)" } == "pillars 2026-08-20")
    }

    /// The overview on Home's path.
    private func overview(on model: HomeModel) throws -> ProgramOverviewModel {
        for case .overview(let overview) in model.path {
            return overview
        }
        throw NotOnThePath()
    }

    private func preview(on model: HomeModel) throws -> ProgramPreviewModel {
        guard case .preview(let preview) = model.path.last else { throw NotOnThePath() }
        return preview
    }

    private struct NotOnThePath: Error {}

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
