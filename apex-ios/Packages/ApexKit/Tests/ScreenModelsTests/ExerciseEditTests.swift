import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Edit exercise (APEX README, "Editing an exercise"; plan 2026-12-02-exercise-detail, PR 5): the sheet opens on the
/// exercise as it is, ✓ keeps the whole form, and every screen then names and classifies it as edited, through the
/// one catalog. The run is the sample Pillars from Monday 2026-08-03, seen on Thursday 2026-08-20.
struct ExerciseEditTests: ProgressTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
    }

    private func squat() throws -> Exercise {
        try #require(try Program.sample("pillars").mainLifts.first { $0.lift.id == "back-squat" }?.lift)
    }

    private func detail(_ storage: (any AppStorage)? = nil) throws -> ExerciseDetailModel {
        home(storage).programs.exerciseDetail(of: try squat())
    }

    private func highBar(liftType: LiftType = .automatic) -> ExerciseFields {
        ExerciseFields(
            name: "High-Bar Squat",
            muscles: [.quads, .glutes],
            equipment: .barbell,
            liftType: liftType,
            progressionStep: 10,
            note: "Heels on the wedge"
        )
    }

    @Test func theSheetOpensOnTheExerciseAsItIs() throws {
        let model = try detail()
        model.openEdit()
        let draft = try #require(model.editing?.draft)
        #expect(draft.name == "Back Squat" && draft.liftType == .automatic && draft.progressionStep == 5)
        #expect(draft.steps.map(\.title) == ["2.5 lb", "5 lb", "10 lb"])
        #expect(model.editing?.typeLine == "Pillars treats this as a main lift.")
    }

    @Test func liftTypesLineSaysWhatEachChoiceMeans() throws {
        let model = try detail()
        model.openEdit()
        let edit = try #require(model.editing)
        edit.draft.liftType = .mainLift
        #expect(edit.typeLine == "Always a main lift, whatever the program.")
        edit.draft.liftType = .accessory
        #expect(edit.typeLine == "Always an accessory, whatever the program.")
    }

    @Test func aTimedExercisesStepIsInSeconds() throws {
        let plank = Exercise(id: "copenhagen-plank", name: "Copenhagen Plank", countedBy: .time(clock: .hold))
        let model = home().programs.exerciseDetail(of: plank)
        model.openEdit()
        #expect(model.editing?.draft.steps.map(\.title) == ["5 sec", "10 sec", "15 sec"])
        #expect(model.editing?.typeLine == "Pillars treats this as an accessory.")
    }

    @Test func savedThePageIsTheEditsAtOnceAndTheSheetCloses() throws {
        let model = try detail()
        model.openEdit()
        let edit = try #require(model.editing)
        edit.draft.name = " High-Bar Squat "
        edit.draft.toggle(.hamstrings)
        edit.draft.equipment = .dumbbell
        edit.draft.note = "Heels on the wedge"
        edit.save()
        #expect(model.editing == nil)
        #expect(model.title == "High-Bar Squat")
        #expect(model.subheader == "Legs · Dumbbell")
        #expect(model.note == "Heels on the wedge")
        #expect(try fixture.store.exercises().edited["back-squat"]?.name == "High-Bar Squat")
    }

    @Test func aBlankNameKeepsNothing() throws {
        let model = try detail()
        model.openEdit()
        let edit = try #require(model.editing)
        edit.draft.name = "  "
        edit.save()
        #expect(model.editing != nil)
        #expect(try fixture.store.exercises().edited.isEmpty)
    }

    @Test func aWriteThatFailsIsSaidOverTheSheetWhichStays() throws {
        let failing = FailingStorage(fixture.store)
        let model = try detail(failing)
        model.openEdit()
        failing.failsWrites = true
        let edit = try #require(model.editing)
        edit.save()
        #expect(edit.failure != nil)
        #expect(model.editing != nil && model.title == "Back Squat")
    }

    @Test func liftTypeDecidesTheGraphWhateverTheProgram() throws {
        try squat(week: 1, on: "2026-08-03", 300, rpe: 7)
        #expect(try #require(pageOf(try detail())).isMainLift)
        try fixture.store.edit("back-squat", to: highBar(liftType: .accessory))
        #expect(try #require(pageOf(try detail())).isMainLift == false)
        try fixture.store.edit("back-squat", to: highBar(liftType: .mainLift))
        #expect(try #require(pageOf(try detail())).isMainLift)
    }

    private func pageOf(_ model: ExerciseDetailModel) -> ExerciseDetailPage? {
        if case .loaded(let page) = model.page { page } else { nil }
    }

    @Test func everyScreenNamesTheExerciseAsEdited() throws {
        try squat(week: 1, on: "2026-08-03", 300, rpe: 7)
        try fixture.store.edit("back-squat", to: highBar())
        let home = home()
        // Exercise detail, however it was opened (with the program's exercise, as written).
        #expect(home.programs.exerciseDetail(of: try squat()).title == "High-Bar Squat")
        // History and Session detail: the workout's exercises.
        let history = home.programs.history()
        history.appear()
        guard case .loaded(let entries) = history.entries else { throw NoPage(page: "history") }
        #expect(entries.first?.trained.map(\.name).contains("High-Bar Squat") == true)
        #expect(entries.first?.session.exercises.contains { $0.exercise.name == "Back Squat" } == false)
        // Progress's lift tiles.
        let tiles = try page(model()).lifts
        #expect(tiles.contains { $0.name == "High-Bar Squat" } && !tiles.contains { $0.name == "Back Squat" })
    }

    @Test func anEditMadeWhileHomeIsOpenReachesItsNextRead() throws {
        let home = home()
        try fixture.store.edit("back-squat", to: highBar())
        home.refresh()
        let tiles = try page(model()).lifts
        #expect(tiles.contains { $0.name == "High-Bar Squat" })
    }
}
