import Foundation
import Training

/// ••• › Set est. 1RM (exercise-decisions turn 54, e1a and e2a; plan 2026-12-03-set-est-1rm): his number for the
/// lift, his until he next logs it (`StatedMax`), and the page's Now says so (e3c).
extension ExerciseDetailModel {
    /// The menu has Set est. 1RM for a main lift: only a main lift's page has an est. 1RM (NEEDS BEN).
    public var canSetMax: Bool { isMainLift }

    /// Opens the sheet on his number while it is his, else the sets' Now, else nothing: today's, whatever page or
    /// chip is shown.
    public func openSetMax() {
        guard canSetMax else { return }
        let today = todaysPage()
        let lift = exercise
        let mine = today?.isStated == true ? stated : nil
        let measures = storage.readMeasures(logger: Self.logger)
        settingMax = SetMaxModel(
            lift: lift, stated: mine, sets: today?.setsNow, measures: measures, storage: storage
        ) { [weak self] in
            self?.settingMax = nil
            self?.reload()
        }
    }
}
