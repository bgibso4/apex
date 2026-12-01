import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The last time an exercise was done (5A): the weights an accessory starts from and the card's "Last …" line.
/// And Ben's haptic picks from the device lab (2026-12-01).
struct LiveWorkoutLastTimeTests {
    private let fixture: LiveFixture
    private var store: Store { fixture.store }

    init() throws {
        fixture = try LiveFixture()
    }

    private func started(_ storage: (any AppStorage)? = nil) throws -> (AppModel, LiveWorkoutModel) {
        try fixture.started(storage)
    }

    // MARK: The last time (5A)

    /// An accessory done before starts from the weights it was done at, and its card says what was done.
    @Test func anAccessoryStartsFromTheLastTime() throws {
        let row = SetValues(pounds: 160, reps: 8)
        try fixture.lastWeek(["barbell-row": [1: row, 2: row, 3: row, 4: row]], ratings: ["barbell-row": 8])

        let (_, live) = try started()

        #expect(live.workout.exercises[1].rows.map(\.values.pounds) == [160, 160, 160, 160])
        #expect(live.cards[1].card.lastLine == "Last 160 lb × 8 · 8 · 8 · 8 · RPE 8")
        #expect(live.cards[2].card.lastLine == nil)
    }

    /// Weights that would have been there are never passed off as none.
    @Test func aFailedReadOfTheLastTimeIsSaid() throws {
        let failing = FailingStorage(store)
        failing.failsLastTimesRead = true

        let (_, live) = try started(failing)

        #expect(live.failure != nil)
        #expect(live.failureTitle == "Could not read your last sets")
    }

    // MARK: Haptics (Ben's picks in the device lab, 2026-12-01)

    @Test func eachMomentPlaysBensPick() {
        #expect(WorkoutMoment.finished.tap == .success)
        #expect(WorkoutMoment.personalRecord.tap == .success)
        #expect(WorkoutMoment.protocolTicked.tap == .selection)
        #expect(WorkoutMoment.setLogged.tap == .selection)
        #expect(WorkoutMoment.setUnlogged.tap == nil)
        #expect(WorkoutMoment.restAtZero.tap == .firm)
        #expect(WorkoutMoment.rpeStep.tap == .selection)
        #expect(WorkoutMoment.timedSet.tap == .selection)
        #expect(WorkoutMoment.reorder.tap == .light)
    }

    /// A write that went through plays its moment's tap; one with no tap plays nothing.
    @Test func aLoggedSetPlaysAndAnUnloggedOneDoesNot() throws {
        let (_, live) = try started()
        live.tick("plyo-push-up", set: 1)
        let logged = try #require(live.felt)
        #expect(logged.tap == .selection)

        live.tick("plyo-push-up", set: 1)
        #expect(live.felt == logged)

        live.tick("plyo-push-up", set: 1)
        #expect(live.felt != logged)
        #expect(live.felt?.tap == .selection)
    }

    /// The weight is written again where it changes; a set done with none says its reps alone.
    @Test func theLastLineWritesEachWeightOnce() throws {
        try fixture.lastWeek([
            "barbell-row": [
                1: SetValues(pounds: 160, reps: 8), 2: SetValues(pounds: 160, reps: 8),
                3: SetValues(pounds: 155, reps: 8),
            ],
            "hammer-curl": [1: SetValues(reps: 12)],
        ])

        let (_, live) = try started()

        #expect(live.cards.first { $0.card.id == "barbell-row" }?.card.lastLine == "Last 160 lb × 8 · 8 · 155 lb × 8")
        #expect(live.cards.first { $0.card.id == "hammer-curl" }?.card.lastLine == "Last 12")
    }

    /// Up, then down: each change of weight is written (Ben, 2026-12-01: "add both weights. same thing with down").
    @Test func theLastLineWritesAWeightGoingUpAndBackDown() throws {
        try fixture.lastWeek([
            "barbell-row": [
                1: SetValues(pounds: 155, reps: 8), 2: SetValues(pounds: 160, reps: 8),
                3: SetValues(pounds: 160, reps: 7), 4: SetValues(pounds: 155, reps: 8),
            ]
        ])

        let (_, live) = try started()

        #expect(
            live.cards.first { $0.card.id == "barbell-row" }?.card.lastLine
                == "Last 155 lb × 8 · 160 lb × 8 · 7 · 155 lb × 8")
    }
}
