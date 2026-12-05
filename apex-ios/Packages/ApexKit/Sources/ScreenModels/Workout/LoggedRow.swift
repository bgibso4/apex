import Core
import Foundation
import Training

/// One thing logged on a day, as a row of the Workout tab's Logged today card: its name, when and how long, and how
/// far at its right with the unit apart ("Run · 32 min · 3.4 mi"). Generic to what was logged (owner, 2026-11-21:
/// "the row is a generic logged activity, not a run"): a session done that day, or a run, and later any cardio,
/// without a new row. Design: workout-decisions 5b and 10a; design/export/app/workout.dc.html (`row`, `RUN`).
public nonisolated struct LoggedRow: Equatable, Sendable, Identifiable {
    /// What a tap on the row opens.
    public enum Opens: Hashable, Sendable {
        /// A finished workout's Session detail.
        case session(UUID)
        /// A run's detail sheet, as a run's own row in History opens it.
        case run(UUID)
    }

    public let opens: Opens
    /// "Run", "Lower Strength · Squat".
    public let name: String
    /// "32 min"; "Monday’s session · 7:02 AM · 1 h 23 m" for another day's session.
    public let line: String
    /// "3.4": how far, in the Distance setting. Nil for what has no distance.
    public let amount: String?
    /// "mi", beside the amount.
    public let unit: String?

    public var id: Opens { opens }

    package init(opens: Opens, name: String, line: String, amount: String? = nil, unit: String? = nil) {
        self.opens = opens
        self.name = name
        self.line = line
        self.amount = amount
        self.unit = unit
    }

    /// A run: its kind, its minutes and its distance. A run keeps no time of day (`LoggedRun.day`), so the line
    /// has none, where the demo's says "7:10 AM · 32 min".
    init(_ run: LoggedRun, measures: Measures) {
        self.init(
            opens: .run(run.id),
            name: CardioLine.runKind,
            line: SummaryStat.time(minutes: WholeMinutes.of(Double(run.seconds))).text,
            amount: measures.distance(run.meters),
            unit: measures.distanceUnit)
    }
}
