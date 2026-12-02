import Foundation
import Testing
import Training

/// History judges each workout's PRs against what came before it, so an exercise's history is grown one workout at
/// a time, as the store reads it whole (`WorkoutStorage.liftHistories(of:)`).
struct LiftHistoryTests {
    private let moment = Date(timeIntervalSince1970: 1_800_000_000)

    private func set(_ pounds: Double?, _ reps: Int?, logged: Bool = true) -> LoggedSet {
        LoggedSet(
            exerciseID: "back-squat",
            number: 1,
            values: SetValues(pounds: pounds, reps: reps),
            loggedAt: logged ? moment : nil
        )
    }

    @Test func noSetIsNoHistory() {
        #expect(LiftHistory.of([]) == nil)
        #expect(LiftHistory.of([set(225, 5, logged: false), set(nil, 5), set(0, 5), set(225, 0)]) == nil)
    }

    @Test func theHeaviestForEachCountOfRepsIsKept() {
        let history = LiftHistory.of([set(225, 5), set(235, 5), set(205, 8)])
        #expect(history == LiftHistory(heaviest: [5: 235, 8: 205]))
    }

    @Test func addingKeepsTheHeavierOfTheTwo() {
        let before = LiftHistory(heaviest: [5: 235, 8: 205])
        let after = before.adding([set(230, 5), set(215, 8), set(185, 10), set(300, 3, logged: false)])
        #expect(after == LiftHistory(heaviest: [5: 235, 8: 215, 10: 185]))
    }
}
