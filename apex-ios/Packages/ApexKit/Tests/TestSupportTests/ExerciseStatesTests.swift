import ScreenModels
import TestSupport
import Testing

/// The exercise states whose model is more than Exercise detail opened.
struct ExerciseStatesTests {
    /// The demo's Add link tapped on Back Squat: the short sheet open and empty, its ✓ grey.
    @MainActor @Test func addLinkIsBackSquatWithItsEmptySheetOpen() {
        let app = DesignedState.exerciseAddLink.appModel()
        guard case .exercise(let detail, nil)? = app.progress.path.last else {
            Issue.record("Exercise detail is not open")
            return
        }
        #expect(detail.title == "Back Squat")
        #expect(detail.linkBeingAdded?.isEmpty == true)
        #expect(!detail.canAddLink)
        #expect(DesignedState.exerciseAddLink.presentsOverScreen)
    }
}
