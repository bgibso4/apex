import Core
import Foundation
import Training

/// A run's row, on the tab's Recent runs and in Runs (run-decisions 9a): the day's tile, then where and how far over
/// how long, its pace and its pains. "TUE 18 · Treadmill · Intervals · 3.8 mi / 36:45 · 9:40 /mi · Pain 2 · After 2".
public nonisolated struct RunRow: Equatable, Sendable, Identifiable {
    public let id: UUID
    /// "Tue": over the day of the month in the row's tile.
    public let weekday: String
    /// "18".
    public let dayOfMonth: String
    /// "Treadmill · Intervals · 3.8 mi".
    public let title: String
    /// "36:45 · 9:40 /mi · Pain 2 · After 2": a pain not given is left out, and so is After without During.
    public let detail: String

    init(_ run: LoggedRun, measures: Measures) {
        id = run.id
        weekday = run.day.weekday.short
        dayOfMonth = run.day.dayOfMonth
        title = "\(run.whereWords) · \(measures.distanceWithUnit(run.meters))"
        let pace = measures.paceWithUnit(seconds: Double(run.seconds), meters: run.meters)
        let pains = run.painDuring.map { "Pain \($0)" + (run.painAfter.map { " · After \($0)" } ?? "") }
        detail = [LiveWorkoutModel.clock(TimeInterval(run.seconds)), pace, pains].compactMap(\.self)
            .joined(separator: " · ")
    }
}

nonisolated extension LoggedRun {
    /// "Treadmill", "Outside · Intervals": where, and the intervals switch when on.
    var whereWords: String {
        (place == .treadmill ? "Treadmill" : "Outside") + (hasIntervals ? " · Intervals" : "")
    }
}
