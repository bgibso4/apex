import ScreenModels
import SwiftUI

/// All exercises' New exercise (r9a): the large sheet, its ✓ grey until a name, holding New exercise's form
/// (`NewExerciseForm`), the name typed from empty.
struct NewExerciseSheet: View {
    let model: NewExerciseModel

    var body: some View {
        SheetFrame(title: "New exercise", line: nil, done: model.save, canBeDone: model.draft.canSave) {
            NewExerciseForm(model: model, focusesName: .whileEmpty)
        }
    }
}
