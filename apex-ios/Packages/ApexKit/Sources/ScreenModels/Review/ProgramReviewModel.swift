import Core
import Observation
import Training

/// The Program review's model (plan 2026-12-03-program-review): the frame shown, the taps between frames, the
/// Personal records opened in place, and the two ways out, ✕ and View program summary, which the app answers.
/// Frames never move on by themselves (owner: "Tap to move between frames").
@Observable public final class ProgramReviewModel: Identifiable {
    /// Where the review is left for.
    public enum Leaving: Sendable {
        /// ✕: Home.
        case home
        /// View program summary: the run's Program summary, over Home.
        case summary
    }

    /// The review, or the failure of the read it comes from.
    public let page: Loaded<ProgramReview>
    /// The frame shown, from 0.
    public private(set) var frame = 0
    /// "and N more" tapped: every Personal record shown (4c). It stays open for the visit.
    public private(set) var recordsOpen = false
    /// The run's Program summary, which View program summary opens (its Back lands on Home).
    let summary: ProgramSummaryModel
    /// Set by the app: closes the review for where it is left for.
    var leave: ((Leaving) -> Void)?

    /// The review of `program`'s run from `summary`, its weights worded in `units`.
    init(summary: ProgramSummaryModel, of program: Program, units: Loaded<Units>) {
        self.summary = summary
        switch (summary.page, units) {
        case (.loaded(let report), .loaded(let units)):
            page = .loaded(ProgramReview(report, of: program, measures: Measures(units)))
        case (.failed(let failure), _), (_, .failed(let failure)):
            page = .failed(failure)
        }
    }

    /// How many frames there are: none when the read failed.
    public var frameCount: Int {
        guard case .loaded(let review) = page else { return 0 }
        return review.frames.count
    }

    /// Whether the last frame is shown: View program summary is blue there.
    public var isOnLastFrame: Bool { frame == frameCount - 1 }

    /// A tap on the right half: the next frame. Nothing on the last.
    public func next() {
        if frame < frameCount - 1 { frame += 1 }
    }

    /// A tap on the left half: the frame before. Nothing on the first.
    public func previous() {
        if frame > 0 { frame -= 1 }
    }

    /// "and N more": the rest of the Personal records, in place. Not a tap between frames.
    public func openRecords() {
        recordsOpen = true
    }

    /// ✕.
    public func close() {
        leave?(.home)
    }

    /// View program summary.
    public func viewSummary() {
        leave?(.summary)
    }
}
