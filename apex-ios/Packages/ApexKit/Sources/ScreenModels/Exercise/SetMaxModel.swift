import Foundation
import OSLog
import Observation
import Training

/// Set est. 1RM's sheet (exercise-decisions turn 54, e2a): one number in the Weight setting's unit, typed on the
/// decimal pad, for one lift, and a line saying what the sets say and how long his number lasts. ✓ keeps it; ✕ keeps nothing. Start
/// opens the same sheet for each main lift with none (e4a), with a heading over its line.
@Observable public final class SetMaxModel: Identifiable {
    /// "Set est. 1RM", or "Start Summit".
    public let title: String
    /// Start's "Overhead Press has no est. 1RM yet", over the line; nil on Exercise detail.
    public let heading: String?
    /// The lift's name, the field's eyebrow.
    public let liftName: String
    /// What is typed, as typed ("322."), in `unit`.
    public var draft: String
    /// "lb", "kg": beside the number.
    public var unit: String { measures.weightUnit }
    /// Under the field (Helper).
    public let line: String
    /// What failed, said over the sheet, which stays: the write, or what comes after it.
    public var failure: StorageFailure?
    /// The alert's title for `failure`: "Could not keep the est. 1RM", or Start's "Could not start Summit".
    public private(set) var failureTitle = SetMaxModel.keepFailed
    private static let keepFailed = "Could not keep the est. 1RM"
    private static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    private let liftID: Exercise.ID
    /// The Weight setting: the number is typed in it, and one typed in kilograms is kept as typed (issue 262, 4).
    private let measures: Measures
    /// The weight it opened on, its pounds and any kilograms typed: a number left as it opened keeps them whole
    /// (`Measures.holding`, as a set's weight).
    private let opened: SetValues
    private let storage: any ExercisesStorage
    /// What comes once the number is kept: the sheet closing, or Start's next ask or its begin. A failure it
    /// returns is said under `thenFailureTitle`.
    private let then: () -> StorageFailure?
    private let thenFailureTitle: String

    /// `sets` is the sets' Now, in pounds, which opens the sheet when `stated` is not in use. `then` runs once it is
    /// kept.
    convenience init(
        lift: Exercise,
        stated: StatedMax?,
        sets: Double?,
        measures: Measures,
        storage: any ExercisesStorage,
        then: @escaping () -> Void
    ) {
        let lasts = "Yours is used until you next log \(lift.name); then your sets take over."
        self.init(
            title: "Set est. 1RM",
            heading: nil,
            lift: lift,
            opened: stated.map { SetValues(pounds: $0.pounds, kilograms: $0.kilograms) } ?? SetValues(pounds: sets),
            line: sets.map { "From your sets it's \(measures.wholeWeightWithUnit($0)). " + lasts } ?? lasts,
            measures: measures,
            storage: storage,
            then: {
                then()
                return nil
            },
            thenFailureTitle: Self.keepFailed
        )
    }

    /// Start's ask for `lift`, which `program` works its weights out from (e4a's words). `then` asks for the next
    /// lift or begins the program; its failure is Start's.
    convenience init(
        asking lift: Exercise,
        for program: Program,
        measures: Measures,
        storage: any ExercisesStorage,
        then: @escaping () -> StorageFailure?
    ) {
        self.init(
            title: "Start \(program.name)",
            heading: "\(lift.name) has no est. 1RM yet",
            lift: lift,
            opened: SetValues(),
            line: "\(program.name) works out its weights from it. Your best guess is fine; your first sets correct it.",
            measures: measures,
            storage: storage,
            then: then,
            thenFailureTitle: "Could not start \(program.name)"
        )
    }

    private init(
        title: String,
        heading: String?,
        lift: Exercise,
        opened: SetValues,
        line: String,
        measures: Measures,
        storage: any ExercisesStorage,
        then: @escaping () -> StorageFailure?,
        thenFailureTitle: String
    ) {
        self.title = title
        self.heading = heading
        liftName = lift.name
        draft = measures.weight(of: opened) ?? ""
        self.opened = opened
        self.measures = measures
        self.line = line
        liftID = lift.id
        self.storage = storage
        self.then = then
        self.thenFailureTitle = thenFailureTitle
    }

    /// The weight typed, in pounds with its kilograms, when the table takes it: above nothing and under 10,000 lb.
    /// Typed as it opened, the number it opened on, whole.
    var kept: SetValues? {
        let typed = Double(draft).flatMap { $0 > 0 && measures.pounds(ofWeight: $0) < 10_000 ? $0 : nil }
        return typed.map { measures.holding($0, in: opened) }
    }

    /// ✓ is enabled while what is typed is a weight.
    public var canSave: Bool { kept != nil }

    /// ✓: kept and on to what comes next, or the failure said. Kept again on a retry: the same number twice is one.
    public func save() {
        guard let kept, let pounds = kept.pounds else { return }
        let write = { [storage, liftID] in
            try storage.setEstimatedMax(pounds, kilograms: kept.kilograms, for: liftID)
        }
        if let failed = StorageFailure.writing("Set est. 1RM", logger: Self.logger, write) {
            (failureTitle, failure) = (Self.keepFailed, failed)
        } else if let failed = then() {
            (failureTitle, failure) = (thenFailureTitle, failed)
        }
    }
}
