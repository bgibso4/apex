import Foundation
import Testing
import Training

/// Edit sets' draft of one exercise and the workout it draws (plan 2026-12-03-edit-sets): sets taken away by the
/// number the edit shows, added after the last, and laid onto the workout as ✓'s write keeps them.
struct SetsEditTests {
    private static let start = Date(timeIntervalSince1970: 1_787_234_400)

    private func set(_ number: Int, reps: Int, logged: Bool = false) -> LoggedSet {
        LoggedSet(
            exerciseID: "row",
            number: number,
            values: SetValues(pounds: 165, reps: reps),
            loggedAt: logged ? Self.start : nil
        )
    }

    private func record(_ sets: [LoggedSet], timer: WorkoutTimer? = nil) -> WorkoutRecord {
        WorkoutRecord(week: 1, sessionID: "day", startedAt: Self.start, zone: .gmt, sets: sets, timer: timer)
    }

    @Test func aDraftWithNothingRemovedOrAddedIsNoChange() {
        let edit = SetsEdit(exerciseID: "row", count: 4)
        #expect(!edit.isChange)
        #expect(edit.count == 4)
    }

    @Test func aRemovedSetIsKnownByTheNumberItHad() {
        var edit = SetsEdit(exerciseID: "row", count: 4)
        edit.remove(3)
        #expect(edit.removed == [3])
        #expect(edit.count == 3)
        // Set 3 as shown now is set 4 as it was.
        edit.remove(3)
        #expect(edit.removed == [3, 4])
        #expect(edit.count == 2)
    }

    @Test func anAddedSetRemovedAgainIsNoChange() {
        var edit = SetsEdit(exerciseID: "row", count: 4)
        edit.add(SetValues(pounds: 165, reps: 8))
        #expect(edit.isChange)
        #expect(edit.count == 5)
        edit.remove(5)
        #expect(!edit.isChange)
        #expect(edit.count == 4)
    }

    @Test func removingASetBeforeAnAddedOneKeepsTheAddedOne() {
        var edit = SetsEdit(exerciseID: "row", count: 3)
        edit.add(SetValues(pounds: 165, reps: 9))
        edit.remove(2)
        #expect(edit.removed == [2])
        #expect(edit.added == [SetValues(pounds: 165, reps: 9)])
        #expect(edit.count == 3)
    }

    @Test func aNumberPastTheLastDoesNothing() {
        var edit = SetsEdit(exerciseID: "row", count: 2)
        edit.remove(3)
        edit.remove(0)
        #expect(!edit.isChange)
    }

    /// The workout as ✓ will keep it: set 3 removed, logged set 4 moved down with its tick, a set added after.
    @Test func theWorkoutIsDrawnAsCheckWillKeepIt() {
        var edit = SetsEdit(exerciseID: "row", count: 4)
        edit.remove(3)
        edit.add(SetValues(pounds: 165, reps: 10))
        let drawn = record([set(1, reps: 8, logged: true), set(3, reps: 6), set(4, reps: 5, logged: true)])
            .applying([edit])
        #expect(drawn.setCounts == ["row": 4])
        #expect(drawn.sets.map(\.number) == [1, 3, 4])
        #expect(drawn.sets.map(\.values.reps) == [8, 5, 10])
        #expect(drawn.sets.map(\.isLogged) == [true, true, false])
    }

    @Test func theSetRunningMovesDownWithItsSet() {
        var edit = SetsEdit(exerciseID: "row", count: 3)
        edit.remove(1)
        let running = WorkoutTimer(exerciseID: "row", number: 3, startedAt: Self.start)
        #expect(record([], timer: running).applying([edit]).timer?.number == 2)
    }

    @Test func anotherExercisesSetsAreLeftAsTheyWere() {
        var edit = SetsEdit(exerciseID: "curl", count: 2)
        edit.remove(1)
        let sets = [set(2, reps: 8)]
        #expect(record(sets).applying([edit]).sets == sets)
    }
}
