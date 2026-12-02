import Core
import Foundation
import ScreenModels
import Store
import Training

extension DesignedState {
    /// What the state's mock shows of the live workout: its part, and the card or sheet it has open; for Workout
    /// complete, Finish.
    @MainActor func show(on live: LiveWorkoutModel) {
        switch self {
        case .liveExercises, .liveAllLogged: live.show(.exercises)
        case .livePostWorkout: live.show(.postWorkout)
        case .liveSetEditor:
            live.show(.exercises)
            live.edit("barbell-row", set: 1)
        case .liveTimed:
            live.show(.exercises)
            live.open("suitcase-carry")
        case .liveTimeEditor:
            live.show(.exercises)
            live.open("suitcase-carry")
            live.edit("suitcase-carry", set: 1)
        case .liveRPE, .livePrompt:
            // The demo's Effort slider: Barbell Row rated and still open, before the slider is let go; its prompt
            // jump, rated 6 and asking.
            live.show(.exercises)
            live.open("barbell-row")
        case .liveComplete, .sessionRead, .sessionEdit: live.confirmFinish()
        case .liveSkip:
            // The demo's Skip sheet: Finish workout on the last part, with five exercises not logged.
            live.show(.postWorkout)
            live.askToFinish()
        default: break
        }
    }
}
