import Foundation
import Testing
import Training

/// The order Ben chose in Reorder (live demo, `reDone`; workout-decisions turn 416, Locked): a workout's slots in
/// their stored order, and ✓'s rule, finished slots keeping their places and the remaining filling the others.
struct LiveWorkoutOrderTests {
    private static let squat = Exercise(id: "squat", name: "Squat")
    private static let row = Exercise(id: "row", name: "Row")
    private static let jump = Exercise(id: "jump", name: "Jump")
    private static let plank = Exercise(id: "plank", name: "Plank")
    private static let curl = Exercise(id: "curl", name: "Curl")

    private static let session = Program.Session(
        "Day",
        on: .monday,
        slots: [
            .single(.work(squat, [SetWork(sets: 1, .reps(5))])),
            .single(.work(row, [SetWork(sets: 1, .reps(8))])),
            .superset([.work(jump, [SetWork(sets: 1, .reps(5))]), .work(plank, [SetWork(sets: 1, .reps(5))])]),
            .single(.work(curl, [SetWork(sets: 1, .reps(10))])),
        ])

    private static let program = Program(
        id: "test",
        name: "Test",
        goal: "",
        level: "",
        line: "",
        blocks: [Program.Block("Base", weeks: 1, rpeCap: 8)],
        weekStart: .monday,
        sessions: [session],
        mainLifts: [],
        rests: RestLengths(mainLift: 180, accessory: 120, afterRound: 60, other: 45)
    )

    private static let start = Date(timeIntervalSince1970: 1_787_234_400)

    private func workout(order: [Exercise.ID] = [], logged: [Exercise.ID] = []) -> LiveWorkout {
        let sets = logged.map {
            LoggedSet(exerciseID: $0, number: 1, values: SetValues(reps: 5), loggedAt: Self.start)
        }
        let record = WorkoutRecord(
            week: 1, sessionID: Self.session.id, startedAt: Self.start, zone: .gmt, sets: sets, order: order)
        return LiveWorkout(program: Self.program, session: Self.session, record: record, maxes: [:])
    }

    @Test func withNoOrderStoredTheSessionsOrderHolds() {
        let live = workout()
        #expect(live.exercises.map(\.exercise.id) == ["squat", "row", "jump", "plank", "curl"])
        #expect(live.slots.map(\.id) == ["squat", "row", "jump", "curl"])
    }

    /// A superset is one slot, known by its first member, and moves whole; it keeps its place in the session as
    /// its name (its cards' heading reads its members by it).
    @Test func theStoredOrderPlacesEachSlot() {
        let live = workout(order: ["curl", "jump", "squat", "row"])
        #expect(live.exercises.map(\.exercise.id) == ["curl", "jump", "plank", "squat", "row"])
        #expect(live.exercises.map(\.superset) == [nil, 2, 2, nil, nil])
        #expect(live.slots.map(\.members) == [["curl"], ["jump", "plank"], ["squat"], ["row"]])
    }

    /// An order that misses a slot (one the program added since) puts it after the others, in the session's order,
    /// and a slot id the session no longer has is passed over.
    @Test func aSlotTheOrderDoesNotNameComesLast() {
        let live = workout(order: ["curl", "gone", "row"])
        #expect(live.slots.map(\.id) == ["curl", "row", "squat", "jump"])
    }

    @Test func aSlotIsFinishedOnceEveryMemberIs() {
        let live = workout(logged: ["squat", "jump"])
        #expect(live.slots.map(\.isFinished) == [true, false, false, false])
        #expect(workout(logged: ["jump", "plank"]).slots[2].isFinished)
    }

    /// ✓: the finished slots keep their places, and the remaining fill the other places in the new order.
    @Test func keepingAnOrderLeavesTheFinishedInTheirPlaces() {
        let live = workout(logged: ["row"])
        #expect(live.order(remaining: ["curl", "squat", "jump"]) == ["curl", "row", "squat", "jump"])
    }

    /// A slot finished since the sheet opened keeps its place and drops out of the list dragged; one the list does
    /// not name comes after the rest. The order dragged is kept either way.
    @Test func aRemainingListThatNoLongerFitsIsMergedNotThrownAway() {
        let live = workout(order: ["curl", "jump", "squat", "row"], logged: ["row"])
        #expect(live.order(remaining: ["squat", "row", "curl", "jump"]) == ["squat", "curl", "jump", "row"])
        #expect(live.order(remaining: ["squat"]) == ["squat", "curl", "jump", "row"])
    }
}
