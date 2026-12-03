import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The preview's tab, its Progression and its sheets, against the real store in memory. Summit and its est. 1RMs
/// are the preview demo's.
struct ProgramPreviewProgressionTests {
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    @Test func aPreviewOpensOnWeeksWithNoSheet() throws {
        let model = try preview()

        #expect(model.content.tab == .weeks)
        #expect(model.content.sheet == nil)
        #expect(ProgramTab.allCases.map(\.title) == ["Weeks", "Progression"])
    }

    @Test func progressionReadsInPoundsFromTheStoredMaxes() throws {
        try store.setEstimatedMax(368, for: "back-squat")
        let model = try preview()

        guard case .loaded(let progression) = model.content.progression else {
            Issue.record("Progression was not read: \(model.content.progression)")
            return
        }
        #expect(progression == ProgramProgression(of: try .sample("summit"), maxes: ["back-squat": 368]))
        #expect(progression.lifts.first?.line == "5×5 · 260 lb → 3×2 · 340 lb")
    }

    /// In kilograms: 70% of 368 lb is 116.8 kg, 117.5 kg; 92.5% is 154.4 kg, 155 kg; the est. 1RM 166.9 kg, 167 kg
    /// (units plan, U3).
    @Test func progressionAndTheLiftSheetReadInTheWeightSetting() throws {
        try store.setEstimatedMax(368, for: "back-squat")
        try store.setWeightUnit(.kilograms)
        let model = try preview()

        guard case .loaded(let progression) = model.content.progression else {
            Issue.record("Progression was not read: \(model.content.progression)")
            return
        }
        #expect(progression.lifts.first?.line == "5×5 · 117.5 kg → 3×2 · 155 kg")
        model.content.open(lift: "back-squat")
        guard case .lift(let plan) = model.content.sheet else {
            Issue.record("The lift's sheet did not open")
            return
        }
        #expect(plan.line == "In Summit · from your est. 1RM 167 kg")
        #expect(plan.blocks.first?.rows.first?.value == "117.5 kg")
    }

    @Test func withNoStoredMaxProgressionReadsInPercentages() throws {
        #expect(try preview().content.progression == .loaded(ProgramProgression(of: try .sample("summit"), maxes: [:])))
    }

    /// Review focus: a read that fails is a failure on the screen, never "no est. 1RM". Weeks and Start do not
    /// come from that read, so they stay.
    @Test func aReadOfTheMaxesThatFailsIsShownAsAFailureNeverAsNoMax() throws {
        let storage = FailingStorage(store)
        let programs = ProgramsModel(programs: Program.samples, storage: storage) { .fixed }
        storage.failsReads = true
        let model = try #require(programs.preview(of: "summit") {})

        #expect(model.content.progression == .failed(StorageFailure(reason: "Failed()")))
        #expect(model.content.blocks.count == 4)

        model.content.open(lift: "back-squat")
        #expect(model.content.sheet == nil)

        storage.failsReads = false
        try store.stateEveryMainLift(of: "summit")
        model.start()
        #expect(try store.currentRun()?.programID == "summit")
    }

    /// A lift's sheet reads in what its row reads in: both come from the one read.
    @Test func aLiftOpensItsSheet() throws {
        try store.setEstimatedMax(368, for: "back-squat")
        let model = try preview()
        let summit = try Program.sample("summit")

        model.content.open(lift: "back-squat")
        #expect(model.content.sheet == .lift(LiftPlan(of: summit.mainLifts[0], in: summit, max: 368)))
        #expect(model.content.sheet?.id == "lift.back-squat")

        model.content.open(lift: "bench-press")
        #expect(model.content.sheet == .lift(LiftPlan(of: summit.mainLifts[1], in: summit, max: nil)))
    }

    /// A max stored after the preview opened does not split a row from its sheet.
    @Test func aSheetReadsWhatItsRowRead() throws {
        let model = try preview()
        let summit = try Program.sample("summit")
        try store.setEstimatedMax(368, for: "back-squat")

        model.content.open(lift: "back-squat")

        #expect(model.content.sheet == .lift(LiftPlan(of: summit.mainLifts[0], in: summit, max: nil)))
    }

    @Test func aLiftTheProgramDoesNotTrainOpensNothing() throws {
        let model = try preview()

        model.content.open(lift: "zercher-squat")

        #expect(model.content.sheet == nil)
    }

    @Test func aBlockOpensItsPlan() throws {
        let model = try preview()

        model.content.open(block: 1)

        #expect(model.content.sheet == .block(try #require(BlockPlan(ofBlock: 1, in: try .sample("summit")))))
        #expect(model.content.sheet?.id == "block.1")
    }

    @Test func aBlockTheProgramDoesNotHaveOpensNothing() throws {
        let model = try preview()

        model.content.open(block: 4)

        #expect(model.content.sheet == nil)
    }

    private func preview() throws -> ProgramPreviewModel {
        let programs = ProgramsModel(programs: Program.samples, storage: store) { .fixed }
        return try #require(programs.preview(of: "summit") {})
    }
}

extension Day {
    /// The day the mocks are drawn on.
    fileprivate static var fixed: Day {
        guard let day = Day(iso: "2026-08-20") else { preconditionFailure("2026-08-20 is a day") }
        return day
    }
}
