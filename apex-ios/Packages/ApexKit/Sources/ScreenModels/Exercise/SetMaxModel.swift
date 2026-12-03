import Foundation
import Observation
import Training

/// Set est. 1RM's sheet (exercise-decisions turn 54, e2a): one number in pounds, typed on the decimal pad, for one
/// lift, and a line saying what the sets say and how long his number lasts. ✓ keeps it; ✕ keeps nothing.
@Observable public final class SetMaxModel: Identifiable {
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
    init(lift: Exercise, stated: Double?, sets: Double?, keep: @escaping (Double) -> StorageFailure?) {
        liftName = lift.name
        draft = (stated ?? sets).map(ExerciseCard.pounds) ?? ""
        let lasts = "Yours is used until you next log \(lift.name); then your sets take over."
        // In pounds, as the weight typed is, until kilograms can be typed (U5 of the units plan, issue 262, 4).
        line = sets.map { "From your sets it's \(Measures.standard.wholeWeightWithUnit($0)). " + lasts } ?? lasts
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
