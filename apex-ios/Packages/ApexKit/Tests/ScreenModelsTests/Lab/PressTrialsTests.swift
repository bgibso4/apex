#if DEBUG
    import ScreenModels
    import Testing

    struct PressTrialsTests {
        private let trials = PressTrials(depthToken: 0.98, holdToken: 0.15)

        @Test func everyControlStartsOnWhatTheAppShips() {
            #expect(trials.depth.tried == 0.98)
            #expect(trials.hold.tried == 0.15)
            #expect(trials.comesIn.tried == .spring)
            #expect(trials.dim.tried == 1)
            #expect(trials.starts.tried == .whenIOSSays)
        }

        @Test func theDepthGoesFromTheTokensDeeper() {
            #expect(trials.depth.options == [0.92, 0.94, 0.96, 0.98])
        }

        @Test func theHoldGoesFromTheTokensLonger() {
            #expect(trials.hold.options == [0.15, 0.25, 0.35])
        }

        @Test func theDimOffersTheDesignsOwnBesidesNone() {
            #expect(trials.dim.options == [0.7, 0.85, 1])
        }

        @Test func theTwoChoicesOfferBothWaysWithWhatShipsFirst() {
            #expect(trials.comesIn.options == [.spring, .snaps])
            #expect(trials.starts.options == [.whenIOSSays, .whenFingerLands])
        }

        @Test func aTokenValueNobodyListedIsStillOffered() {
            let trials = PressTrials(depthToken: 0.97, holdToken: 0.2)

            #expect(trials.depth.options == [0.92, 0.94, 0.96, 0.97, 0.98])
            #expect(trials.hold.options == [0.15, 0.2, 0.25, 0.35])
        }
    }
#endif
