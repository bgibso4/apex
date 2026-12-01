import Core
import Training

/// The Home demo's recovery, the same every time: 78% today, a 30-day average of 68%, sleep 84%, strain 6.2, and
/// the six days before today as the demo draws their bars. The demo's numbers, never Ben's, and read from no file,
/// network or database (Ben, 2026-11-30: "rather than a gateway that connects to whoop, it just connects to like a
/// static file ... that returns just the same number every time").
///
/// Its name says it is a sample, where the demo writes "Whoop": nothing on a phone he trains with may read as his
/// recovery when it is not. A Release build has no source at all (`RecoverySources.app(isDebugBuild:)`).
package struct SampleRecovery: RecoverySource {
    package let name = "Sample"

    /// Seven days' scores, oldest first, ending on today's. The demo draws their bars 32, 31, 28, 36, 26, 33 and
    /// 38 px tall with today's at 78%; these are the scores those heights stand for at that scale.
    private static let week = [66, 64, 57, 74, 53, 68, 78]

    package init() {}

    package func recovery(on day: Day, days: Int) -> RecoveryReport? {
        let count = max(days, 1)
        let scores = (0..<count).map { offset in
            let back = count - 1 - offset
            // Further back than the demo's week, the week repeats.
            let index = (Self.week.count - 1 - back % Self.week.count)
            return RecoveryReport.Score(day: day.adding(days: -back), percent: Self.week[index])
        }
        return RecoveryReport(days: scores, thirtyDayAverage: 68, sleep: 84, strain: 6.2)
    }
}
