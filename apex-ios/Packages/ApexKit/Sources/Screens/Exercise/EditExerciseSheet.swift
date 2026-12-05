import ScreenModels
import SwiftUI

/// Edit exercise (exercise turns 31b, 32b, 35b, 36b, 37a): a sheet only as tall as its fields, the exercise form
/// New exercise also draws (`ExerciseFormFields`), its ✓ grey without a name. A write that fails is said over it,
/// and it stays.
/// Design: design/export/app/exercise.dc.html, the edit sheet (`xSheet`).
struct EditExerciseSheet: View {
    @Bindable var model: EditExerciseModel

    var body: some View {
        SheetFrame(
            title: "Edit exercise", line: nil, height: .content, done: model.save, canBeDone: model.draft.canSave
        ) {
            ExerciseFormFields(draft: model.draft, typeLine: model.typeLine, focusesName: .never) { EmptyView() }
        }
        .failureAlert("Could not keep the exercise", failure: $model.failure)
    }
}
