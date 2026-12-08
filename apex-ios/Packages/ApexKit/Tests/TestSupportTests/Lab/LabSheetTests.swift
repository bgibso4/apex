#if DEBUG
    import ScreenModels
    import Testing

    @testable import TestSupport

    /// The device lab's Sheets exhibit: each row opens the app with its sheet up, on sample data in memory.
    @MainActor struct LabSheetTests {
        @Test func everyRowButNoteAndReorderOpensAStateThatPresentsItsSheet() {
            let byState = LabSheet.allCases.filter { $0 != .note && $0 != .reorder }

            #expect(byState.allSatisfy { $0.state.presentsOverScreen })
        }

        @Test func noteOpensOverTheLiveWorkout() {
            #expect(LabSheet.note.appModel().workout.live?.noteSheet != nil)
        }

        @Test func reorderOpensOverTheLiveWorkout() {
            #expect(LabSheet.reorder.appModel().workout.live?.reorderSheet != nil)
        }

        @Test func noTwoRowsShareAName() {
            #expect(Set(LabSheet.allCases.map(\.title)).count == LabSheet.allCases.count)
        }
    }
#endif
