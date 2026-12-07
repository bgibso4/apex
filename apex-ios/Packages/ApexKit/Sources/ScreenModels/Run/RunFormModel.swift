import Core
import Foundation
import Observation
import Training

/// Log a run and Edit run, one sheet (run-decisions turns 12 to 21): the day (today or before), the distance typed
/// in the Distance setting, the time typed from the right, Where, Intervals, Pain during, Pain after (only for a
/// day before today), RPE and the Note. ✓ once there is a distance and a time; Edit run, once something changed.
/// ✕ keeps nothing.
@Observable public final class RunFormModel: Identifiable {
    /// "Log a run", "Edit run".
    public let title: String
    /// The latest day a run can be on: today.
    public let latestDay: Day
    /// The distance as typed ("3.4").
    public var distance: String
    /// The time's digits as typed ("3200"); `timeShown` says it. A key past the sixth is not taken.
    public var time: String {
        didSet { if time.count > RunTimeDigits.most { time = oldValue } }
    }
    public var place: LoggedRun.Place
    public var hasIntervals: Bool
    public var painDuring: Int?
    /// Kept only while `showsPainAfter`.
    public var painAfter: Int?
    public var rpe: Int?
    public var note: String
    /// The write that failed, said over the sheet, which stays.
    public var failure: StorageFailure?

    private var chosenDay: Day
    private let kept: LoggedRun?
    private let keptDistance: String?
    private let runID: UUID
    private let measures: Measures
    private let keep: (LoggedRun) -> StorageFailure?

    /// Log a run with `editing` nil, else Edit run on it; `keep` writes, nil when it did.
    init(editing run: LoggedRun?, today: Day, measures: Measures, keep: @escaping (LoggedRun) -> StorageFailure?) {
        title = run == nil ? "Log a run" : "Edit run"
        latestDay = today
        chosenDay = min(run?.day ?? today, today)
        kept = run
        keptDistance = run.map { measures.typedDistance($0.meters) }
        runID = run?.id ?? UUID()
        distance = keptDistance ?? ""
        time = run.map { RunTimeDigits.digits($0.seconds) } ?? ""
        place = run?.place ?? .treadmill
        hasIntervals = run?.hasIntervals ?? false
        painDuring = run?.painDuring
        painAfter = run?.painAfter
        rpe = run?.rpe
        note = run?.note ?? ""
        self.measures = measures
        self.keep = keep
    }

    /// The run's day; a day after today is today.
    public var day: Day {
        get { chosenDay }
        set { chosenDay = min(newValue, latestDay) }
    }

    /// The date chip: "Thu, Aug 20" (the demo's, today's too).
    public var dayText: String { day.weekdayMonthAndDay }

    /// "Pain" for a run today, "Pain during" once there is an after to tell it from.
    public var painLabel: String { RunDetail.painLabel(showsPainAfter) }

    /// "mi", "km": the distance field's unit.
    public var distanceUnit: String { measures.distanceUnit }

    /// "32:00", "1:05:30"; nil while the digits are no time.
    public var timeShown: String? { seconds.map { LiveWorkoutModel.clock(TimeInterval($0)) } }

    /// "9:25 /mi" at the card's foot, once there is a distance and a time.
    public var pace: String? {
        guard let meters, let seconds else { return nil }
        return measures.paceWithUnit(seconds: Double(seconds), meters: meters)
    }

    /// Pain after is asked of a run on a day before today, never of today's (turns 14, 16).
    public var showsPainAfter: Bool { day < latestDay }

    /// ✓ is enabled.
    public var canSave: Bool {
        guard let run else { return false }
        return run != kept
    }

    /// ✓: kept, or the failure said.
    public func save() {
        guard canSave, let run else { return }
        failure = keep(run)
    }

    /// The distance in meters: as kept while left as it was (no drift through the shown decimal).
    private var meters: Double? {
        if let kept, distance == keptDistance { return kept.meters }
        guard let typed = Double(distance), typed > 0, typed.isFinite else { return nil }
        return Measures.meters(typed, in: measures.units.distance)
    }

    private var seconds: Int? { RunTimeDigits.seconds(time) }

    /// The run as the sheet holds it; nil without a distance and a time.
    private var run: LoggedRun? {
        guard let meters, let seconds else { return nil }
        let words = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return LoggedRun(
            id: runID,
            day: day,
            meters: meters,
            seconds: seconds,
            place: place,
            hasIntervals: hasIntervals,
            painDuring: painDuring,
            painAfter: showsPainAfter ? painAfter : nil,
            rpe: rpe,
            note: words.isEmpty ? nil : words
        )
    }
}
