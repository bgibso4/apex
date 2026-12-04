import Foundation
import ScreenModels
import TestSupport
import Testing
import Training

/// What the lock-screen card and the rest-over banner are told (`WorkoutGlance`), from the live workout on the
/// real store: the Workout demo's Upper Strength · Heavy Pull (issue 153, layout 5).
struct WorkoutGlanceTests {
    @Test func atTheStartTheCardIsOnTheFirstExercisesFirstSet() throws {
        let fixture = try LiveFixture()
        let (_, live) = try fixture.started()

        let glance = live.glance
        let first = live.workout.exercises[0]
        #expect(glance.session == "Upper Strength · Heavy Pull")
        #expect(glance.startedAt == fixture.clock.now)
        #expect(glance.restEndsAt == nil)
        #expect(glance.exercise?.name == first.exercise.name)
        #expect(glance.exercise?.set == 1)
        #expect(glance.exercise?.sets == first.rows.count)
        #expect(glance.exercise?.dots == [.next] + Array(repeating: .toCome, count: first.rows.count - 1))
    }

    /// A logged set: the card stays on its exercise, on the set after it, and the rest's end is told.
    @Test func aLoggedSetMovesToTheNextSetAndStartsTheRest() throws {
        let fixture = try LiveFixture()
        let (_, live) = try fixture.started()
        try fixture.store.saveSets(
            exerciseID: "barbell-row", [1: SetValues(pounds: 165, reps: 8), 2: SetValues(pounds: 162.5, reps: 8)])

        live.tick("barbell-row", set: 1)

        let glance = live.glance
        #expect(glance.exercise?.name == "Barbell Row")
        #expect(glance.exercise?.set == 2)
        #expect(glance.exercise?.words == "162.5 lb × 8")
        #expect(glance.exercise?.big == "162.5")
        #expect(glance.exercise?.dots.prefix(2) == [.done, .next])
        #expect(glance.restEndsAt == live.workout.rest(at: fixture.clock.now)?.endsAt)
        #expect(glance.restEndsAt != nil)
    }

    @Test func aSkippedRestIsNoLongerTold() throws {
        let fixture = try LiveFixture()
        let (_, live) = try fixture.started()
        live.tick("plyo-push-up", set: 1)
        live.tick("copenhagen-plank", set: 1)
        live.tick("copenhagen-plank", set: 1)
        #expect(live.glance.restEndsAt != nil)

        live.skipRest()

        #expect(live.glance.restEndsAt == nil)
    }

    /// A superset's member hands the card on to the member that opens next; a set with no weight says its own
    /// words, and they are the big number too.
    @Test func aSupersetsMemberHandsOnAndASetWithNoWeightSaysItsWords() throws {
        let fixture = try LiveFixture()
        let (_, live) = try fixture.started()

        live.tick("plyo-push-up", set: 1)
        let plank = live.glance.exercise
        #expect(plank?.name == "Copenhagen Plank")
        #expect(plank?.words == "0:30")
        #expect(plank?.big == "0:30")

        live.tick("copenhagen-plank", set: 1)
        live.tick("copenhagen-plank", set: 1)
        let push = live.glance.exercise
        #expect(push?.name == "Plyo Push-up")
        #expect(push?.set == 2)
        #expect(push?.words.hasSuffix(" reps") == true)
        #expect(push?.dots.first == .done)
    }

    /// The last set of an exercise on its own: the card moves to the first exercise not finished.
    @Test func anExercisesLastSetMovesTheCardToTheFirstNotFinished() throws {
        let fixture = try LiveFixture()
        let (_, live) = try fixture.started()
        let rows = live.workout.exercises[1].rows.count
        try fixture.store.saveSets(
            exerciseID: "barbell-row",
            Dictionary(uniqueKeysWithValues: (1...rows).map { ($0, SetValues(pounds: 165, reps: 8)) }))

        for number in 1...rows { live.tick("barbell-row", set: number) }

        #expect(live.glance.exercise?.name == live.workout.exercises[0].exercise.name)
    }

    /// A timed set running: the card is on it, and no rest runs (▶ ends the rest before it).
    @Test func aTimedSetRunningIsTheExerciseAndEndsTheRest() throws {
        let fixture = try LiveFixture()
        let (_, live) = try fixture.started()
        try fixture.store.saveSets(exerciseID: "barbell-row", [1: SetValues(pounds: 165, reps: 8)])
        live.tick("barbell-row", set: 1)
        #expect(live.glance.restEndsAt != nil)

        live.tick("copenhagen-plank", set: 1)

        #expect(live.workout.running != nil)
        #expect(live.glance.exercise?.name == "Copenhagen Plank")
        #expect(live.glance.restEndsAt == nil)
    }

    /// Every set logged: the card is on no exercise.
    @Test func everySetLoggedIsNoExercise() throws {
        let live = try #require(DesignedState.liveAllLogged.appModel().workout.live)

        #expect(live.glance.exercise == nil)
        #expect(live.glance.face(at: .distantFuture) == .allLogged)
    }

    /// A finished superset: the card moves to the first exercise not finished.
    @Test func aFinishedSupersetMovesTheCardToTheFirstNotFinished() throws {
        let fixture = try LiveFixture()
        let (_, live) = try fixture.started()
        let rounds = live.workout.exercises.first { $0.exercise.id == "plyo-push-up" }?.rows.count ?? 0
        for round in 1...rounds {
            live.tick("plyo-push-up", set: round)
            live.tick("copenhagen-plank", set: round)
            live.tick("copenhagen-plank", set: round)
        }

        #expect(live.glance.exercise?.name == live.workout.exercises[0].exercise.name)
    }

    /// The faces of layout 5: resting, the rest over, a set, every set logged.
    @Test func theCardsFaceFollowsTheRest() {
        let ends = Date(timeIntervalSince1970: 1_000)
        let exercise = WorkoutGlance.Current(
            exerciseID: "back-squat",
            name: "Back Squat",
            set: 3,
            sets: 4,
            words: "245 lb × 8",
            big: "245",
            dots: [.done, .done, .next, .toCome],
            logButton: nil
        )
        let resting = WorkoutGlance(session: "Lower", startedAt: .distantPast, exercise: exercise, restEndsAt: ends)

        #expect(resting.face(at: ends.addingTimeInterval(-1)) == .resting(until: ends))
        #expect(resting.face(at: ends) == .restOver(since: ends))
        #expect(resting.face(restIsOver: true) == .restOver(since: ends))
        #expect(CardFace.resting(until: ends).label == "Rest")
        #expect(CardFace.restOver(since: ends).label == "Rest over")

        let between = WorkoutGlance(session: "Lower", startedAt: .distantPast, exercise: exercise, restEndsAt: nil)
        #expect(between.face(at: ends) == .set(label: "Set 3 of 4", big: "245"))
        #expect(between.face(at: ends).label == "Set 3 of 4")

        let done = WorkoutGlance(session: "Lower", startedAt: .distantPast, exercise: nil, restEndsAt: ends)
        #expect(done.face(at: .distantPast) == .allLogged)
        #expect(CardFace.allLogged.label == "All sets logged")
    }
}
