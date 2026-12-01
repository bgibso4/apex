#if DEBUG
    import ScreenModels
    import Testing

    struct HapticTrialsTests {
        /// Decision 2's table: nine moments of the live workout.
        @Test func theExhibitHoldsTheNineMomentsOfDecisionTwo() {
            #expect(HapticMoment.allCases.count == 9)
        }

        @Test func everyMomentOffersTwoToFourTapsNoneAmongThem() {
            for moment in HapticMoment.allCases {
                let options = HapticTrials()[moment].options

                #expect((2...4).contains(options.count), "\(moment)")
                #expect(options.contains(.none), "\(moment)")
            }
        }

        /// Locked on 2026-11-09: success for finishing and for a PR, selection for ticking a protocol. The rest are
        /// the design's proposals; un-logging has none.
        @Test func everyMomentStartsOnWhatTheDesignNamesOrProposes() {
            let trials = HapticTrials()

            #expect(trials[.finishWorkout].tried == .success)
            #expect(trials[.personalRecord].tried == .successInstead)
            #expect(trials[.protocolTick].tried == .selection)
            #expect(trials[.logSet].tried == .light)
            #expect(trials[.unlogSet].tried == .none)
            #expect(trials[.restAtZero].tried == .firm)
            #expect(trials[.rpeStep].tried == .selection)
        }

        @Test func aPROffersSuccessInsteadOfTheSetsTapAndTheSetsTapThenSuccess() {
            #expect(HapticTrials()[.personalRecord].options == [.none, .successInstead, .setTapThenSuccess])
        }

        @Test func aPRInsteadOfTheSetsTapPlaysSuccessAlone() {
            #expect(HapticTrials().taps(for: .personalRecord) == [.success])
        }

        @Test func aPRAfterTheSetsTapPlaysWhateverLoggingASetPlaysThenSuccess() {
            var trials = HapticTrials()
            trials[.personalRecord].tried = .setTapThenSuccess
            trials[.logSet].tried = .medium

            #expect(trials.taps(for: .personalRecord) == [.medium, .success])
        }

        @Test func aPRAfterASetThatPlaysNothingPlaysSuccessAlone() {
            var trials = HapticTrials()
            trials[.personalRecord].tried = .setTapThenSuccess
            trials[.logSet].tried = .none

            #expect(trials.taps(for: .personalRecord) == [.success])
        }

        @Test func noneOfItsOwnOnAPRLeavesTheSetsTap() {
            var trials = HapticTrials()
            trials[.personalRecord].tried = .none

            #expect(trials.taps(for: .personalRecord) == [.light])
        }

        @Test func noneTapsNothing() {
            var trials = HapticTrials()
            trials[.finishWorkout].tried = .none

            #expect(trials.taps(for: .finishWorkout) == [])
        }

        @Test func eachOtherPickPlaysItsOwnTap() {
            var trials = HapticTrials()
            let expected: [(HapticPick, HapticTap)] = [
                (.light, .light), (.medium, .medium), (.heavy, .heavy),
            ]
            for (pick, tap) in expected {
                trials[.reorder].tried = pick

                #expect(trials.taps(for: .reorder) == [tap])
            }
            #expect(trials.taps(for: .restAtZero) == [.firm])
            #expect(trials.taps(for: .finishWorkout) == [.success])
        }

        /// Change schedule's Save, the one `sensoryFeedback` in the app today.
        @Test func theAppPlaysOneHapticToday() {
            #expect(HapticTrials.today == 1)
        }

        /// Counted where a tap plays: one each for finishing, a PR, a protocol, logging, a rest at zero and an RPE
        /// step; three for a timed set (start, stop, running out); two for Reorder (pick up, drop); none for
        /// un-logging, which has no proposal.
        @Test func theProposalsAddElevenHaptics() {
            #expect(HapticTrials().added == 11)
        }

        @Test func theCountFollowsWhatIsPicked() {
            var trials = HapticTrials()
            trials[.timedSet].tried = .none
            trials[.unlogSet].tried = .selection

            #expect(trials.added == 11 - 3 + 1)
        }

        @Test func pickingNoneEverywhereAddsNothing() {
            var trials = HapticTrials()
            for moment in HapticMoment.allCases {
                trials[moment].tried = .none
            }

            #expect(trials.added == 0)
        }
    }
#endif
