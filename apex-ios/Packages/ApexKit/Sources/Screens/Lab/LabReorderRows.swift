#if DEBUG
    import SwiftUI

    /// Reorder's Remaining rows, as the Workout session draws them (`ReorderList`), over three sample rows: a row's
    /// handle picks it up at the touch and drags it. The lab's stand-in for trying the tap its pick-up and drop play.
    struct LabReorderRows: View {
        /// Called on pick-up and on drop.
        let moved: () -> Void

        @State private var order = ["Barbell Row", "Incline Bench Press", "Face Pull"].map(Sample.init)

        struct Sample: Identifiable {
            let id: String
        }

        var body: some View {
            ReorderList(rows: order, lifted: moved) { id, place in
                guard let from = order.firstIndex(where: { $0.id == id }) else { return }
                order.insert(order.remove(at: from), at: place)
                moved()
            } content: { sample in
                Text(sample.id)
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.text)
            }
        }
    }
#endif
