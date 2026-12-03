import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// What a program's screen shows under its top card, with a run: the overview demo's Pillars on Thursday
/// 2026-08-20, against the real store in memory. The same with no run is the preview's
/// (`ProgramPreviewModelTests`, `ProgramPreviewProgressionTests`).
struct ProgramContentModelTests {
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    @Test func thisWeekListsTheWeekTheRunIsIn() throws {
        let content = try content()

        let thisWeek = try #require(content.thisWeek)
        #expect(thisWeek.map(\.day) == ["Mon 17", "Tue 18", "Thu 20", "Fri 21", "Sat 22"])
        #expect(thisWeek.map(\.note) == [nil, nil, "Today", nil, nil])
        #expect(thisWeek == content.blocks.flatMap(\.weeks)[2].sessions)
    }

    /// Review focus: a run before its first day or past its last week has no week to list.
    @Test(arguments: ["2026-08-02", "2026-10-19"])
    func outsideTheRunsWeeksThereIsNoThisWeek(iso: String) throws {
        let content = try content(on: iso)

        #expect(content.thisWeek == nil)
        #expect(content.blocks.flatMap(\.weeks).count == 11)
    }

    @Test func withNoRunThereIsNoThisWeekAndTheFirstWeekIsOpen() throws {
        let content = ProgramContentModel(program: try .sample("pillars"), storage: store)

        #expect(content.thisWeek == nil)
        #expect(content.openWeeks == [1])
        #expect(content.blockRows.map(\.line) == ["Weeks 1–5", "Weeks 6–9", "Weeks 10–11"])
        #expect(content.blockRows.allSatisfy { !$0.isCurrent })
    }

    /// This week is already listed above the blocks, so no week starts open under it.
    @Test func withARunNoWeekIsOpenAtFirst() throws {
        let content = try content()

        #expect(content.openWeeks.isEmpty)
        content.toggle(week: 4)
        #expect(content.openWeeks == [4])
    }

    @Test func theBlocksRowsSayWhereEachStands() throws {
        let rows = try content().blockRows

        #expect(rows.map(\.name) == ["Hypertrophy", "Strength", "Peak"])
        #expect(rows.map(\.line) == ["Week 3 of 5 · 0 of 25 sessions", "Starts Sep 7", "Starts Oct 5"])
        #expect(rows.map(\.isCurrent) == [true, false, false])
    }

    @Test func progressionIsTheRuns() throws {
        try store.setEstimatedMax(368, for: "back-squat")
        let content = try content()

        #expect(
            content.progression
                == .loaded(
                    ProgramProgression(of: try .sample("pillars"), maxes: ["back-squat": 368], progress: try .pillars())
                ))
    }

    /// With a run, the week's line reads in the Weight setting too (units plan, U3).
    @Test func theRunsProgressionReadsInTheWeightSetting() throws {
        try store.setEstimatedMax(368, for: "back-squat")
        try store.setWeightUnit(.kilograms)
        let content = try content()

        guard case .loaded(let progression) = content.progression, let line = progression.lifts.first?.line else {
            Issue.record("Progression was not read: \(content.progression)")
            return
        }
        #expect(line == "This week 4×7 · 117.5 kg")
    }

    /// A session's preview from Weeks plans in the Weight setting too, with a run and with none (week 3's Back
    /// Squat: 70.5% of 368 lb, 117.5 kg).
    @Test func aSessionsPreviewFromWeeksPlansInTheWeightSetting() throws {
        try store.setEstimatedMax(368, for: "back-squat")
        try store.setWeightUnit(.kilograms)
        for content in [try content(), ProgramContentModel(program: try .sample("pillars"), storage: store)] {
            #expect(try amounts(inWeek: 3, of: content).contains("4 × 7 · 117.5 kg"))
        }
    }

    /// A read of the units that fails leaves Progression in pounds, never a failure: its weights are still true.
    @Test func aReadOfTheUnitsThatFailsLeavesProgressionInPounds() throws {
        try store.setEstimatedMax(368, for: "back-squat")
        let storage = FailingStorage(store)
        storage.failsUnitsRead = true
        let content = ProgramContentModel(program: try .sample("pillars"), storage: storage, progress: try .pillars())

        guard case .loaded(let progression) = content.progression else {
            Issue.record("Progression failed with the units: \(content.progression)")
            return
        }
        #expect(progression.lifts.first?.line == "This week 4×7 · 260 lb")
    }

    /// Every row's amount in the previews of week `number`'s sessions.
    private func amounts(inWeek number: Int, of content: ProgramContentModel) throws -> [String] {
        var shown: [SessionPreview] = []
        content.showSession = { shown.append($0) }
        for index in 0..<5 { content.open(session: SessionLine.ID(week: number, index: index)) }
        return shown.flatMap { preview -> [String] in
            guard case .loaded(let plan) = preview.plan else { return [] }
            return plan.sections.flatMap(\.groups).flatMap { group -> [PlanRow] in
                switch group {
                case .rows(let rows): rows
                case .superset(_, let rows): rows
                }
            }.map(\.amount)
        }
    }

    /// Review focus: a read that fails is a failure where Progression's lifts would be, never "no est. 1RM". What
    /// does not come from that read stays.
    @Test func aReadOfTheMaxesThatFailsLeavesWeeksAndTheBlocksRows() throws {
        let storage = FailingStorage(store, failsReads: true)
        let content = ProgramContentModel(program: try .sample("pillars"), storage: storage, progress: try .pillars())

        #expect(content.progression == .failed(StorageFailure(reason: "Failed()")))
        #expect(content.thisWeek?.count == 5)
        #expect(content.blocks.count == 3)
        #expect(content.blockRows.count == 3)

        content.open(lift: "back-squat")
        #expect(content.sheet == nil)
    }

    @Test func aLiftsSheetAndABlocksPlanAreTheRuns() throws {
        try store.setEstimatedMax(368, for: "back-squat")
        let pillars = try Program.sample("pillars")
        let content = try content()

        content.open(lift: "back-squat")
        #expect(
            content.sheet == .lift(LiftPlan(of: pillars.mainLifts[0], in: pillars, max: 368, progress: try .pillars())))

        content.open(block: 1)
        #expect(content.sheet == .block(try #require(BlockPlan(ofBlock: 1, in: pillars, progress: try .pillars()))))
    }

    /// The block the run is in counts its sessions done, whatever weeks they are in (the overview demo's "Week 3 of
    /// 5 · 12 of 25 sessions"); a block ahead or behind says only when it starts or ended. This week says how many of
    /// its sessions are done ("2 of 5 done").
    @Test func theBlockTheRunIsInAndThisWeekCountWhatIsDone() throws {
        let done =
            (0..<5).flatMap { [(week: 1, index: $0), (week: 2, index: $0)] }
            + [(week: 3, index: 0), (week: 3, index: 1), (week: 6, index: 0)]
        let content = ProgramContentModel(
            program: try .sample("pillars"), storage: store, progress: try .pillars(done: done))

        #expect(content.blockRows.map(\.line) == ["Week 3 of 5 · 12 of 25 sessions", "Starts Sep 7", "Starts Oct 5"])
        #expect(content.thisWeekNote == "2 of 5 done")
    }

    /// Review focus: the day changes under an open screen. What depends on the day follows; what the person chose
    /// (the tab, the open weeks) stays.
    @Test func shownOnALaterDayItMovesTodayAndKeepsTheTabAndTheOpenWeeks() throws {
        let content = try content()
        content.tab = .progression
        content.toggle(week: 5)

        content.show(try .pillars(on: "2026-08-24"))

        #expect(content.thisWeek?.map(\.day) == ["Mon 24", "Tue 25", "Thu 27", "Fri 28", "Sat 29"])
        #expect(content.thisWeek?.map(\.note) == ["Today", nil, nil, nil, nil])
        #expect(content.blockRows.first?.line == "Week 4 of 5 · 0 of 25 sessions")
        #expect(content.tab == .progression)
        #expect(content.openWeeks == [5])
    }

    /// Review focus: the day changes under an open sheet too. It is made again for the new day, or it would keep
    /// last week tinted over a page that has moved on.
    @Test func anOpenSheetIsShownOnTheLaterDayToo() throws {
        try store.setEstimatedMax(368, for: "back-squat")
        let pillars = try Program.sample("pillars")
        let later = try RunProgress.pillars(on: "2026-08-24")
        let content = try content()

        content.open(lift: "back-squat")
        content.show(later)
        #expect(content.sheet == .lift(LiftPlan(of: pillars.mainLifts[0], in: pillars, max: 368, progress: later)))

        content.open(block: 0)
        #expect(content.sheet == .block(try #require(BlockPlan(ofBlock: 0, in: pillars, progress: later))))
        let stillLater = try RunProgress.pillars(on: "2026-09-07")
        content.show(stillLater)
        #expect(content.sheet == .block(try #require(BlockPlan(ofBlock: 0, in: pillars, progress: stillLater))))
    }

    @Test func withNoSheetOpenALaterDayOpensNone() throws {
        let content = try content()

        content.show(try .pillars(on: "2026-08-24"))

        #expect(content.sheet == nil)
    }

    private func content(on iso: String = "2026-08-20") throws -> ProgramContentModel {
        ProgramContentModel(program: try .sample("pillars"), storage: store, progress: try .pillars(on: iso))
    }
}
