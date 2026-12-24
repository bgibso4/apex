import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// An edit reaches screens already open (plan 2026-12-02-exercise-detail, PR 5's review): the live workout and a
/// History pushed before it, at the read after the write. Against the real store in memory (`LiveFixture`).
struct ExerciseEditOpenScreensTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private func renamed(_ name: String, liftType: LiftType = .automatic) -> ExerciseFields {
        ExerciseFields(name: name, muscles: [.lats, .upperBack], equipment: .barbell, liftType: liftType)
    }

    @Test func theLiveWorkoutsCardIsNamedAsEditedAtTheNextRead() throws {
        let (app, live) = try fixture.started()

        try fixture.store.edit("barbell-row", to: renamed("Pendlay Row"))
        app.refresh()

        #expect(live.cards.contains { $0.card.name == "Pendlay Row" })
        #expect(!live.cards.contains { $0.card.name == "Barbell Row" })
    }

    @Test func aHistoryAlreadyOpenNamesTheExerciseAsEdited() throws {
        try fixture.lastWeek(["barbell-row": [1: SetValues(pounds: 160, reps: 8)]], ratings: ["barbell-row": 8])
        let app = try fixture.app()
        let history = app.home.programs.history()
        history.appear()

        try fixture.store.edit("barbell-row", to: renamed("Pendlay Row"))
        app.refresh()
        history.storageChanged()
        history.appear()

        guard case .loaded(let entries) = history.entries else { throw NoPage(page: "history") }
        let names = entries.flatMap { $0.trained.map(\.name) }
        #expect(names.contains("Pendlay Row") && !names.contains("Barbell Row"))
    }
}

/// An edit of a library exercise the workout's program does not hold (issue 449): the live card, History and
/// Session detail read it from the catalogue, as every other screen does, not from the library as written.
struct ExerciseEditOutsideTheProgramTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private static let edited = ExerciseFields(name: "Low Cable Fly", muscles: [.chest], equipment: .cable)

    /// Today's workout with the library's Cable Fly added (Pillars holds none), then Cable Fly edited.
    private func addedThenEdited() throws -> (AppModel, LiveWorkoutModel) {
        let (app, live) = try fixture.started()
        live.openAdd()
        live.pickRow("cable-fly")
        live.addPicked(next: false)
        #expect(live.cards.contains { $0.card.name == "Cable Fly" })
        try fixture.store.edit("cable-fly", to: Self.edited)
        app.refresh()
        return (app, live)
    }

    @Test func theLiveCardShowsTheEdit() throws {
        let (_, live) = try addedThenEdited()

        #expect(live.cards.contains { $0.card.name == "Low Cable Fly" })
        #expect(!live.cards.contains { $0.card.name == "Cable Fly" })
    }

    @Test func historyAndSessionDetailShowTheEdit() throws {
        let (app, _) = try addedThenEdited()
        try fixture.store.logSet(
            exerciseID: "cable-fly", number: 1, values: SetValues(pounds: 40, reps: 12), at: fixture.clock.now, in: .gmt
        )
        try fixture.store.finishWorkout(at: fixture.clock.now.addingTimeInterval(3600))
        app.refresh()

        app.home.openHistory()
        guard case .history(let history) = app.home.path.last else { throw NoPage(page: "history") }
        guard case .loaded(let entries) = history.entries else { throw NoPage(page: "history") }
        let names = entries.flatMap { $0.trained.map(\.name) }
        #expect(names.contains("Low Cable Fly") && !names.contains("Cable Fly"))

        guard case .groups(let groups) = history.content,
            let row = groups.flatMap(\.cards).flatMap(\.rows).first(where: { $0.workoutID != nil })
        else { throw NoPage(page: "history") }
        history.open(row)
        guard case .sessionDetail(let detail) = app.home.path.last, case .loaded(let page?) = detail.page else {
            throw NoPage(page: "session detail")
        }
        #expect(page.exercises.map(\.name).contains("Low Cable Fly"))
        #expect(!page.exercises.map(\.name).contains("Cable Fly"))
    }
}
