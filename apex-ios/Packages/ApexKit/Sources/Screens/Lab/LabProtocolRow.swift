#if DEBUG
    import SwiftUI

    /// A warm-up protocol's row, as the Workout session draws it: its name, a short line under it, and the round
    /// tick on the right (APEX README, "Workout session, Warm-up and Post-workout tabs"). The lab's stand-in: its
    /// steps do not open.
    struct LabProtocolRow: View {
        /// Called on every tick and untick.
        let toggled: () -> Void
        @State private var isTicked = false

        var body: some View {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Hip mobility")
                        .font(Tokens.Typography.lead)
                        .foregroundStyle(Tokens.Color.text)
                    Text("5 exercises · 5 min")
                        .font(Tokens.Typography.helper)
                        .foregroundStyle(Tokens.Color.textSecondary)
                }
                Spacer()
                SetTick(look: isTicked ? .logged : .available) {
                    isTicked.toggle()
                    toggled()
                }
            }
        }
    }
#endif
