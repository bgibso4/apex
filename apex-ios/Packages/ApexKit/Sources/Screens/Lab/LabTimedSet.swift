#if DEBUG
    import ScreenModels
    import SwiftUI

    /// A timed set's row, as the Workout session draws it: the set's number, its time, and the round control at the
    /// end that carries the state: ▶ to start, ■ while it runs, then the moss tick; a set time counts down, stops
    /// itself at zero and can be cut short with ■ (APEX README, "Workout session, timed sets"). The lab's stand-in:
    /// a short set time, so it runs out at a desk, and the clock in the row rather than at the card's top right.
    struct LabTimedSet: View {
        /// Called on ▶.
        let started: () -> Void
        /// Called on ■, and when the time runs out.
        let stopped: () -> Void
        /// Called when the tick is tapped, which un-logs the set.
        let unlogged: () -> Void

        private enum Phase: Equatable {
            case ready
            case running(left: Int)
            case done
        }

        @State private var phase = Phase.ready

        /// The README's set column; the time takes the reps' place, the load column left empty.
        private static let setColumn: CGFloat = 30
        private static let loadColumn: CGFloat = 76

        var body: some View {
            HStack(spacing: 0) {
                Text("1")
                    .font(Tokens.Typography.value)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .frame(width: Self.setColumn, alignment: .leading)
                Spacer().frame(width: Self.loadColumn)
                Text(Duration.seconds(left).formatted(.time(pattern: .minuteSecond)))
                    .font(Tokens.Typography.recordValue)
                    .foregroundStyle(phase == .done ? Tokens.Color.textDim : Tokens.Color.text)
                Spacer(minLength: 0)
                control
            }
            .task(id: phase) {
                guard case .running(let left) = phase else { return }
                // Cancelled by ■: the set is stopped where it stood.
                guard (try? await Task.sleep(for: .seconds(1))) != nil else { return }
                if left == 1 {
                    phase = .done
                    stopped()
                } else {
                    phase = .running(left: left - 1)
                }
            }
        }

        private var left: Int {
            if case .running(let left) = phase { left } else { HapticTrials.timedSetSeconds }
        }

        @ViewBuilder private var control: some View {
            switch phase {
            case .ready:
                LabRoundControl(symbol: "play.fill") {
                    phase = .running(left: HapticTrials.timedSetSeconds)
                    started()
                }
            case .running:
                LabRoundControl(symbol: "stop.fill") {
                    phase = .done
                    stopped()
                }
            case .done:
                SetTick(isTicked: true) {
                    phase = .ready
                    unlogged()
                }
            }
        }
    }
#endif
