import Testing
import Training

/// When a copy is made by itself (Ben, 2026-12-07: "i want this backup to work automatically"): when a workout is
/// finished, and when the app goes to the background after something changed since the last copy.
struct BackupScheduleTests {
    @Test func nothingChangedMakesNoCopyOnGoingToTheBackground() {
        let schedule = BackupSchedule()
        #expect(schedule.copies(on: .wentToBackground) == nil)
    }

    @Test func aChangeMakesACopyOnGoingToTheBackground() {
        var schedule = BackupSchedule()
        schedule.changed()
        #expect(schedule.copies(on: .wentToBackground) != nil)
    }

    @Test func finishingAWorkoutAlwaysMakesACopy() {
        let schedule = BackupSchedule()
        #expect(schedule.copies(on: .workoutFinished) != nil)
    }

    @Test func aCopyMadeClearsTheChangesItHolds() throws {
        var schedule = BackupSchedule()
        schedule.changed()
        let copy = try #require(schedule.copies(on: .workoutFinished))
        schedule.copied(copy)
        #expect(schedule.copies(on: .wentToBackground) == nil)
    }

    @Test func aChangeWhileACopyIsMadeIsLeftForTheNext() throws {
        var schedule = BackupSchedule()
        schedule.changed()
        let copy = try #require(schedule.copies(on: .wentToBackground))
        schedule.changed()
        schedule.copied(copy)
        #expect(schedule.copies(on: .wentToBackground) != nil)
    }

    @Test func aCopyThatFailedLeavesTheChangesForTheNext() {
        var schedule = BackupSchedule()
        schedule.changed()
        _ = schedule.copies(on: .wentToBackground)
        #expect(schedule.copies(on: .wentToBackground) != nil)
    }
}
