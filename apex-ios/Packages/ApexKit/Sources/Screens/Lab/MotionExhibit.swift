#if DEBUG
    import ScreenModels
    import SwiftUI

    /// The lab's Motion exhibit. On trial: the snappy spring's bounce (issue 93), on a row let go after a drag.
    /// The set ticks beside it pop as the tokens say: Ben picked that pop here, and it takes no bounce.
    struct MotionExhibit: View {
        @State private var bounce = LabTrial.snappyBounce(token: Tokens.Motion.snappyBounce)
        @State private var ticked: Set<Int> = []

        /// The sample rows: enough to tick a few in a row, as in a workout.
        private static let sets = 1...3

        var body: some View {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                Eyebrow(text: "Sets")
                Card {
                    VStack(spacing: 0) {
                        ForEach(Self.sets, id: \.self) { set in
                            SnapBackRow(bounce: bounce.tried) { row(for: set) }
                        }
                    }
                }
                Eyebrow(text: "Bounce")
                    .padding(.top, Tokens.Spacing.sectionGap)
                Picker("Bounce", selection: $bounce.tried) {
                    ForEach(bounce.options, id: \.self) { option in
                        Text(option.formatted()).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                Text("Drag a row left and let go. The token is \(bounce.token.formatted()). The tick takes no bounce.")
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
            .padding(.horizontal, Tokens.Spacing.screenPadding)
            .padding(.top, Tokens.Spacing.contentTop)
            .frame(maxHeight: .infinity, alignment: .top)
            .background { ScreenField() }
            .navigationTitle(LabExhibit.motion.title)
        }

        private func row(for set: Int) -> some View {
            HStack {
                Text("Set \(set)")
                    .font(Tokens.Typography.cardName)
                    .foregroundStyle(Tokens.Color.text)
                Spacer()
                SetTick(look: ticked.contains(set) ? .logged : .available) {
                    ticked.formSymmetricDifference([set])
                }
            }
        }
    }
#endif
