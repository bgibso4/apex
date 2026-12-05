import SwiftUI

/// A set's row in Edit session that a swipe to the left slides open on its trash: a grey icon button, not red,
/// which removes the set (session-decisions, turn 9: "Delete looked cramped next to reps: now an icon-only trash
/// button (52px, row slides 64px)"; no Undo, turn 10: closing discards). A swipe back, or a short one, closes it.
/// The slide is `quick` (the demo's 180 ms), the row's going `smooth` (its 300 ms close).
/// Design: the demo's row (`height:46px`; the trash `width:52px`, 3 in from the row's top and foot, radius 10,
/// #2C3039, `borderTop`).
struct SwipeToTrash<Content: View>: View {
    let remove: () -> Void
    @ViewBuilder let content: Content

    @State private var offset: CGFloat = 0
    @State private var start: CGFloat = 0

    private typealias Metric = SwipeToTrashMetric

    var body: some View {
        ZStack(alignment: .trailing) {
            Button("Delete set", systemImage: "trash") {
                withAnimation(Tokens.Motion.smooth) { remove() }
                offset = 0
                start = 0
            }
            .labelStyle(.iconOnly)
            .buttonStyle(
                DrawnButtonStyle { label in
                    label
                        .font(Tokens.Typography.lead)
                        .foregroundStyle(Tokens.Color.text)
                        .frame(width: Metric.trash)
                        .frame(maxHeight: .infinity)
                        .background(Tokens.Color.borderTop, in: RoundedRectangle(cornerRadius: Tokens.Radius.card))
                }
            )
            .padding(.vertical, Metric.trashInset)
            .opacity(offset < 0 ? 1 : 0)
            content
                .offset(x: offset)
        }
        .frame(height: Metric.row)
        .clipped()
        .simultaneousGesture(
            DragGesture(minimumDistance: Metric.swipe)
                .onChanged { drag in
                    guard abs(drag.translation.width) > abs(drag.translation.height) else { return }
                    offset = min(0, max(Metric.open, start + drag.translation.width))
                }
                .onEnded { _ in
                    withAnimation(Tokens.Motion.quick) { offset = offset < Metric.open / 2 ? Metric.open : 0 }
                    start = offset
                }
        )
    }
}

private enum SwipeToTrashMetric {
    static let row: CGFloat = 46
    static let open: CGFloat = -64
    static let trash: CGFloat = 52
    static let trashInset: CGFloat = 3
    /// A drag this far along a row, more across than down, is a swipe and not a scroll.
    static let swipe: CGFloat = 12
}
