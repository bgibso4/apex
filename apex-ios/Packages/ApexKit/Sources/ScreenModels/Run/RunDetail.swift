import Core
import Foundation
import Training

/// A run's detail sheet (run-decisions 20a): the date as its title, Distance | Time with Pace at its foot, then
/// Where, Pain during, Pain after, RPE and the Note. A pain or an RPE not given is "–"; a run on today has no Pain
/// after row and its pain is "Pain" (the demo's `ddPast`, `ddPainLab`).
public nonisolated struct RunDetail: Equatable, Sendable, Identifiable {
    public let id: UUID
    /// "Tue, Aug 18".
    public let title: String
    /// "3.4", with `unit` "mi".
    public let distance: String
    public let unit: String
    /// "32:00".
    public let time: String
    /// "9:25 /mi".
    public let pace: String?
    /// "Treadmill", "Outside · Intervals".
    public let place: String
    /// "Pain during", or "Pain" for a run today.
    public let painLabel: String
    public let painDuring: String
    /// Nil: no row.
    public let painAfter: String?
    public let rpe: String
    public let note: String?

    init(_ run: LoggedRun, today: Day, measures: Measures) {
        id = run.id
        title = run.day.weekdayMonthAndDay
        distance = measures.distance(run.meters)
        unit = measures.distanceUnit
        time = LiveWorkoutModel.clock(TimeInterval(run.seconds))
        pace = measures.paceWithUnit(seconds: Double(run.seconds), meters: run.meters)
        place = run.whereWords
        let isPast = run.day < today
        painLabel = Self.painLabel(isPast)
        painDuring = run.painDuring.map(String.init) ?? "–"
        painAfter = isPast ? run.painAfter.map(String.init) ?? "–" : nil
        rpe = run.rpe.map(String.init) ?? "–"
        note = run.note
    }

    /// The pain's label: "Pain during" when there is an after, else "Pain".
    static func painLabel(_ hasAfter: Bool) -> String { hasAfter ? "Pain during" : "Pain" }
}
