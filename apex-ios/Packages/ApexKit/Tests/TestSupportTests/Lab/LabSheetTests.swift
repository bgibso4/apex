#if DEBUG
    import ScreenModels
    import Testing

    @testable import TestSupport

    /// The device lab's Sheets exhibit: each row opens the app with its sheet up, on sample data in memory.
    @MainActor struct LabSheetTests {
        @Test func everyRowButNoteReorderAndEditLinkOpensAStateThatPresentsItsSheet() {
            let byState = LabSheet.allCases.filter { ![.note, .reorder, .editLink].contains($0) }

            #expect(byState.allSatisfy { $0.state.presentsOverScreen })
        }

        @Test func noteOpensOverTheLiveWorkout() {
            #expect(LabSheet.note.appModel().workout.live?.noteSheet != nil)
        }

        @Test func reorderOpensOverTheLiveWorkout() {
            #expect(LabSheet.reorder.appModel().workout.live?.reorderSheet != nil)
        }

        @Test func editLinkOpensOnExerciseDetailsFirstLink() {
            let app = LabSheet.editLink.appModel()

            guard case .exercise(let detail, nil)? = app.progress.path.last else {
                Issue.record("Exercise detail is not open")
                return
            }
            #expect(detail.linkBeingEdited != nil)
        }

        @Test func noTwoRowsShareAName() {
            #expect(Set(LabSheet.allCases.map(\.title)).count == LabSheet.allCases.count)
        }
    }
#endif
