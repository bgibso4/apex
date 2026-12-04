#if DEBUG
    import ScreenModels
    import SwiftUI

    /// Set rows of a weighted exercise, as the Workout session draws them: the set's number, the weight and the reps
    /// in their fixed columns, the round tick at the end (APEX README, "Workout session, set rows" and "set ticks").
    /// A PR's row shows the PR tag beside its reps while ticked ("Workout session, PRs"). The lab's stand-in.
    struct LabSetRows: View {
        struct Set: Identifiable {
            let number: Int
            let weight: String
            let reps: String
            var isRecord = false

            var id: Int { number }
        }

        static let sample: [Set] = [
            .init(number: 1, weight: Measures.standard.weightWithUnit(95), reps: "8"),
            .init(number: 2, weight: Measures.standard.weightWithUnit(95), reps: "8"),
            .init(number: 3, weight: Measures.standard.weightWithUnit(95), reps: "8"),
        ]

        let sets: [Set]
        /// Called with whether the set is now ticked.
        let toggled: (Bool) -> Void
        @State private var ticked: Swift.Set<Int>

        init(sets: [Set], startTicked: Bool = false, toggled: @escaping (Bool) -> Void) {
            self.sets = sets
            self.toggled = toggled
            _ticked = State(initialValue: startTicked ? Swift.Set(sets.map(\.number)) : [])
        }

        /// The README's columns: set 30 px, load 76 px, reps 76 px; the tick's 44 pt is its own.
        static let setColumn: CGFloat = 30
        static let valueColumn: CGFloat = 76

        var body: some View {
            VStack(spacing: 0) {
                ForEach(sets) { set in
                    let isTicked = ticked.contains(set.number)
                    HStack(spacing: 0) {
                        Text("\(set.number)")
                            .font(Tokens.Typography.value)
                            .foregroundStyle(Tokens.Color.textSecondary)
                            .frame(width: Self.setColumn, alignment: .leading)
                        Text(set.weight)
                            .font(Tokens.Typography.recordValue)
                            .frame(width: Self.valueColumn, alignment: .leading)
                        HStack(spacing: Tokens.Spacing.sectionLabelGap) {
                            Text(set.reps).font(Tokens.Typography.recordValue)
                            if set.isRecord, isTicked {
                                Tag(text: "PR").transition(.opacity.animation(Tokens.Motion.quick))
                            }
                        }
                        .frame(width: Self.valueColumn, alignment: .leading)
                        Spacer(minLength: 0)
                        SetTick(look: isTicked ? .logged : .available) {
                            ticked.formSymmetricDifference([set.number])
                            toggled(!isTicked)
                        }
                    }
                    .foregroundStyle(isTicked ? Tokens.Color.textDim : Tokens.Color.text)
                }
            }
        }
    }
#endif
