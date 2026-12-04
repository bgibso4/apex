import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The lock-screen card's Log set (issue 153, 1b option D; docs/decisions/2026-12-01-lock-screen/, layout "5+"):
/// one button that logs the card's next set as planned and starts its rest, without opening the app. Against the
/// real store in memory (`LiveFixture`: Upper Strength · Heavy Pull; Barbell Row's four sets).
struct LockScreenLogSetTests {
    private static let row = "barbell-row"
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    /// Barbell Row planned at 165 lb × 8, then 162.5 for the sets after, with set 1 logged: the card is on set 2.
    private func onBarbellRowSetTwo(
        presence: any WorkoutPresence = NoPresence()
    ) throws -> (AppModel, LiveWorkoutModel) {
        let (app, live) = try fixture.started(presence: presence)
        try fixture.store.saveSets(
            exerciseID: Self.row,
            [
                1: SetValues(pounds: 165, reps: 8), 2: SetValues(pounds: 162.5, reps: 8),
                3: SetValues(pounds: 162.5, reps: 8), 4: SetValues(pounds: 162.5, reps: 8),
            ])
        live.tick(Self.row, set: 1)
        return (app, live)
    }

    /// The card's Log set tapped, with the words the card shows now.
    private func tap(_ live: LiveWorkoutModel, _ id: Exercise.ID, set number: Int) {
        live.logFromCard(id, set: number, button: live.glance.exercise?.logButton ?? "")
    }

    private func rows(_ live: LiveWorkoutModel, _ id: Exercise.ID = row) -> [LiveWorkout.Row] {
        live.workout.exercises.first { $0.exercise.id == id }?.rows ?? []
    }

    // MARK: The button

    /// The page's words: "Log set 3 · 245 × 8", the weight without its unit; the card names the exercise.
    @Test func theButtonOffersTheNextSetAsPlanned() throws {
        let (_, live) = try onBarbellRowSetTwo()

        let exercise = try #require(live.glance.exercise)
        #expect(exercise.exerciseID == Self.row)
        #expect(exercise.set == 2)
        #expect(exercise.logButton == "Log set 2 · 162.5 × 8")
    }

    /// In kilograms, the weight is the card's own: 160 lb is 72.6.
    @Test func theButtonsWeightIsInTheWeightSetting() throws {
        try fixture.store.setWeightUnit(.kilograms)
        let (_, live) = try fixture.started()
        let planned = SetValues(pounds: 160, reps: 8)
        try fixture.store.saveSets(exerciseID: Self.row, [1: planned, 2: planned])
        live.tick(Self.row, set: 1)

        #expect(live.glance.exercise?.logButton == "Log set 2 · 72.6 × 8")
    }

    /// A set with no weight says its reps, as the card does.
    @Test func aSetWithNoWeightSaysItsReps() throws {
        let (_, live) = try fixture.started()
        live.tick("plyo-push-up", set: 1)
        // The plank's set 1: ▶ starts it, ■ logs it.
        live.tick("copenhagen-plank", set: 1)
        live.tick("copenhagen-plank", set: 1)

        let push = try #require(live.glance.exercise)
        #expect(push.exerciseID == "plyo-push-up")
        #expect(push.logButton == "Log set 2 · \(push.words)")
        #expect(push.words.hasSuffix(" reps"))
    }

    /// A timed set runs on the app's clock: no button, and the card is today's.
    @Test func aTimedSetHasNoButton() throws {
        let (_, live) = try fixture.started()
        live.tick("plyo-push-up", set: 1)

        #expect(live.glance.exercise?.exerciseID == "copenhagen-plank")
        #expect(live.glance.exercise?.logButton == nil)
    }

    /// A set the app would open the editor for (no weight yet) has no button.
    @Test func aSetWithNoWeightYetHasNoButton() throws {
        let fixture = try LiveFixture.bensSunday()
        let (_, live) = try fixture.started()

        #expect(live.glance.exercise?.exerciseID == "back-squat")
        #expect(!live.workout.canLog("back-squat", 1))
        #expect(live.glance.exercise?.logButton == nil)
    }

    /// A round of the Core Circuit is picked on the day: no button.
    @Test func aRoundOfACircuitHasNoButton() throws {
        let fixture = try LiveFixture.bensSunday()
        let (_, live) = try fixture.started()
        live.tick("core-circuit", set: 1)

        #expect(live.glance.exercise?.exerciseID == "core-circuit")
        #expect(live.glance.exercise?.set == 2)
        #expect(live.glance.exercise?.logButton == nil)
    }

    // MARK: The tap

    /// Mid-rest, the tap logs set 2 at its planned numbers, ends that rest and starts set 2's from the tap; the
    /// card moves to set 3.
    @Test func theTapLogsTheSetAsPlannedAndStartsItsRest() throws {
        let (_, live) = try onBarbellRowSetTwo()
        let firstRest = try #require(live.glance.restEndsAt)
        fixture.clock.now = fixture.clock.now.addingTimeInterval(30)

        tap(live, Self.row, set: 2)

        let set = rows(live)[1]
        #expect(set.isLogged)
        #expect(set.values == SetValues(pounds: 162.5, reps: 8))
        let rest = try #require(live.glance.restEndsAt)
        #expect(rest == firstRest.addingTimeInterval(30))
        #expect(live.workout.latestRest?.endsAt == rest)
        #expect(live.glance.exercise?.set == 3)
        #expect(live.glance.exercise?.logButton == "Log set 3 · 162.5 × 8")
    }

    /// A tap on a card drawn before the set was logged in the app logs nothing, and never takes the set back.
    @Test func aTapOnALoggedSetDoesNothing() throws {
        let (_, live) = try onBarbellRowSetTwo()

        tap(live, Self.row, set: 1)

        #expect(rows(live).map(\.isLogged) == [true, false, false, false])
    }

    /// A tap naming another set than the card's next logs nothing: a stale card never logs the set after it.
    @Test func aTapOnAnotherSetDoesNothing() throws {
        let (_, live) = try onBarbellRowSetTwo()

        tap(live, Self.row, set: 3)
        tap(live, "weighted-pull-up", set: 1)

        #expect(rows(live).map(\.isLogged) == [true, false, false, false])
        #expect(rows(live, "weighted-pull-up").allSatisfy { !$0.isLogged })
    }

    /// A timed set's tap does nothing: it neither logs it nor starts its clock.
    @Test func aTapOnATimedSetDoesNothing() throws {
        let (_, live) = try fixture.started()
        live.tick("plyo-push-up", set: 1)

        tap(live, "copenhagen-plank", set: 1)

        #expect(live.workout.running == nil)
        #expect(rows(live, "copenhagen-plank").allSatisfy { !$0.isLogged })
    }

    /// While Edit sets is open the sets are being changed: the tap logs nothing.
    @Test func aTapWhileEditingSetsDoesNothing() throws {
        let (_, live) = try onBarbellRowSetTwo()
        live.editSets()

        tap(live, Self.row, set: 2)

        #expect(rows(live).map(\.isLogged) == [true, false, false, false])
    }

    /// The exercise's last set: logged with its RPE left unrated (asked in the app later), and the card moves to
    /// the first exercise not finished.
    @Test func theLastSetMovesTheCardOnWithTheRPELeftUnrated() throws {
        let (_, live) = try onBarbellRowSetTwo()
        live.tick(Self.row, set: 2)
        live.tick(Self.row, set: 3)

        tap(live, Self.row, set: 4)

        let entry = try #require(live.workout.exercises.first { $0.exercise.id == Self.row })
        #expect(entry.isFinished)
        #expect(entry.rpe == nil)
        #expect(live.glance.exercise?.exerciseID == live.workout.firstUnfinished)
    }

    /// Edit sets changes how many sets an exercise has: the card counts the sets as kept, and its button follows
    /// them (bc2aa861).
    @Test func theButtonFollowsTheSetsAsEdited() throws {
        let (_, live) = try onBarbellRowSetTwo()
        live.editSets()
        live.removeSet(Self.row, 4)
        live.keepSets()
        #expect(live.glance.exercise?.sets == 3)

        tap(live, Self.row, set: 2)
        tap(live, Self.row, set: 3)

        #expect(rows(live).map(\.isLogged) == [true, true, true])
        #expect(live.glance.exercise?.exerciseID != Self.row)
    }

    /// A card drawn as "Log set 3 · 162.5 × 8" before set 3 was removed in Edit sets: the set now numbered 3 is
    /// another, so the tap logs nothing.
    @Test func aTapOnASetRemovedSinceTheCardWasDrawnDoesNothing() throws {
        let (_, live) = try onBarbellRowSetTwo()
        try fixture.store.saveSets(exerciseID: Self.row, [4: SetValues(pounds: 170, reps: 6)])
        live.tick(Self.row, set: 2)
        let drawn = try #require(live.glance.exercise?.logButton)
        live.editSets()
        live.removeSet(Self.row, 3)
        live.keepSets()

        live.logFromCard(Self.row, set: 3, button: drawn)

        #expect(drawn == "Log set 3 · 162.5 × 8")
        #expect(rows(live).map(\.isLogged) == [true, true, false])
    }

    /// The app the system launched in the background for the tap may be suspended once the intent returns: the
    /// tap returns only after the card and the banner were told the new glance and have reached the system.
    @Test func theTapReturnsOnceTheCardHasTheNextSet() async throws {
        let told = PresenceRecorder()
        let (app, live) = try onBarbellRowSetTwo(presence: told)
        let words = try #require(live.glance.exercise?.logButton)

        await app.workout.logFromCard(Self.row, set: 2, button: words)

        #expect(rows(live)[1].isLogged)
        #expect(told.lastGlance?.exercise?.set == 3)
        #expect(told.settledThrough == told.events.count)
    }

    /// A superset's member logged from the card hands on, and starts or skips the round's rest, exactly as a tick in
    /// the app does: the same steps with a tick give the same card.
    @Test func aSupersetsMemberHandsOnAsInTheApp() throws {
        func secondRound(_ fixture: LiveFixture) throws -> LiveWorkoutModel {
            let (_, live) = try fixture.started()
            live.tick("plyo-push-up", set: 1)
            live.tick("copenhagen-plank", set: 1)
            live.tick("copenhagen-plank", set: 1)
            return live
        }
        let fromCard = try secondRound(fixture)
        let inApp = try secondRound(try LiveFixture())

        tap(fromCard, "plyo-push-up", set: 2)
        inApp.tick("plyo-push-up", set: 2)

        #expect(rows(fromCard, "plyo-push-up").prefix(2).allSatisfy { $0.isLogged })
        #expect(fromCard.glance.exercise?.exerciseID == "copenhagen-plank")
        #expect(fromCard.glance == inApp.glance)
        #expect(fromCard.openExercise == inApp.openExercise)
    }
}
