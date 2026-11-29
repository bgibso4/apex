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

        #expect(model.tab == .weeks)
        #expect(model.sheet == nil)
        #expect(PreviewTab.allCases.map(\.title) == ["Weeks", "Progression"])
    }

    @Test func progressionReadsInPoundsFromTheStoredMaxes() throws {
        try store.setEstimatedMax(368, for: "back-squat")
        let model = try preview()

        guard case .loaded(let progression) = model.progression else {
            Issue.record("Progression was not read: \(model.progression)")
            return
        }
        #expect(progression == PreviewProgression(of: try .sample("summit"), maxes: ["back-squat": 368]))
        #expect(progression.lifts.first?.line == "5×5 · 260 lb → 3×2 · 340 lb")
    }

    @Test func withNoStoredMaxProgressionReadsInPercentages() throws {
        #expect(try preview().progression == .loaded(PreviewProgression(of: try .sample("summit"), maxes: [:])))
    }

    /// Review focus: a read that fails is a failure on the screen, never "no est. 1RM". Weeks and Start do not
    /// come from that read, so they stay.
    @Test func aReadOfTheMaxesThatFailsIsShownAsAFailureNeverAsNoMax() throws {
        let storage = FailingStorage(store)
        let programs = ProgramsModel(programs: Program.samples, storage: storage) { .fixed }
        storage.failsReads = true
        let model = try #require(programs.preview(of: "summit") {})

        #expect(model.progression == .failed(StorageFailure(reason: "Failed()")))
        #expect(model.blocks.count == 4)

        model.open(lift: "back-squat")
        #expect(model.sheet == nil)

        storage.failsReads = false
        model.start()
        #expect(try store.currentRun()?.programID == "summit")
    }

    /// A lift's sheet reads in what its row reads in: both come from the one read.
    @Test func aLiftOpensItsSheet() throws {
        try store.setEstimatedMax(368, for: "back-squat")
        let model = try preview()
        let summit = try Program.sample("summit")

        model.open(lift: "back-squat")
        #expect(model.sheet == .lift(LiftPlan(of: summit.mainLifts[0], in: summit, max: 368)))
        #expect(model.sheet?.id == "lift.back-squat")

        model.open(lift: "bench-press")
        #expect(model.sheet == .lift(LiftPlan(of: summit.mainLifts[1], in: summit, max: nil)))
    }

    /// A max stored after the preview opened does not split a row from its sheet.
    @Test func aSheetReadsWhatItsRowRead() throws {
        let model = try preview()
        let summit = try Program.sample("summit")
        try store.setEstimatedMax(368, for: "back-squat")

        model.open(lift: "back-squat")

        #expect(model.sheet == .lift(LiftPlan(of: summit.mainLifts[0], in: summit, max: nil)))
    }

    @Test func aLiftTheProgramDoesNotTrainOpensNothing() throws {
        let model = try preview()

        model.open(lift: "zercher-squat")

        #expect(model.sheet == nil)
    }

    @Test func aBlockOpensItsPlan() throws {
        let model = try preview()

        model.open(block: 1)

        #expect(model.sheet == .block(try #require(BlockPlan(ofBlock: 1, in: try .sample("summit")))))
        #expect(model.sheet?.id == "block.1")
    }

    @Test func aBlockTheProgramDoesNotHaveOpensNothing() throws {
        let model = try preview()

        model.open(block: 4)

        #expect(model.sheet == nil)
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
