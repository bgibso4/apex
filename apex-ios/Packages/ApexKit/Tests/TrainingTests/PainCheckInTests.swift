import Foundation
import Testing
import Training

/// The next-day pain check-in is due from 18 h to 48 h after the workout it asks about finished, while it has no
/// answer (home-decisions turns 21 and 22).
struct PainCheckInTests {
    private let finished = Date(timeIntervalSince1970: 1_800_000_000)
    private let hour: TimeInterval = 3600

    private func checkIn(pain: Int? = nil) -> PainCheckIn {
        PainCheckIn(
            workout: WorkoutRecord(
                week: 1,
                sessionID: "upper-strength",
                startedAt: finished.addingTimeInterval(-hour),
                zone: .gmt,
                finishedAt: finished,
                id: UUID()
            ),
            programID: "pillars",
            pain: pain
        )
    }

    @Test func itIsNotDueBefore18Hours() {
        #expect(!checkIn().isDue(at: finished))
        #expect(!checkIn().isDue(at: finished.addingTimeInterval(18 * hour - 0.001)))
    }

    @Test func itIsDueFrom18HoursUntil48() {
        #expect(checkIn().isDue(at: finished.addingTimeInterval(18 * hour)))
        #expect(checkIn().isDue(at: finished.addingTimeInterval(30 * hour)))
        #expect(checkIn().isDue(at: finished.addingTimeInterval(48 * hour - 0.001)))
    }

    @Test func itIsNoLongerDueAt48Hours() {
        #expect(!checkIn().isDue(at: finished.addingTimeInterval(48 * hour)))
        #expect(!checkIn().isDue(at: finished.addingTimeInterval(400 * hour)))
    }

    @Test(arguments: [0, 4, 10])
    func anAnswerEndsIt(pain: Int) {
        #expect(!checkIn(pain: pain).isDue(at: finished.addingTimeInterval(30 * hour)))
    }

    @Test func aWorkoutInProgressIsNeverAsked() {
        let open = PainCheckIn(
            workout: WorkoutRecord(week: 1, sessionID: "upper-strength", startedAt: finished, zone: .gmt),
            programID: "pillars",
            pain: nil
        )
        #expect(!open.isDue(at: finished.addingTimeInterval(30 * hour)))
    }

    @Test func theScaleIsZeroToTen() {
        #expect(PainCheckIn.scale == 0...10)
    }
}
