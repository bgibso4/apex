#if DEBUG
    import ScreenModels
    import Testing

    struct LabTrialTests {
        @Test func aTrialStartsOnTheTokensValue() {
            #expect(LabTrial(token: 0.15, candidates: [0, 0.15, 0.3]).tried == 0.15)
        }

        @Test func theOptionsAreInOrderWithNoRepeats() {
            #expect(LabTrial(token: 0.15, candidates: [0.3, 0, 0.15, 0.3]).options == [0, 0.15, 0.3])
        }

        @Test func aTokenValueNobodyListedIsStillOffered() {
            let trial = LabTrial.snappyBounce(token: 0.12)

            #expect(trial.options == [0, 0.12, 0.15, 0.3, 0.5, 0.7, 0.9])
            #expect(trial.tried == 0.12)
        }

        /// Wide steps up to nearly the top of SwiftUI's scale: on the phone Ben saw barely any difference between
        /// neighbours in the first, finer list (see `snappyBounce`).
        @Test func theSnappyBounceTrialOffersWideStepsUpToNearlyTheTopOfTheScale() {
            #expect(LabTrial.snappyBounce(token: 0.15).options == [0, 0.15, 0.3, 0.5, 0.7, 0.9])
        }
    }
#endif
