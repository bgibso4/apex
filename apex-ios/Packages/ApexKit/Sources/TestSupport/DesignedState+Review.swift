import Core
import Foundation
import ScreenModels
import Store
import Training

extension DesignedState {
    /// The Program Review Demo (design/export/app/review.dc.html): the History sample's Pillars done to its last
    /// session, Saturday Oct 17, with what the Program summary's sample adds (protocols ticked, efforts rated, rep
    /// records), and that session's Done tapped on the same day, so the review is open over the app. A frame is
    /// reached as the demo's taps reach it, `shown` its id; Personal records' "and N more" tapped for
    /// `review.recordsMore`. The numbers are the sample's, not the demo's.
    @MainActor func review(at shown: String) -> AppModel {
        var lastWorkout: UUID?
        let programs = ProgramsModel.samples(programs: Program.samplesForHistory, today: Self.reviewDay) { store in
            try HistoryFixture.write(
                into: store, programs: Program.samplesForHistory, through: Self.reviewDay, forSummary: true)
            lastWorkout = try store.history().runs.last?.workouts.last?.id
        }
        let app = AppModel(home: HomeModel(programs: programs, recovery: SampleRecovery()))
        guard let last = lastWorkout else { fatalError("The fixture run has no workout") }
        app.openReview(after: last)
        guard let review = app.review, case .loaded(let page) = review.page else {
            fatalError("The fixture review did not open")
        }
        guard let frame = page.frames.firstIndex(where: { $0.id == shown }) else {
            fatalError("The fixture review has no \(shown) frame")
        }
        for _ in 0..<frame { review.next() }
        if self == .reviewRecordsMore { review.openRecords() }
        return app
    }

    /// The day of the run's last session, Saturday.
    private static let reviewDay = Day.fixture("2026-10-17")

    /// The review's frame the state shows (`ProgramReview.Frame.id`); nil for a state that is not the review's.
    var reviewFrame: String? {
        switch self {
        case .reviewProgram: "program"
        case .reviewShowedUp: "showedUp"
        case .reviewStronger: "stronger"
        case .reviewRecords, .reviewRecordsMore: "records"
        case .reviewExtraWork: "extraWork"
        case .reviewEnd: "end"
        default: nil
        }
    }
}
