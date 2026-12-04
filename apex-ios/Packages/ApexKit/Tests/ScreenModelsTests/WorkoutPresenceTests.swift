import Foundation
import ScreenModels
import Testing
import Training

/// The lock-screen card's rules, through the seam (`WorkoutPresence`) with a plug that remembers what it was told:
/// a logged set starts the rest on the card, a skipped rest clears it, Finish and Discard end it (issue 153).
struct WorkoutPresenceTests {
    @Test func noWorkoutEndsTheCard() throws {
        let fixture = try LiveFixture()
        let told = PresenceRecorder()

        _ = try fixture.app(presence: told)

        #expect(told.events == [.end])
    }

    @Test func startShowsTheWorkout() throws {
        let fixture = try LiveFixture()
        let told = PresenceRecorder()

        let (_, live) = try fixture.started(presence: told)

        #expect(told.events.last == .show(live.glance))
        #expect(told.lastGlance?.restEndsAt == nil)
    }

    @Test func aLoggedSetStartsTheRestAndASkippedOneClearsIt() throws {
        let fixture = try LiveFixture()
        let told = PresenceRecorder()
        let (_, live) = try fixture.started(presence: told)

        live.tick("plyo-push-up", set: 1)
        live.tick("copenhagen-plank", set: 1)
        live.tick("copenhagen-plank", set: 1)
        #expect(told.lastGlance?.restEndsAt == live.workout.rest(at: fixture.clock.now)?.endsAt)
        #expect(told.lastGlance?.restEndsAt != nil)

        live.skipRest()
        #expect(told.lastGlance?.restEndsAt == nil)
    }

    @Test func unLoggingASetTakesItsRestBack() throws {
        let fixture = try LiveFixture()
        let told = PresenceRecorder()
        let (_, live) = try fixture.started(presence: told)
        live.tick("plyo-push-up", set: 1)
        live.tick("copenhagen-plank", set: 1)
        live.tick("copenhagen-plank", set: 1)

        live.tick("copenhagen-plank", set: 1)

        #expect(told.lastGlance == live.glance)
        #expect(told.lastGlance?.exercise?.name == "Copenhagen Plank")
    }

    @Test func finishEndsTheCard() throws {
        let fixture = try LiveFixture()
        let told = PresenceRecorder()
        let (_, live) = try fixture.started(presence: told)

        live.confirmFinish()

        #expect(told.events.last == .end)
    }

    @Test func discardEndsTheCard() throws {
        let fixture = try LiveFixture()
        let told = PresenceRecorder()
        let (_, live) = try fixture.started(presence: told)
        live.tick("plyo-push-up", set: 1)

        live.confirmDiscard()

        #expect(told.events.last == .end)
    }

    /// The run ended while a workout runs (End program, another program started): no workout runs, so the card
    /// ends.
    @Test func endingTheRunEndsTheCard() throws {
        let fixture = try LiveFixture()
        let told = PresenceRecorder()
        let (app, _) = try fixture.started(presence: told)

        try fixture.store.endRun(on: fixture.today.day)

        #expect(app.workout.live == nil)
        #expect(told.events.last == .end)
    }

    /// Opened again on a workout in progress (after a kill, or a phone that restarted): the card is shown again.
    @Test func aWorkoutFoundOnOpeningIsShown() throws {
        let fixture = try LiveFixture()
        let (_, live) = try fixture.started()
        live.tick("plyo-push-up", set: 1)
        let told = PresenceRecorder()

        let again = try fixture.reopened(presence: told)

        #expect(told.events == [.show(again.glance)])
    }
}

/// What the seam was told, in order.
final class PresenceRecorder: WorkoutPresence {
    enum Event: Equatable {
        case show(WorkoutGlance)
        case end
    }

    private(set) var events: [Event] = []
    /// How many events had been told when `settled()` was last awaited.
    private(set) var settledThrough = 0

    var lastGlance: WorkoutGlance? {
        guard case .show(let glance) = events.last else { return nil }
        return glance
    }

    func show(_ glance: WorkoutGlance) { events.append(.show(glance)) }
    func end() { events.append(.end) }
    func settled() async { settledThrough = events.count }
}
