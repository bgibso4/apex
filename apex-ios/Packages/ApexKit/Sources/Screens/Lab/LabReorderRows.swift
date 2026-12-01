#if DEBUG
    import SwiftUI

    /// Reorder's Remaining rows, as the Workout session draws them: one 52 px row an exercise, a list handle on the
    /// left; the lifted row takes a 1.5 px accent border and a slight tilt, grows 2% and follows the finger, and
    /// drops into its slot (APEX README, "Workout session, Reorder" and the Workout flow's motion). The lab's
    /// stand-in: press and hold a row to pick it up, as the system's lists do, then drag.
    struct LabReorderRows: View {
        /// Called on pick-up and on drop.
        let moved: () -> Void

        @State private var order = ["Barbell Row", "Incline Bench Press", "Face Pull"]
        /// The row picked up and how far it has been dragged. Gesture state, so a gesture the scroll view or the
        /// sheet takes away puts the row down without a drop.
        @GestureState private var hold: Hold?

        private struct Hold: Equatable {
            let name: String
            let drag: CGFloat
        }

        private static let rowHeight: CGFloat = 52
        private static let liftBorder: CGFloat = 1.5
        private static let liftScale: CGFloat = 1.02
        private static let liftTilt = Angle.degrees(1)

        var body: some View {
            VStack(spacing: 0) {
                ForEach(order, id: \.self) { name in
                    row(name)
                }
            }
        }

        private func row(_ name: String) -> some View {
            let isLifted = hold?.name == name
            return HStack(spacing: Tokens.Spacing.cardGap) {
                Image(systemName: "line.3.horizontal")
                    .foregroundStyle(Tokens.Color.textMuted)
                Text(name)
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.text)
                Spacer()
            }
            .frame(height: Self.rowHeight)
            .padding(.horizontal, Tokens.Spacing.sectionLabelGap)
            .background {
                if isLifted {
                    RoundedRectangle(cornerRadius: Tokens.Radius.nested)
                        .fill(Tokens.Color.cardTop)
                        .strokeBorder(Tokens.Color.accent, lineWidth: Self.liftBorder)
                }
            }
            .scaleEffect(isLifted ? Self.liftScale : 1)
            .rotationEffect(isLifted ? Self.liftTilt : .zero)
            .offset(y: isLifted ? hold?.drag ?? 0 : 0)
            .zIndex(isLifted ? 1 : 0)
            .contentShape(.rect)
            .animation(Tokens.Motion.quick, value: isLifted)
            .gesture(
                // Measured in the window's space: the row moves under the finger, so its own space would move too.
                LongPressGesture()
                    .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .global))
                    .updating($hold) { value, hold, _ in
                        guard case .second(true, let moving) = value else { return }
                        hold = Hold(name: name, drag: moving?.translation.height ?? 0)
                    }
                    .onEnded { value in
                        guard case .second(true, let moving) = value else { return }
                        drop(name, by: moving?.translation.height ?? 0)
                    }
            )
            .onChange(of: isLifted) { _, isLifted in
                if isLifted { moved() }
            }
        }

        private func drop(_ name: String, by drag: CGFloat) {
            guard let from = order.firstIndex(of: name) else { return }
            let target = min(max(from + Int((drag / Self.rowHeight).rounded()), 0), order.count - 1)
            withAnimation(Tokens.Motion.smooth) {
                order.move(fromOffsets: [from], toOffset: target > from ? target + 1 : target)
            }
            moved()
        }
    }
#endif
