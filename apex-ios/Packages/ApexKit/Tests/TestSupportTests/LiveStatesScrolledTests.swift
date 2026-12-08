import ScreenModels
import TestSupport
import Testing

struct LiveStatesScrolledTests {
    /// The timed and to-failure mocks are the Exercises part scrolled to its end, the open card (Suitcase Carry,
    /// Plank) above Continue: that card is the state's point. It is the page's last card, so the picture scrolls to
    /// the end, and a fixture that moved it off the end would leave the picture without it.
    @Test(arguments: [DesignedState.liveTimed, .liveFailure])
    func theOpenCardIsTheLastAndThePictureScrollsToIt(state: DesignedState) {
        let model = state.appModel()
        guard let live = model.workout.live else {
            Issue.record("\(state.rawValue) shows no live workout")
            return
        }
        #expect(live.part == .exercises)
        #expect(live.openExercise != nil)
        #expect(live.openExercise == live.workout.exercises.last?.exercise.id)
        #expect(state.scrolled == .infinity)
    }
}
