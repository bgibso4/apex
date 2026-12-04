import Foundation
import ScreenModels
import Training

extension DesignedState {
    /// What the state's mock shows of the live workout: its part, and the card or sheet it has open; for Workout
    /// complete, Finish.
    @MainActor func show(on live: LiveWorkoutModel) {
        if let opened = openedExercise {
            live.show(.exercises)
            live.open(opened)
        }
        switch self {
        case .liveExercises, .liveAllLogged: live.show(.exercises)
        case .livePostWorkout: live.show(.postWorkout)
        case .liveSetEditor, .liveSetEditorKilograms:
            live.show(.exercises)
            live.edit("barbell-row", set: 1)
        case .liveTimeEditor: live.edit("suitcase-carry", set: 1)
        case .liveEditSets: live.editSets()
        case .liveComplete, .liveCompleteKilograms, .sessionRead, .sessionReadKilograms, .sessionEdit,
            .sessionEditKilograms:
            live.confirmFinish()
        case .liveSkip:
            // The demo's Skip sheet: Finish workout on the last part, with five exercises not logged.
            live.show(.postWorkout)
            live.askToFinish()
        default: break
        }
    }

    /// The card the state's mock has open on the Exercises part, by its exercise. The demo's Effort slider is
    /// Barbell Row rated and still open, before the slider is let go; its prompt jump, rated 6 and asking.
    private var openedExercise: Exercise.ID? {
        switch self {
        case .liveTimed, .liveTimeEditor: "suitcase-carry"
        case .liveFailure: "plank"
        case .liveRPE, .livePrompt, .liveKilograms, .liveEditSets: "barbell-row"
        default: nil
        }
    }
}
