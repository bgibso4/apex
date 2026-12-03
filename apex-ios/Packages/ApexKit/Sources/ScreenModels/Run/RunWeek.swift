import Core
import Foundation
import Training

/// What Ben ran in a week, as the Run tab's trends count it (run-decisions, Trends; the demo's weekly series): a
/// week is the seven days ending on today, and each seven before them, so the latest week is always whole and
/// always his. Nothing in it is shown as it is: `RunTrends` scales it.
nonisolated struct RunWeek: Equatable {
    /// Every run's distance added up, in meters.
    var meters: Double = 0
    var runs = 0
    /// Every run's time added up.
    var seconds = 0
    var painsDuring: [Int] = []
    var painsAfter: [Int] = []

    /// The week's pace in seconds a meter: its time over its distance. Nil with no run.
    var secondsPerMeter: Double? { meters > 0 ? Double(seconds) / meters : nil }
    var painDuring: Double? { Self.mean(painsDuring.map(Double.init)) }
    var painAfter: Double? { Self.mean(painsAfter.map(Double.init)) }

    /// The `count` weeks ending on `today`, oldest first, with `runs` counted in the week of their day. A run dated
    /// after today, or before the first week, is in none.
    static func weeks(of runs: [LoggedRun], count: Int, endingOn today: Day) -> [Self] {
        var weeks = Array(repeating: Self(), count: count)
        for run in runs {
            let daysBack = today.days(since: run.day)
            guard daysBack >= 0 else { continue }
            let index = count - 1 - daysBack / 7
            guard index >= 0 else { continue }
            weeks[index].meters += run.meters
            weeks[index].runs += 1
            weeks[index].seconds += run.seconds
            if let pain = run.painDuring { weeks[index].painsDuring.append(pain) }
            if let pain = run.painAfter { weeks[index].painsAfter.append(pain) }
        }
        return weeks
    }

    /// The mean of `values`; nil with none.
    static func mean(_ values: [Double]) -> Double? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }

    /// The 4-week average under each value (26a): its own and the three before it that have one, over the whole
    /// history given, so the first shown week is already averaged.
    static func fourWeekAverage(_ values: [Double?]) -> [Double?] {
        values.indices.map { index in mean(values[max(0, index - 3)...index].compactMap(\.self)) }
    }
}
