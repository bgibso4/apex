import Foundation
import Training

/// ••• › Set est. 1RM (exercise-decisions turn 54, e1a and e2a; plan 2026-12-03-set-est-1rm): his number for the
/// lift, his until he next logs it (`StatedMax`), and the page's Now says so (e3c).
extension ExerciseDetailModel {
    /// The menu has Set est. 1RM for a main lift: only a main lift's page has an est. 1RM (NEEDS BEN).
    public var canSetMax: Bool { isMainLift }

    /// Opens the sheet on his number while it is his, else the sets' Now, else nothing.
    public func openSetMax() {
        guard canSetMax else { return }
        let setsNow: Double? = if case .loaded(let page) = page { page.setsNow } else { nil }
        let mine: Double? = if case .loaded(let page) = page, page.nowLabel != "Now" { stated?.pounds } else { nil }
        let lift = exercise
        settingMax = SetMaxModel(lift: lift, stated: mine, sets: setsNow) { [weak self] pounds in
            guard let self else { return nil }
            let failure = StorageFailure.writing("Set est. 1RM", logger: Self.logger) {
                try storage.setEstimatedMax(pounds, for: lift.id)
            }
            if failure == nil {
                settingMax = nil
                reload()
            }
            return failure
        }
    }
}
