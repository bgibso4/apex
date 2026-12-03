import Foundation
import Observation
import Training

/// Set est. 1RM's sheet (exercise-decisions turn 54, e2a): one number in pounds, typed on the decimal pad, for one
/// lift, and a line saying what the sets say and how long his number lasts. ✓ keeps it; ✕ keeps nothing. Start
/// opens the same sheet for each main lift with none (e4a), with a heading over its line.
@Observable public final class SetMaxModel: Identifiable {
    /// "Set est. 1RM", or "Start Summit".
    public let title: String
    /// Start's "Overhead Press has no est. 1RM yet", over the line; nil on Exercise detail.
    public let heading: String?
    /// The lift's name, the field's eyebrow.
    public let liftName: String
    /// What is typed, as typed ("322.").
    public var draft: String
    /// Under the field (Helper).
    public let line: String
    /// The write that failed, said over the sheet, which stays.
    public var failure: StorageFailure?

    private let keep: (Double) -> StorageFailure?

    /// `sets` is the sets' Now, which opens the sheet when `stated` is not in use; `keep` writes, nil when it did.
    convenience init(lift: Exercise, stated: Double?, sets: Double?, keep: @escaping (Double) -> StorageFailure?) {
        let lasts = "Yours is used until you next log \(lift.name); then your sets take over."
        self.init(
            title: "Set est. 1RM",
            heading: nil,
            lift: lift,
            draft: (stated ?? sets).map(ExerciseCard.pounds) ?? "",
            line: sets.map { "From your sets it's \(LiftTile.whole($0)) lb. " + lasts } ?? lasts,
            keep: keep
        )
    }

    /// Start's ask for `lift`, which `program` works its weights out from (e4a's words).
    convenience init(asking lift: Exercise, for program: Program, keep: @escaping (Double) -> StorageFailure?) {
        self.init(
            title: "Start \(program.name)",
            heading: "\(lift.name) has no est. 1RM yet",
            lift: lift,
            draft: "",
            line: "\(program.name) works out its weights from it. Your best guess is fine; your first sets correct it.",
            keep: keep
        )
    }

    private init(
        title: String,
        heading: String?,
        lift: Exercise,
        draft: String,
        line: String,
        keep: @escaping (Double) -> StorageFailure?
    ) {
        self.title = title
        self.heading = heading
        liftName = lift.name
        self.draft = draft
        self.line = line
        self.keep = keep
    }

    /// The weight typed, when the table takes it: above nothing and under 10,000 lb.
    var pounds: Double? {
        Double(draft).flatMap { $0 > 0 && $0 < 10_000 ? $0 : nil }
    }

    /// ✓ is enabled while what is typed is a weight.
    public var canSave: Bool { pounds != nil }

    /// ✓: kept, or the failure said.
    public func save() {
        guard let pounds else { return }
        failure = keep(pounds)
    }
}
