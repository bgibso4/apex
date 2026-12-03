import SwiftUI

/// Reorder's Remaining rows and their drag (APEX README, "Workout session, Reorder"; the live demo's Reorder): rows
/// 52 tall and 8 apart, a list handle on the left; press and hold a row to pick it up, as the system's lists do,
/// then drag. The lifted row takes the accent border and a slight tilt, grows 2% and follows the finger, the rows it
/// passes step aside, and a dashed accent slot shows where it will land (the demo's `round(dy / 60)`). Shared with
/// the device lab's Haptics exhibit, which tries its tap.
struct ReorderList<Row: Identifiable, Content: View>: View where Row.ID: Sendable {
    let rows: [Row]
    /// A row picked up.
    let lifted: () -> Void
    /// A row dropped at a place among the rows.
    let dropped: (Row.ID, Int) -> Void
    @ViewBuilder let content: (Row) -> Content

    /// The row picked up and how far it has been dragged. Gesture state, so a gesture the scroll view or the sheet
    /// takes away puts the row down without a drop.
    @GestureState private var hold: Hold?

    private struct Hold: Equatable {
        let id: Row.ID
        let drag: CGFloat
    }

    /// The demo's rows: `height:52px; margin-bottom:8px` (`PITCH = 60`).
    private enum Metric {
        static var rowHeight: CGFloat { 52 }
        static var gap: CGFloat { 8 }
        static var pitch: CGFloat { rowHeight + gap }
        static var liftBorder: CGFloat { 1.5 }
        static var restBorder: CGFloat { 1 }
        static var liftScale: CGFloat { 1.02 }
        static var liftTilt: Angle { .degrees(1) }
        /// The slot's dash: `border:1.5px dashed`.
        static var dash: [CGFloat] { [6, 4] }
        static var slotOpacity: Double { 0.6 }
        static var slotFillOpacity: Double { 0.08 }
    }

    var body: some View {
        VStack(spacing: Metric.gap) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                item(row, at: index)
            }
        }
        .overlay(alignment: .top) {
            if let target {
                RoundedRectangle(cornerRadius: Tokens.Radius.nested)
                    .fill(Tokens.Color.accent.opacity(Metric.slotFillOpacity))
                    .strokeBorder(
                        Tokens.Color.accent.opacity(Metric.slotOpacity),
                        style: StrokeStyle(lineWidth: Metric.liftBorder, dash: Metric.dash)
                    )
                    .frame(height: Metric.rowHeight)
                    .offset(y: CGFloat(target.to) * Metric.pitch)
                    .zIndex(-1)
            }
        }
    }

    /// Where the lifted row came from and where it would land.
    private var target: (from: Int, to: Int)? {
        guard let hold, let from = rows.firstIndex(where: { $0.id == hold.id }) else { return nil }
        return (from, Self.place(from: from, drag: hold.drag, count: rows.count))
    }

    private static func place(from: Int, drag: CGFloat, count: Int) -> Int {
        min(max(from + Int((drag / Metric.pitch).rounded()), 0), count - 1)
    }

    private func item(_ row: Row, at index: Int) -> some View {
        let isLifted = hold?.id == row.id
        return HStack(spacing: Tokens.Spacing.cardGap) {
            Image(systemName: "line.3.horizontal")
                .foregroundStyle(Tokens.Color.textMuted)
            content(row)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: Metric.rowHeight)
        .padding(.horizontal, Tokens.Spacing.sectionLabelGap)
        .background {
            RoundedRectangle(cornerRadius: Tokens.Radius.nested)
                .fill(Tokens.Color.cardTop)
                .strokeBorder(
                    isLifted ? Tokens.Color.accent : Tokens.Color.border,
                    lineWidth: isLifted ? Metric.liftBorder : Metric.restBorder)
        }
        .scaleEffect(isLifted ? Metric.liftScale : 1)
        .rotationEffect(isLifted ? Metric.liftTilt : .zero)
        .offset(y: isLifted ? hold?.drag ?? 0 : shift(of: index))
        .zIndex(isLifted ? 1 : 0)
        .contentShape(.rect)
        .animation(Tokens.Motion.quick, value: isLifted)
        .animation(Tokens.Motion.quick, value: target?.to)
        .gesture(
            // Measured in the window's space: the row moves under the finger, so its own space would move too.
            LongPressGesture()
                .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .global))
                .updating($hold) { value, hold, _ in
                    guard case .second(true, let moving) = value else { return }
                    hold = Hold(id: row.id, drag: moving?.translation.height ?? 0)
                }
                .onEnded { value in
                    guard case .second(true, let moving) = value else { return }
                    let place = Self.place(from: index, drag: moving?.translation.height ?? 0, count: rows.count)
                    withAnimation(Tokens.Motion.smooth) { dropped(row.id, place) }
                }
        )
        .onChange(of: isLifted) { _, isLifted in
            if isLifted { lifted() }
        }
    }

    /// A row the lifted one passes steps aside into the place it left (the demo's `shift`).
    private func shift(of index: Int) -> CGFloat {
        guard let target else { return 0 }
        if target.from < index, index <= target.to { return -Metric.pitch }
        if target.to <= index, index < target.from { return Metric.pitch }
        return 0
    }
}
