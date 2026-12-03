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
