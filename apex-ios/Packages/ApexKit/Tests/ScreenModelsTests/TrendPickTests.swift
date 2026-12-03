import Core
import Foundation
import ScreenModels
import TestSupport
import Testing
import Training

/// Pressing the est. 1RM graph (exercise-detail-notes, "Main-lift graph"): PR dots closer than 7 pt merge, a drag
/// snaps to a PR within 6 pt, else picks the nearest session, and the readout says what was picked.
struct TrendPickTests {
    /// 100 days, so at a width of 100 pt a day is a point.
    private let days = day("2026-07-01")...day("2026-10-09")

    private func session(_ offset: Int, _ estimatedMax: Double) -> ExerciseSession {
        ExerciseSession(
            workoutID: UUID(),
            day: days.lowerBound.adding(days: offset),
            sets: [SetValues(pounds: estimatedMax / 2, reps: 30)],
            rpe: 8,
            program: "Pillars",
            isDeload: false,
            hasRecord: false,
            measures: .standard)
    }

    /// Records at days 30, 35 and 40, a plain session at 60, a record at 80.
    private var trend: TrendSeries {
        TrendSeries(
            of: [
                session(-10, 300), session(10, 290), session(30, 310), session(35, 320), session(40, 330),
                session(60, 300), session(80, 340),
            ].reversed(),
            runs: [],
            over: days,
            measures: .standard)
    }

    @Test func recordDotsCloserThanSevenPointsMergeIntoOne() {
        #expect(trend.recordGroups(width: 100) == [[1, 2, 3], [5]])
        #expect(trend.recordGroups(width: 200) == [[1], [2], [3], [5]])
    }

    @Test func aDragWithinSixPointsOfAGroupSnapsToIt() {
        #expect(trend.pick(at: 46, width: 100) == .records([1, 2, 3]))
        #expect(trend.pick(at: 75, width: 100) == .records([5]))
    }

    @Test func elsewhereADragPicksTheNearestSession() {
        #expect(trend.pick(at: 58, width: 100) == .session(4))
        #expect(trend.pick(at: 0, width: 100) == .session(0))
        #expect(trend.pick(at: 300, width: 100) == .session(5))
    }

    @Test func aSessionsReadoutSaysItsDayItsBestThenAndItsTopSet() {
        let readout = trend.readout(of: .session(4))

        #expect(readout.label == "Sun, Aug 30")
        #expect(readout.value == "300")
        #expect(readout.cornerLabel == "Best then")
        #expect(readout.corner == "330")
        #expect(readout.context == "Top set 150 × 30")
    }

    @Test func aRecordsReadoutSaysWhatItBeat() {
        let readout = trend.readout(of: .records([5]))

        #expect(readout.label == "PR · Sat, Sep 19")
        #expect(readout.value == "340")
        #expect(readout.cornerLabel == "Previous best")
        #expect(readout.corner == "330")
        #expect(readout.context == "Top set 170 × 30")
    }

    @Test func aGroupsReadoutListsItsRecords() {
        let readout = trend.readout(of: .records([1, 2, 3]))

        #expect(readout.label == "3 PRs · Jul 31 – Aug 10")
        #expect(readout.value == "330")
        #expect(readout.cornerLabel == "From")
        #expect(readout.corner == "310 → 320 → 330")
    }

    /// One tap as a drag snaps to a PR, or to another group; none while it stays, moves between sessions, or lets go.
    @Test func aSnapToARecordTaps() {
        #expect(TrendSeries.snaps(from: nil, to: .records([5])))
        #expect(TrendSeries.snaps(from: .session(4), to: .records([1, 2, 3])))
        #expect(TrendSeries.snaps(from: .records([1, 2, 3]), to: .records([5])))
        #expect(!TrendSeries.snaps(from: .records([5]), to: .records([5])))
        #expect(!TrendSeries.snaps(from: .records([5]), to: .session(4)))
        #expect(!TrendSeries.snaps(from: .records([5]), to: nil))
    }

    /// The point a pick marks: the last of a group on the best line, a session on the est. 1RM line.
    @Test func aPickMarksItsLastSession() {
        #expect(trend.marked(by: .records([1, 2, 3])) == 3)
        #expect(trend.marked(by: .session(4)) == 4)
    }
}
