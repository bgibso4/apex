#if DEBUG
    import ScreenModels
    import SwiftUI

    /// The lab's Haptics exhibit (live workout decision 2, answered "A. One device-lab pass first" on 2026-12-01):
    /// each of the workout's nine moments as a stand-in for its control, the taps to switch between, what the design
    /// says, and how many haptics the workout would add. The stand-ins are the lab's, not the live workout's.
    struct HapticsExhibit: View {
        @State private var trials = HapticTrials()
        @State private var shot = HapticShot()

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: Tokens.Spacing.sectionGap) {
                    count
                    section(.finishWorkout) {
                        Button("Finish workout") { play(.finishWorkout) }
                            .buttonStyle(.primary)
                    }
                    section(.personalRecord) {
                        LabSetRows(sets: [
                            .init(number: 1, weight: Measures.standard.weightWithUnit(100), reps: "8", isRecord: true)
                        ]) { ticked in
                            play(ticked ? .personalRecord : .unlogSet)
                        }
                    }
                    section(.protocolTick) { LabProtocolRow { play(.protocolTick) } }
                    section(.logSet) { LabSetRows(sets: LabSetRows.sample) { play($0 ? .logSet : .unlogSet) } }
                    section(.unlogSet) {
                        LabSetRows(sets: LabSetRows.sample, startTicked: true) { play($0 ? .logSet : .unlogSet) }
                    }
                    section(.restAtZero) { LabRestClock { play(.restAtZero) } }
                    section(.rpeStep) { LabRPESlider { play(.rpeStep) } }
                    section(.timedSet) {
                        LabTimedSet(
                            started: { play(.timedSet) }, stopped: { play(.timedSet) }, unlogged: { play(.unlogSet) })
                    }
                    section(.reorder) { LabReorderRows { play(.reorder) } }
                }
                .padding(.horizontal, Tokens.Spacing.screenPadding)
                .padding(.top, Tokens.Spacing.contentTop)
                .padding(.bottom, Tokens.Spacing.sectionGap)
            }
            .plays(shot)
            .background { ScreenField() }
            .navigationTitle(LabExhibit.haptics.title)
        }

        private func play(_ moment: HapticMoment) {
            shot = shot.next(trials.taps(for: moment))
        }

        /// Ben asked to see "how many haptics we're actually adding into the app".
        private var count: some View {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                Eyebrow(text: "Haptics in the app")
                Card {
                    HStack(alignment: .top) {
                        figure(HapticTrials.today, "Today")
                        figure(HapticTrials().added, "Workout · proposed")
                        figure(trials.added, "Workout · your picks")
                    }
                }
                Text(
                    """
                    Today: Save in Change schedule. The workout's are counted where a tap plays: a timed set's \
                    start, stop and running out are three, Reorder's pick-up and drop two.
                    """
                )
                .font(Tokens.Typography.helper)
                .foregroundStyle(Tokens.Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            }
        }

        private func figure(_ number: Int, _ label: String) -> some View {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                Text("\(number)")
                    .font(Tokens.Typography.readout)
                    .tracking(Tokens.Typography.readoutTracking)
                    .foregroundStyle(Tokens.Color.text)
                Text(label)
                    .font(Tokens.Typography.metricLabel)
                    .foregroundStyle(Tokens.Color.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        /// A moment: its name, its stand-in, what the design says, and the taps to switch between.
        private func section(_ moment: HapticMoment, @ViewBuilder control: () -> some View) -> some View {
            VStack(alignment: .leading, spacing: Tokens.Spacing.sectionLabelGap) {
                Eyebrow(text: moment.title)
                Card { control() }
                Text(moment.designSays)
                    .font(Tokens.Typography.helper)
                    .foregroundStyle(Tokens.Color.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Picker(moment.title, selection: $trials[moment].tried) {
                    ForEach(trials[moment].options, id: \.self) { pick in
                        Text(pick.title).tag(pick)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }
#endif
