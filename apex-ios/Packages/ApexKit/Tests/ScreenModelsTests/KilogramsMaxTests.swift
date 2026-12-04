import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Set est. 1RM in kilograms (units plan U5c; issue 262, 4): the sheet is typed in the Weight setting's unit, and a
/// number typed in kilograms is kept as typed beside its pounds, as a set's is. The run is the sample Pillars from
/// Monday 2026-08-03; a back squat of 300 × 5 makes the sets' Now 350 lb, 158.8 kg.
struct KilogramsMaxTests: ProgressTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
        try fixture.store.setWeightUnit(.kilograms)
    }

    private func detail(_ storage: (any AppStorage)? = nil) throws -> ExerciseDetailModel {
        let squat = try #require(try Program.sample("pillars").mainLifts.first { $0.lift.id == "back-squat" }?.lift)
        return home(storage).programs.exerciseDetail(of: squat)
    }

    /// The sheet opened and ✓ with nothing typed: what it keeps.
    private func keptUnchanged() throws -> StatedMax {
        let model = try detail()
        model.openSetMax()
        model.settingMax?.save()
        return try #require(try fixture.store.statedMax(of: "back-squat"))
    }

    /// A number typed in kilograms, kept again without a change, keeps its kilograms and its pounds whole.
    @Test func aKilogramNumberKeptUnchangedKeepsBoth() throws {
        try fixture.store.setEstimatedMax(311.4, kilograms: 141.25, for: "back-squat")

        let kept = try keptUnchanged()

        #expect(kept.kilograms == 141.25 && kept.pounds == 311.4)
    }

    /// In pounds, his kilogram number kept without a change keeps its kilograms: nothing new was typed (the rule a
    /// set's weight follows, `Measures.holding`).
    @Test func inPoundsAKilogramNumberKeptUnchangedKeepsItsKilograms() throws {
        try fixture.store.setEstimatedMax(311.4, kilograms: 141.25, for: "back-squat")
        try fixture.store.setWeightUnit(.pounds)

        let kept = try keptUnchanged()

        #expect(kept.kilograms == 141.25 && kept.pounds == 311.4)
    }

    /// Opened on the sets' Now ("158.8") and kept as it is: their pounds, with no kilograms, since none was typed.
    @Test func theSetsNumberKeptUnchangedIsTheirPounds() throws {
        try squat(week: 1, on: "2026-08-03", 300)

        let kept = try keptUnchanged()

        #expect(kept.kilograms == nil && kept.pounds == 350)
    }

    /// The sheet and Edit exercise open whatever the page's read did: the setting is read on its own (a failed read
    /// of it is pounds, logged).
    @Test func bothOpenWhenThePagesReadFailed() throws {
        let storage = FailingStorage(fixture.store)
        storage.failsHistoryRead = true
        let model = try detail(storage)

        model.openSetMax()
        model.openEdit()

        #expect(model.settingMax?.unit == "kg")
        #expect(model.editing?.draft.steps.first?.title == "1.1 kg")
    }

    @Test func theSheetIsInKilograms() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        let model = try detail()

        model.openSetMax()

        let sheet = try #require(model.settingMax)
        #expect(sheet.unit == "kg")
        #expect(sheet.draft == "158.8")
        #expect(
            sheet.line
                == "From your sets it's 159 kg. Yours is used until you next log Back Squat; then your sets take over.")
    }

    /// 141.25 kg is kept as typed, and opens again as typed, never as its pounds made back into "141.3".
    @Test func aNumberTypedInKilogramsIsKeptAsTyped() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        let model = try detail()
        model.openSetMax()
        model.settingMax?.draft = "141.25"

        model.settingMax?.save()

        let stated = try #require(try fixture.store.statedMax(of: "back-squat"))
        #expect(stated.kilograms == 141.25)
        #expect(stated.pounds == 141.25 / 0.453_592_37)
        model.openSetMax()
        #expect(model.settingMax?.draft == "141.25")
    }

    /// The table's 10,000 lb: 4536 kg is past it, so no number.
    @Test func aNumberPastTheTableIsNone() throws {
        let model = try detail()
        model.openSetMax()

        model.settingMax?.draft = "4536"

        #expect(model.settingMax?.canSave == false)
    }

    /// Typed in pounds after, it holds no kilograms.
    @Test func typedAgainInPoundsItLosesTheKilograms() throws {
        try fixture.store.setEstimatedMax(311.4, kilograms: 141.25, for: "back-squat")
        try fixture.store.setWeightUnit(.pounds)
        let model = try detail()
        model.openSetMax()
        model.settingMax?.draft = "315"

        model.settingMax?.save()

        #expect(
            try fixture.store.statedMax(of: "back-squat")
                == StatedMax(
                    pounds: 315, stated: try #require(try fixture.store.statedMax(of: "back-squat")?.stated)))
    }

    /// Start's ask is typed in the setting too.
    @Test func startAsksInKilograms() throws {
        let store = try Store(.inMemory)
        try store.setWeightUnit(.kilograms)
        for lift in ["bench-press", "deadlift", "overhead-press"] { try store.setEstimatedMax(225, for: lift) }
        let today = try #require(Day(iso: "2026-08-20"))
        let programs = ProgramsModel(programs: Program.samples, storage: store) { today }
        let model = try #require(programs.preview(of: "summit") {})
        model.start()
        #expect(model.asking?.unit == "kg")

        model.asking?.draft = "140"
        model.asking?.save()

        #expect(try store.statedMax(of: "back-squat")?.kilograms == 140)
    }

    /// The progression step's segments say what each adds, in the setting (NEEDS BEN 3): kept in pounds, as the
    /// table's 2.5, 5 and 10 lb.
    @Test func theProgressionStepIsWrittenInKilograms() {
        let kilograms = Measures(Units(weight: .kilograms, distance: .miles))
        let draft = ExerciseDraft(measures: kilograms)

        #expect(draft.steps.map(\.title) == ["1.1 kg", "2.3 kg", "4.5 kg"])
        #expect(draft.steps.map(\.value) == [2.5, 5, 10])
        #expect(ExerciseDraft(measures: .standard).steps.map(\.title) == ["2.5 lb", "5 lb", "10 lb"])
    }
}
