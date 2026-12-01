#if DEBUG
    import ScreenModels
    import Testing

    struct PressTrialsTests {
        /// What ships (Ben, on the phone, 2026-12-01).
        private let trials = PressTrials(depth: 0.98, hold: 0.35, comesIn: .snaps, dim: 1, starts: .whenFingerLands)

        @Test func everyControlStartsOnTheValueItIsGiven() {
            #expect(trials.depth.tried == 0.98)
            #expect(trials.hold.tried == 0.35)
            #expect(trials.comesIn.tried == .snaps)
            #expect(trials.dim.tried == 1)
            #expect(trials.starts.tried == .whenFingerLands)
        }

        @Test func theDepthGoesFromTheTokensDeeper() {
            #expect(trials.depth.options == [0.92, 0.94, 0.96, 0.98])
        }

        @Test func theHoldOffersTheShorterTimesTriedBefore() {
            #expect(trials.hold.options == [0.15, 0.25, 0.35])
        }

        @Test func theDimOffersTheDesignsOwnBesidesNone() {
            #expect(trials.dim.options == [0.7, 0.85, 1])
        }

        @Test func theTwoChoicesOfferBothWays() {
            #expect(trials.comesIn.options == [.spring, .snaps])
            #expect(trials.starts.options == [.whenIOSSays, .whenFingerLands])
        }

        @Test func whatShipsNobodyListedIsStillOffered() {
            let trials = PressTrials(depth: 0.97, hold: 0.2, comesIn: .spring, dim: 0.9, starts: .whenIOSSays)

            #expect(trials.depth.options == [0.92, 0.94, 0.96, 0.97, 0.98])
            #expect(trials.hold.options == [0.15, 0.2, 0.25, 0.35])
            #expect(trials.dim.options == [0.7, 0.85, 0.9, 1])
            #expect(trials.comesIn.tried == .spring)
            #expect(trials.starts.tried == .whenIOSSays)
        }
    }
#endif
