import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// All exercises (design/export/app/exercises.dc.html; exercises-decisions; plan 2026-12-02-all-exercises): every
/// exercise not archived, A–Z under its letter, its last day and best, the search and the filter. The run is the
/// sample Pillars from Monday 2026-08-03, seen on Thursday 2026-08-20 unless a test says otherwise.
struct AllExercisesModelTests: ProgressTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
    }

    private func model(_ storage: (any AppStorage)? = nil) -> AllExercisesModel {
        home(storage).programs.allExercises()
    }

    private func rows(_ model: AllExercisesModel) -> [ExerciseRow] { model.sections.flatMap(\.rows) }

    private func row(_ id: String, _ model: AllExercisesModel) throws -> ExerciseRow {
        try #require(rows(model).first { $0.id == id })
    }

    @Test func everyExerciseOfTheLibraryAndTheProgramsIsListedAToZUnderItsLetter() throws {
        let model = model()
        let names = rows(model).map(\.name)
        let programs = Set(Program.samples.flatMap { $0.sessions.flatMap(\.exercises).map(\.exercise.id) })

        #expect(Set(rows(model).map(\.id)) == programs.union(ExerciseLibrary.all.map(\.id)))
        #expect(
            names.filter { $0.first?.isLetter == true }
                == names.filter { $0.first?.isLetter == true }
                .sorted { $0.lowercased() < $1.lowercased() })
        for section in model.sections where section.letter != "#" {
            #expect(section.rows.allSatisfy { $0.name.uppercased().hasPrefix(section.letter) })
        }
        #expect(Set(model.sections.map(\.letter)).count == model.sections.count)
    }

    @Test func aRowSaysTheLastDayItWasLoggedAndItsHeaviestWeight() throws {
        try squat(week: 1, on: "2026-08-05", 300)
        try squat(week: 2, on: "2026-08-17", 285)
        let model = model()

        #expect(try row("back-squat", model).line == "Mon")
        #expect(try row("back-squat", model).best == ExerciseRow.Best(value: "300", unit: "lb"))
        let others = rows(model).filter { $0.id != "back-squat" }
        #expect(!others.isEmpty && others.allSatisfy { $0.line == "Not logged yet" && $0.best == nil })
    }

    @Test func theDayIsTodayAWeekdayOrTheDate() throws {
        let today = day("2026-08-20")
        #expect(ExerciseFigures.written(today, today: today) == "Today")
        #expect(ExerciseFigures.written(day("2026-08-14"), today: today) == "Fri")
        #expect(ExerciseFigures.written(day("2026-08-13"), today: today) == "Aug 13")
    }

    @Test func aBestWithNoWeightIsTheMostRepsThenTheLongestTimeThenTheLongestDistance() {
        #expect(
            ExerciseFigures.best(of: [SetValues(reps: 12), SetValues(reps: 15)], in: .standard)
                == .init(value: "15", unit: "reps"))
        #expect(
            ExerciseFigures.best(of: [SetValues(seconds: 45), SetValues(seconds: 30)], in: .standard)
                == .init(value: "0:45", unit: nil))
        #expect(ExerciseFigures.best(of: [SetValues(meters: 250)], in: .standard) == .init(value: "250", unit: "m"))
        #expect(
            ExerciseFigures.best(of: [SetValues(pounds: 162.5, reps: 3)], in: .standard)
                == .init(value: "162.5", unit: "lb"))
        #expect(ExerciseFigures.best(of: [], in: .standard) == nil)
    }

    @Test func anAddedExerciseIsListedAndAnArchivedOneIsNot() throws {
        let id = try fixture.store.add(ExerciseFields(name: "Pec Deck", muscles: [.chest], equipment: .machine))
        try fixture.store.archive("back-squat", on: day("2026-08-19"))
        let model = model()

        #expect(try row(id, model).line == "Not logged yet")
        #expect(!rows(model).contains { $0.id == "back-squat" })
        guard case .loaded(let page) = model.page else { throw NoPage(page: "\(model.page)") }
        #expect(page.archivedCount == 1)
    }

    @Test func withNothingArchivedThereIsNoArchivedRow() throws {
        guard case .loaded(let page) = model().page else { throw NoPage(page: "") }
        #expect(page.archivedCount == nil)
    }

    @Test func theSearchMatchesTheNameIgnoringCase() throws {
        let model = model()
        model.search = "SQUAT"
        #expect(!rows(model).isEmpty)
        #expect(rows(model).allSatisfy { $0.name.lowercased().contains("squat") })
        model.search = "nothing like this"
        #expect(model.sections.isEmpty)
    }

    @Test func theFilterKeepsWhatPassesAllThreeRollers() throws {
        let model = model()
        model.filter = ExerciseFilter(bodyPart: .legs, equipment: .barbell, kind: .mainLift)
        #expect(model.filter.isOn)
        #expect(rows(model).contains { $0.id == "back-squat" })
        #expect(!rows(model).contains { $0.id == "bench-press" })
        model.filter = ExerciseFilter(kind: .accessory)
        #expect(!rows(model).contains { $0.id == "back-squat" })
        model.filter = ExerciseFilter()
        #expect(!model.filter.isOn)
    }

    @Test func aWriteIsReadWhenNextShown() throws {
        let model = model()
        let id = try fixture.store.add(ExerciseFields(name: "Pec Deck"))
        #expect(!rows(model).contains { $0.id == id })
        model.storageChanged()
        model.appear()
        #expect(rows(model).contains { $0.id == id })
    }

    @Test func aFailedReadIsShownNotAnEmptyList() throws {
        let model = model(FailingStorage(fixture.store, failsReads: true))
        guard case .failed = model.page else {
            Issue.record("expected .failed, got \(model.page)")
            return
        }
        #expect(model.sections.isEmpty)
    }

    @Test func progressPushesItAndTellsItWhenStorageChanged() throws {
        let progress = home().programs.progress()
        progress.openAllExercises()
        guard case .allExercises(let model)? = progress.path.first else {
            Issue.record("nothing pushed: \(progress.path)")
            return
        }
        let id = try fixture.store.add(ExerciseFields(name: "Pec Deck"))
        progress.storageChanged()
        model.appear()
        #expect(rows(model).contains { $0.id == id })
    }

    @Test func theArchivedPageListsEachArchivedOneAToZWithTheDayAndItsBest() throws {
        try squat(week: 1, on: "2026-08-05", 300)
        try fixture.store.archive("back-squat", on: day("2026-07-02"))
        try fixture.store.archive(try fixture.store.add(ExerciseFields(name: "Deadlift")), on: day("2026-08-19"))
        let model = model()

        #expect(model.archived.map(\.name) == ["Back Squat", "Deadlift"])
        #expect(model.archived.map(\.line) == ["Archived Jul 2", "Archived Aug 19"])
        #expect(model.archived.first?.best == ExerciseRow.Best(value: "300", unit: "lb"))
    }

    @Test func unarchiveBringsItBackToTheListAtOnce() throws {
        try fixture.store.archive("back-squat", on: day("2026-08-19"))
        let model = model()
        model.unarchive("back-squat")

        #expect(model.archived.isEmpty)
        #expect(rows(model).contains { $0.id == "back-squat" })
        #expect(try fixture.store.exercises().archived.isEmpty)
    }

    @Test func aFailedUnarchiveIsSaidAndTheRowStays() throws {
        try fixture.store.archive("back-squat", on: day("2026-08-19"))
        let model = model(FailingStorage(fixture.store, failsWrites: true))
        model.unarchive("back-squat")

        #expect(model.writeFailure != nil)
        #expect(model.archived.map(\.id) == ["back-squat"])
    }

    @Test func aRowOpensItsExerciseDetailOnProgressAndTheArchivedRowItsScreen() throws {
        let progress = home().programs.progress()
        progress.openAllExercises()
        guard case .allExercises(let model)? = progress.path.first else {
            Issue.record("nothing pushed: \(progress.path)")
            return
        }
        model.open("back-squat")
        guard case .exercise(_, nil)? = progress.path.last else {
            Issue.record("no Exercise detail: \(progress.path)")
            return
        }
        progress.path = [.allExercises(model)]
        model.openArchived()
        guard case .archivedExercises(let archived)? = progress.path.last else {
            Issue.record("no Archived screen: \(progress.path)")
            return
        }
        #expect(archived === model)
    }
}
