import ScreenModels
import SwiftUI

/// New exercise from inside the live workout's Swap and Add exercise (Ben's pick C, 2026-12-04): All exercises' form
/// (`NewExerciseForm`) on a page pushed inside the picker's sheet, never a sheet on it, with the back chevron at the
/// left and ✓ at the right, grey until there is a name. It opens with the name the search found nothing for, typing,
/// so ✓ is blue at once (n-a-form, `docs/decisions/2026-12-04-new-exercise-in-picker/`). The chevron goes back to
/// the list as it was left. No edge swipe back: with the sheet's bar hidden it does not go back (design/README.md,
/// 2026-12-03, a phone check for Ben).
struct NewExercisePage: View {
    let model: NewExerciseModel

    var body: some View {
        SheetPage<NewExerciseForm, Never>(
            title: "New exercise",
            line: nil,
            done: model.save,
            canBeDone: model.draft.canSave,
            trailing: nil,
            headerHeight: .constant(nil),
            contentHeight: .constant(nil),
            barHeight: .constant(0),
            isPushed: true,
            content: NewExerciseForm(model: model, focusesName: .always)
        )
        // The sheet's bar stays hidden, as on its first page, and the sheet's fill shows through.
        .toolbar(.hidden, for: .navigationBar)
        .containerBackground(.clear, for: .navigation)
    }
}
