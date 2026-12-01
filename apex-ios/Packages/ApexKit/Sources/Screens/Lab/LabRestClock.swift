#if DEBUG
    import ScreenModels
    import SwiftUI

    /// A rest counting down at the top right of an exercise card, labelled Rest, as the Workout session draws it
    /// (APEX README, "Workout session, timed sets": "the rest that follows is labelled Rest"). The lab's stand-in:
    /// a tap starts a short rest, so its end is felt at a desk.
    struct LabRestClock: View {
        /// Called when the rest reaches zero.
        let reachedZero: () -> Void
        @State private var left: Int?

        var body: some View {
            Button {
                left = HapticTrials.restSeconds
            } label: {
                HStack {
                    Text(left == nil ? "Tap to rest \(HapticTrials.restSeconds) s" : "Resting")
                        .font(Tokens.Typography.value)
                        .foregroundStyle(Tokens.Color.textSecondary)
                    Spacer()
                    Text("Rest")
                        .font(Tokens.Typography.metricLabel)
                        .foregroundStyle(Tokens.Color.textSecondary)
                    Text(Duration.seconds(left ?? HapticTrials.restSeconds).formatted(.time(pattern: .minuteSecond)))
                        .font(Tokens.Typography.recordValue)
                        .foregroundStyle(left == nil ? Tokens.Color.textDim : Tokens.Color.text)
                }
                .frame(minHeight: Tokens.Size.tapTarget)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .task(id: left) {
                guard let left, left > 0 else { return }
                // Cancelled when the rest is started again: the new one counts from the top.
                guard (try? await Task.sleep(for: .seconds(1))) != nil else { return }
                if left == 1 {
                    self.left = nil
                    reachedZero()
                } else {
                    self.left = left - 1
                }
            }
        }
    }
#endif
