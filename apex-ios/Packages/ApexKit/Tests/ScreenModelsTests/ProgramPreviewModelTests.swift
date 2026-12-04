import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// A program's preview, against the real store in memory. Summit is the preview demo's program
/// (`design/export/app/preview.dc.html`).
struct ProgramPreviewModelTests {
    private let store: Store
    private let today: Day

    init() throws {
        store = try Store(.inMemory)
        today = try #require(Day(iso: "2026-08-20"))
        // Start's own question here; what it asks for a main lift with no est. 1RM is ProgramStartAsksTests'.
        try store.stateEveryMainLift(of: "summit")
    }

    // MARK: What the program is

    @Test func itSaysWhatTheProgramIs() throws {
        let model = try preview()

        #expect(model.title == "Summit")
        #expect(model.goal == "Strength")
        #expect(model.line == "Builds to a heavy single on each main lift.")
        #expect(model.stats == [Stat(value: "12", label: "Weeks"), Stat(value: "Advanced", label: "Level")])
    }

    /// Ben's pick B (docs/decisions/2026-12-04-focus-tags): the top card's tags, the same as Programs' card.
    @Test func itShowsTheProgramsFocusAsTags() throws {
        let pillars = try preview(of: "pillars-hypertrophy", catalog: Program.builtIn)
        let summit = try preview()

        #expect(pillars.focus == ["Hips", "Core", "Back"])
        #expect(summit.focus.isEmpty)
    }

    @Test func theBarsShowNoProgress() throws {
        let model = try preview()

        #expect(model.bars.map(\.names) == [["Base"], ["Build"], ["Peak"], ["Test"]])
        #expect(model.bars.map(\.bars.count) == [4, 4, 3, 1])
        let bars = model.bars.flatMap(\.bars)
        #expect(bars.allSatisfy { $0.fill == .plain })
        #expect(bars.map(\.isDeload) == [3, 7].reduce(into: Array(repeating: false, count: 12)) { $0[$1] = true })
    }

    /// The week opens on the day the program says: Sunday for Summit, as for Ben's own.
    @Test func theTilesAreTheWeekFromTheDayItOpensOn() throws {
        let model = try preview()

        #expect(model.days.map(\.letter) == ["S", "M", "T", "W", "T", "F", "S"])
        #expect(model.days.map(\.isTrainingDay) == [false, true, true, false, true, false, true])
    }

    @Test func everyWeekIsListedUnderItsBlock() throws {
        let model = try preview()

        #expect(model.content.blocks.map(\.name) == ["Base", "Build", "Peak", "Test"])
        #expect(model.content.blocks.map(\.note) == ["Weeks 1–4", "Weeks 5–8", "Weeks 9–11", "Week 12"])
        let weeks = model.content.blocks.flatMap(\.weeks)
        #expect(weeks.map(\.number) == Array(1...12))
        #expect(weeks.map(\.title).prefix(2) == ["Week 1", "Week 2"])
        #expect(weeks[0].note == "4 sessions")
        // A deload week says so in its tag, beside its title, as a lift's sheet does (Ben, 2026-12-01), so its
        // note is the count alone.
        #expect(weeks[3].note == "4 sessions")
        #expect(weeks.filter(\.isDeload).map(\.number) == [4, 8])
    }

    @Test func aWeekListsItsSessions() throws {
        let week = try #require(try preview().content.blocks.first?.weeks.first)

        #expect(week.sessions.map(\.day) == ["Mon", "Tue", "Thu", "Sat"])
        #expect(week.sessions.map(\.name) == ["Lower · Squat", "Upper · Bench", "Lower · Deadlift", "Upper · Press"])
    }

    /// Ben's week opens on Sunday, and his programs say so: Sunday's session is listed first.
    @Test func aWeekIsListedFromTheDayTheProgramOpensItOn() throws {
        let pillars = try #require(Program.builtIn.first { $0.id == "pillars" })
        #expect(pillars.weekStart == .sunday)

        let week = try #require(try preview(of: "pillars", catalog: Program.builtIn).content.blocks.first?.weeks.first)

        #expect(week.sessions.map(\.day) == ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri"])
        #expect(week.sessions.first?.name == "Athletic Power & Conditioning")
        #expect(week.note == "6 sessions")
    }

    /// The first day is the program's, never the screen's: the same sessions under a week that opens on Monday.
    @Test func aProgramWhoseWeekOpensOnMondayIsListedAndTiledFromMonday() throws {
        let program = Program(
            id: "monday-first",
            name: "Monday first",
            goal: "Strength",
            level: "Advanced",
            line: "Opens on Monday.",
            blocks: [Program.Block("Only", weeks: 1)],
            weekStart: .monday,
            sessions: [Program.Session("Long run", on: .sunday), Program.Session("Lift", on: .monday)]
        )

        let model = try preview(of: "monday-first", catalog: [program])

        #expect(model.days.map(\.letter) == ["M", "T", "W", "T", "F", "S", "S"])
        #expect(model.days.map(\.isTrainingDay) == [true, false, false, false, false, false, true])
        #expect(model.content.blocks.first?.weeks.first?.sessions.map(\.day) == ["Mon", "Sun"])
    }

    /// Two sessions on one day keep the order the program writes them in.
    @Test func twoSessionsOnOneDayKeepTheirOrder() throws {
        let program = Program(
            id: "two-a-day",
            name: "Two a day",
            goal: "Hybrid",
            level: "Advanced",
            line: "Lift, then run.",
            blocks: [Program.Block("Only", weeks: 1)],
            weekStart: .sunday,
            sessions: [
                Program.Session("Lift", on: .monday), Program.Session("Swim", on: .sunday),
                Program.Session("Run", on: .monday),
            ]
        )

        let week = try #require(try preview(of: "two-a-day", catalog: [program]).content.blocks.first?.weeks.first)

        #expect(week.sessions.map(\.name) == ["Swim", "Lift", "Run"])
    }

    @Test func aWeekOfOneSessionSaysSession() throws {
        let program = Program(
            id: "one",
            name: "One",
            goal: "General",
            level: "Beginner",
            line: "One day a week.",
            blocks: [Program.Block("Only", weeks: 1)],
            weekStart: .sunday,
            sessions: [Program.Session("Full Body", on: .wednesday)]
        )

        let model = try preview(of: "one", catalog: [program])

        #expect(model.content.blocks.first?.weeks.first?.note == "1 session")
        #expect(model.content.blocks.first?.note == "Week 1")
    }

    @Test func weekOneIsOpenAtFirst() throws {
        #expect(try preview().content.openWeeks == [1])
    }

    @Test func aWeekOpensAndClosesAlone() throws {
        let model = try preview()

        model.content.toggle(week: 3)
        #expect(model.content.openWeeks == [1, 3])

        model.content.toggle(week: 1)
        #expect(model.content.openWeeks == [3])
    }

    // MARK: Start

    @Test func withNoProgramActiveStartStartsAtOnce() throws {
        var started = 0
        let model = try preview { started += 1 }

        model.start()

        #expect(model.question == nil)
        #expect(model.failure == nil)
        #expect(try store.currentRun() == ProgramRun(programID: "summit", startedOn: today))
        #expect(started == 1)
    }

    @Test func withAnotherProgramActiveStartAsksFirst() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        var started = 0
        let model = try preview { started += 1 }

        model.start()

        let question = StartQuestion(
            title: "End Pillars and start Summit?", message: "Ending a program is final.", confirm: "Start Summit")
        #expect(model.question == question)
        #expect(try store.currentRun()?.programID == "pillars")
        #expect(started == 0)
    }

    @Test func confirmingEndsTheOtherProgramAndStartsThisOne() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        var started = 0
        let model = try preview { started += 1 }
        model.start()

        model.confirmStart()

        #expect(try store.currentRun() == ProgramRun(programID: "summit", startedOn: today))
        #expect(started == 1)
        #expect(model.failure == nil)
    }

    /// Review focus: Start tapped twice, or the alert's button twice. One run, and the app is told once.
    @Test func startingTwiceMakesOneRun() throws {
        let storage = FailingStorage(store)
        var started = 0
        let model = try preview(storage: storage) { started += 1 }

        model.start()
        model.start()
        model.confirmStart()

        #expect(storage.starts == 1)
        #expect(started == 1)
        #expect(model.question == nil)
    }

    /// Review focus: the run the app is on is of a program this build does not have. Start still asks.
    @Test func aRunOfAProgramThisBuildDoesNotHaveIsStillAskedAbout() throws {
        try store.startRun(of: "retired", on: try day("2026-08-03"))
        let model = try preview()

        model.start()

        #expect(model.question?.title == "End your current program and start Summit?")
        #expect(try store.currentRun()?.programID == "retired")
    }

    /// Review focus: a Start that fails is said, and nothing looks started.
    @Test func aStartWhoseReadFailsIsSaidAndNothingLooksStarted() throws {
        let storage = FailingStorage(store)
        var started = 0
        let model = try preview(storage: storage) { started += 1 }
        storage.failsReads = true

        model.start()

        #expect(model.failure == StorageFailure(reason: "Failed()"))
        #expect(model.failureTitle == "Could not start Summit")
        #expect(model.question == nil)
        #expect(started == 0)
    }

    @Test func aStartWhoseWriteFailsIsSaidAndNothingLooksStarted() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let storage = FailingStorage(store, failsWrites: true)
        var started = 0
        let model = try preview(storage: storage) { started += 1 }
        model.start()

        model.confirmStart()

        #expect(model.failure == StorageFailure(reason: "Failed()"))
        #expect(started == 0)
        #expect(try store.currentRun()?.programID == "pillars")
    }

    /// A Start that failed can be tried again: the failure was the store's, and it may work now.
    @Test func afterAFailureStartCanBeTriedAgain() throws {
        let storage = FailingStorage(store, failsWrites: true)
        var started = 0
        let model = try preview(storage: storage) { started += 1 }
        model.start()
        #expect(model.failure != nil)

        storage.failsWrites = false
        model.failure = nil
        model.start()

        #expect(try store.currentRun()?.programID == "summit")
        #expect(started == 1)
    }

    /// Review focus: the preview was opened yesterday. The run starts on the day Start is tapped.
    @Test func theRunStartsOnTheDayStartIsTapped() throws {
        var now = today
        let programs = ProgramsModel(programs: Program.samples, storage: store) { now }
        let model = try #require(programs.preview(of: "summit") {})

        now = try day("2026-08-21")
        model.start()

        #expect(try store.currentRun()?.startedOn == day("2026-08-21"))
    }

    // MARK: Which programs have a preview

    @Test func aProgramThatIsNotActiveHasAPreview() throws {
        try store.startRun(of: "pillars", on: try day("2026-08-03"))
        let programs = ProgramsModel(programs: Program.samples, storage: store) { [today] in today }

        #expect(programs.preview(of: "summit") {}?.title == "Summit")
        // The active program opens its overview, which is not built yet.
        #expect(programs.preview(of: "pillars") {} == nil)
        #expect(programs.preview(of: "nope") {} == nil)
    }

    private func preview(
        of id: Program.ID = "summit",
        catalog: [Program] = Program.samples,
        storage: (any AppStorage)? = nil,
        started: @escaping () -> Void = {}
    ) throws -> ProgramPreviewModel {
        let programs = ProgramsModel(programs: catalog, storage: storage ?? store) { [today] in today }
        return try #require(programs.preview(of: id, started: started))
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
