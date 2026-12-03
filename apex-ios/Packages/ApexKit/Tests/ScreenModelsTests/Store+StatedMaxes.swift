import Store
import TestSupport
import Training

extension Store {
    /// States an est. 1RM for each of a sample program's main lifts, so its Start begins at once and asks for none
    /// (exercise-decisions e4a).
    func stateEveryMainLift(of id: Program.ID, pounds: Double = 200) throws {
        for lift in try Program.sample(id).mainLifts {
            try setEstimatedMax(pounds, for: lift.lift.id)
        }
    }
}
