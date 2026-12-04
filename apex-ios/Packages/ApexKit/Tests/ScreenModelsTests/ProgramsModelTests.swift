import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The model against the real store in memory. The tests of a read that fails wrap it in `FailingStorage`: nothing
/// can make the real one fail from here.
struct ProgramsModelTests {
    /// The model held a failure where a test expected what it read.
    private struct NotLoaded: Error {
        let reason: String
    }

    private let store: Store
    private let pillars: Program

    init() throws {
        store = try Store(.inMemory)
        pillars = try #require(Program.samples.first)
    }

    @Test func withNoRunThereAreNoLabels() throws {
        let sections = try sections(of: try model(today: "2026-08-20"))

        #expect(sections.map(\.label) == [nil])
        #expect(sections.first?.cards.map(\.name) == Program.samples.map(\.name))
        let cards = try #require(sections.first?.cards)
        #expect(cards.allSatisfy { $0.tag == nil })
        #expect(cards.flatMap(\.blocks).flatMap(\.bars).allSatisfy { $0.fill == .plain })
    }

    /// Ben's pick B (docs/decisions/2026-12-04-focus-tags): a tag per area, capitalised as the mock draws them.
    @Test func aCardCarriesItsProgramsFocusAsTags() throws {
        let sections = try sections(of: try model(today: "2026-08-20"))
        let cards = try #require(sections.first?.cards)

        #expect(cards.first { $0.id == "pillars" }?.focus == ["Hips", "Core", "Back"])
        #expect(cards.filter { $0.id != "pillars" }.allSatisfy { $0.focus.isEmpty })
    }

    @Test func theActiveProgramSitsAloneUnderActive() throws {
        try store.startRun(of: pillars.id, on: try day("2026-08-03"))

        let sections = try sections(of: try model(today: "2026-08-20"))

        #expect(sections.map(\.label) == ["Active", "All programs"])
        #expect(
            sections.map { $0.cards.map(\.name) } == [
                ["Pillars"], ["Anchor", "Summit", "Foundations", "Rebuild", "Engine"],
            ])
    }

    @Test func aSectionKnowsHowManyCardsComeBeforeIt() throws {
        #expect(try sections(of: try model(today: "2026-08-20")).map(\.cardsBefore) == [0])

        try store.startRun(of: pillars.id, on: try day("2026-08-03"))

        #expect(try sections(of: try model(today: "2026-08-20")).map(\.cardsBefore) == [0, 1])
    }

    @Test func aCardsBarsAreNumberedByWeekAcrossItsBlocks() throws {
        let cards = try sections(of: try model(today: "2026-08-20")).flatMap(\.cards)

        #expect(!cards.isEmpty)
        for card in cards {
            let weeks = card.blocks.flatMap(\.bars).map(\.week)
            #expect(weeks == Array(1...weeks.count), "\(card.name)")
        }
    }

    @Test func theActiveCardIsTheOneUnderActive() throws {
        try store.startRun(of: pillars.id, on: try day("2026-08-03"))

        let model = try model(today: "2026-08-20")

        guard case .loaded(let active?) = model.activeCard else {
            Issue.record("No active card: \(model.activeCard)")
            return
        }
        #expect(active.name == "Pillars")
        #expect(active.isActive)
        let activeCount = try sections(of: model).flatMap(\.cards).filter(\.isActive).count
        #expect(activeCount == 1)
    }

    @Test func withNoRunNoCardIsActive() throws {
        #expect(try model(today: "2026-08-20").activeCard == .loaded(nil))
    }

    @Test func aReadThatFailsHasNoActiveCardToGive() throws {
        let today = try day("2026-08-20")
        let model = ProgramsModel(programs: Program.samples, storage: FailingStorage(store, failsReads: true)) { today }

        #expect(model.activeCard == .failed(StorageFailure(reason: "Failed()")))
    }

    @Test func theActiveCardShowsItsWeek() throws {
        try store.startRun(of: pillars.id, on: try day("2026-08-03"))

        let card = try activeCard(today: "2026-08-20")

        #expect(card.tag == "Week 3 of 11")
        #expect(card.blocks.map(\.names) == [["Hypertrophy", "Hyp"], ["Strength", "Str"], ["Peak"]])
        #expect(card.blocks.map(\.bars.count) == [5, 4, 2])
        let bars = card.blocks.flatMap(\.bars)
        #expect(bars.map(\.fill) == [.done, .done, .current] + Array(repeating: .upcoming, count: 8))
        #expect(bars.map(\.isDeload) == [4, 8].reduce(into: Array(repeating: false, count: 11)) { $0[$1] = true })
    }

    @Test func aCardSaysWhatTheProgramIs() throws {
        let cards = try #require(try sections(of: try model(today: "2026-08-20")).first?.cards)
        let summit = try #require(cards.first { $0.name == "Summit" })

        #expect(summit.eyebrow == "Strength · Advanced")
        #expect(summit.line == "Builds to a heavy single on each main lift.")
        #expect(summit.stats == [Stat(value: "12", label: "Weeks"), Stat(value: "4", label: "Days a week")])
    }

    @Test func theOtherProgramsAreNotMarkedWhileOneIsActive() throws {
        try store.startRun(of: pillars.id, on: try day("2026-08-03"))

        let others = try #require(try sections(of: try model(today: "2026-08-20")).last?.cards)

        #expect(others.allSatisfy { $0.tag == nil })
        #expect(others.flatMap(\.blocks).flatMap(\.bars).allSatisfy { $0.fill == .plain })
    }

    @Test func beforeItsFirstDayARunHasNoWeek() throws {
        try store.startRun(of: pillars.id, on: try day("2026-08-03"))

        let card = try activeCard(today: "2026-08-02")

        #expect(card.tag == nil)
        #expect(card.blocks.flatMap(\.bars).allSatisfy { $0.fill == .upcoming })
    }

    @Test func afterItsLastWeekARunHasNoWeek() throws {
        try store.startRun(of: pillars.id, on: try day("2026-08-03"))

        let card = try activeCard(today: "2026-10-19")

        #expect(card.tag == nil)
        #expect(card.blocks.flatMap(\.bars).allSatisfy { $0.fill == .done })
    }

    /// A run the build cannot place is not "no program": that would hide a program Ben is on.
    @Test func aRunOfAProgramThisBuildDoesNotHaveIsAFailure() throws {
        try store.startRun(of: "retired", on: try day("2026-08-03"))

        let model = try model(today: "2026-08-20")

        let reason = "The current run is of a program this build does not have: retired"
        #expect(model.content == .failed(StorageFailure(reason: reason)))
    }

    @Test func refreshFollowsTheDay() throws {
        try store.startRun(of: pillars.id, on: try day("2026-08-03"))
        var today = try day("2026-08-09")
        let model = ProgramsModel(programs: Program.samples, storage: store) { today }
        #expect(try sections(of: model).first?.cards.first?.tag == "Week 1 of 11")

        today = try day("2026-08-10")
        model.refresh()

        #expect(try sections(of: model).first?.cards.first?.tag == "Week 2 of 11")
    }

    @Test func refreshFollowsTheStore() throws {
        let model = try model(today: "2026-08-20")

        try store.startRun(of: pillars.id, on: try day("2026-08-03"))
        model.refresh()

        #expect(try sections(of: model).map(\.label) == ["Active", "All programs"])
    }

    @Test func theOnlyProgramBeingActiveLeavesNoAllPrograms() throws {
        try store.startRun(of: pillars.id, on: try day("2026-08-03"))
        let today = try day("2026-08-20")

        let model = ProgramsModel(programs: [pillars], storage: store) { today }

        #expect(try sections(of: model).map(\.label) == ["Active"])
    }

    /// A read that fails must never look like "no program": the phone has no console to say otherwise.
    @Test func aReadThatFailsIsShownAsAFailureNeverAsNoProgram() throws {
        let today = try day("2026-08-20")

        let model = ProgramsModel(programs: Program.samples, storage: FailingStorage(store, failsReads: true)) { today }

        #expect(model.content == .failed(StorageFailure(reason: "Failed()")))
    }

    @Test func aReadThatFailsLaterTakesTheProgramsOffTheScreen() throws {
        try store.startRun(of: pillars.id, on: try day("2026-08-03"))
        let today = try day("2026-08-20")
        let storage = FailingStorage(store)
        let model = ProgramsModel(programs: Program.samples, storage: storage) { today }
        #expect(try sections(of: model).map(\.label) == ["Active", "All programs"])

        storage.failsReads = true
        model.refresh()

        #expect(model.content == .failed(StorageFailure(reason: "Failed()")))
    }

    @Test func aReadThatWorksAgainBringsTheProgramsBack() throws {
        let today = try day("2026-08-20")
        let storage = FailingStorage(store, failsReads: true)
        let model = ProgramsModel(programs: Program.samples, storage: storage) { today }

        storage.failsReads = false
        model.refresh()

        #expect(try sections(of: model).map(\.label) == [nil])
    }

    /// What the model read, or a failed test when its read failed.
    private func sections(of model: ProgramsModel) throws -> [ProgramsSection] {
        switch model.content {
        case .loaded(let sections): return sections
        case .failed(let failure): throw NotLoaded(reason: failure.reason)
        }
    }

    private func model(today: String) throws -> ProgramsModel {
        let today = try day(today)
        return ProgramsModel(programs: Program.samples, storage: store) { today }
    }

    private func activeCard(today: String) throws -> ProgramCard {
        let sections = try sections(of: try model(today: today))
        #expect(sections.first?.label == "Active")
        return try #require(sections.first?.cards.first)
    }

    private func day(_ iso: String) throws -> Day {
        try #require(Day(iso: iso))
    }
}
