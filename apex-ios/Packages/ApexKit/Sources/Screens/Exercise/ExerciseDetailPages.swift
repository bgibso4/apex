import ScreenModels
import SwiftUI

/// Exercise detail, or one of its Show all pages over it: what a tab's path pushes for an exercise.
struct ExerciseDetailPages: View {
    let model: ExerciseDetailModel
    /// Nil is Exercise detail itself.
    let subpage: ExerciseDetailModel.Subpage?

    var body: some View {
        switch subpage {
        case nil: ExerciseDetailScreen(model: model)
        case .records: RepRecordsScreen(model: model)
        case .sessions: ExerciseSessionsScreen(model: model)
        }
    }
}
