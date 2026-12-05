import ScreenModels
import SwiftUI

/// All exercises' Archived screen (13a): one card A–Z, a row "Archived Jul 2" under its name (14b) and its best at
/// the right; a swipe left shows the blue Unarchive capsule inside the card (13b, 15b), which brings it back; a tap
/// opens its Exercise detail, or closes a swipe that is open. "Nothing archived." with none. Pushed from the
/// Archived row at All exercises' foot, over the same model.
/// Design: the All Exercises Demo's Archived screen (design/export/app/exercises.dc.html; no mock: the renderer
/// finds nothing named Archived to tap): the capsule 40 tall, `padding:0 16px`, 12 from the right, 14/700 dark on
/// the accent, shown once the row has moved 8; the row opens 116 and snaps open past half of it, else shut, on
/// the demo's `cubic-bezier(0.32,0.72,0,1)`, the snappy spring here.
struct ArchivedExercisesScreen: View {
    @Bindable var model: AllExercisesModel
    @State private var swipe: Swipe?
    /// Where the row stood when the finger began to move it.
    @State private var dragBase: CGFloat?

    private struct Swipe: Equatable {
        let id: String
        var offset: CGFloat
    }

    private enum Metric {
        static let open: CGFloat = 116
        static let overshoot: CGFloat = 20
        static let shows: CGFloat = 8
        static let capsuleHeight: CGFloat = 40
        static let capsuleSides: CGFloat = 16
        static let capsuleEdge: CGFloat = 12
        static let rowSides: CGFloat = 16
        static let emptyPadding: CGFloat = 40
        static let dragStart: CGFloat = 6
    }

    var body: some View {
        PushedPage(title: "Archived") {
            VStack(spacing: 0) {
                switch model.page {
                case .loaded:
                    if model.archived.isEmpty {
                        Text("Nothing archived.")
                            .font(Tokens.Typography.note)
                            .foregroundStyle(Tokens.Color.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Metric.emptyPadding)
                    } else {
                        Card(padding: .card(top: 0, bottom: 0, sides: 0)) {
                            VStack(spacing: 0) {
                                ForEach(Array(model.archived.enumerated()), id: \.element.id) { place, row in
                                    if place > 0 { Hairline() }
                                    swipeable(row)
                                }
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: Tokens.Radius.card))
                    }
                case .failed(let failure): StorageFailedView(failure: failure)
                }
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
        }
        .background { ScreenField() }
        .onAppear(perform: model.appear)
        .failureAlert("Could not unarchive the exercise", failure: $model.writeFailure)
    }

    private func offset(of id: String) -> CGFloat { swipe?.id == id ? swipe?.offset ?? 0 : 0 }

    private func swipeable(_ row: ExerciseRow) -> some View {
        let offset = offset(of: row.id)
        return ZStack(alignment: .trailing) {
            Button("Unarchive") {
                swipe = nil
                model.unarchive(row.id)
            }
            .buttonStyle(
                DrawnButtonStyle { label in
                    label
                        .font(Tokens.Typography.cardName)
                        .foregroundStyle(Tokens.Color.onAccent)
                        .padding(.horizontal, Metric.capsuleSides)
                        .frame(height: Metric.capsuleHeight)
                        .background(Tokens.Color.accent, in: .capsule)
                }
            )
            .padding(.trailing, Metric.capsuleEdge)
            .opacity(offset < -Metric.shows ? 1 : 0)
            ExerciseRowView(row: row)
                .padding(.leading, Metric.rowSides)
                .padding(.trailing, Metric.rowSides - Metric.capsuleEdge)
                .background(Tokens.Color.cardBase)
                .contentShape(Rectangle())
                .offset(x: offset)
                .onTapGesture {
                    if offset < 0 {
                        withAnimation(Tokens.Motion.snappy) { swipe = nil }
                    } else {
                        model.open(row.id)
                    }
                }
                .simultaneousGesture(drag(row.id))
                .accessibilityIdentifier("archived.\(row.id)")
        }
    }

    private func drag(_ id: String) -> some Gesture {
        DragGesture(minimumDistance: Metric.dragStart)
            .onChanged { drag in
                guard abs(drag.translation.width) > abs(drag.translation.height) else { return }
                let base = dragBase ?? offset(of: id)
                dragBase = base
                let moved = min(0, max(-Metric.open - Metric.overshoot, base + drag.translation.width))
                swipe = Swipe(id: id, offset: moved)
            }
            .onEnded { _ in
                dragBase = nil
                guard let shown = swipe, shown.id == id else { return }
                withAnimation(Tokens.Motion.snappy) {
                    swipe = shown.offset < -Metric.open / 2 ? Swipe(id: id, offset: -Metric.open) : nil
                }
            }
    }
}
