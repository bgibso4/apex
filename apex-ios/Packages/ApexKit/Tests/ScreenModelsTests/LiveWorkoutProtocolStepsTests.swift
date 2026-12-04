import ScreenModels
import Testing

/// A protocol's steps, opened in place on the Warm-up and Post-workout tabs (APEX README, "Warm-up and Post-workout
/// tabs": "Tapping the row opens its steps in place (number, movement, dose); no chevron. A protocol with a single
/// step has nothing to open"). The Workout demo's Thursday, whose protocols are the live demo's.
struct LiveWorkoutProtocolStepsTests {
    private func row(_ name: String, of part: WorkoutPart = .warmUp, in live: LiveWorkoutModel) throws -> ProtocolRow {
        try #require(live.protocols(of: part).first { $0.name == name })
    }

    /// Each step numbered from 1, its movement and its dose, in the demo's order.
    @Test func aRowCarriesItsStepsNumberedFromOne() throws {
        let (_, live) = try LiveFixture().started()

        let steps = try row("Ankle Protocol", in: live).steps

        #expect(steps.count == 5)
        #expect(steps.first == ProtocolStep(number: 1, movement: "Plantar Fascia Roll", dose: "30 sec a foot"))
        #expect(steps.last?.number == 5)
    }

    /// A tap opens a row with several steps, and a second closes it.
    @Test func aRowWithStepsOpensAndCloses() throws {
        let (_, live) = try LiveFixture().started()
        #expect(try row("Ankle Protocol", in: live).isOpen == false)

        live.toggleSteps(of: "Ankle Protocol", in: .warmUp)
        #expect(try row("Ankle Protocol", in: live).isOpen)

        live.toggleSteps(of: "Ankle Protocol", in: .warmUp)
        #expect(try row("Ankle Protocol", in: live).isOpen == false)
    }

    /// One step is the row itself: there is nothing to open.
    @Test func aSingleStepRowNeverOpens() throws {
        let (_, live) = try LiveFixture().started()
        #expect(try row("Jump Rope", in: live).canOpen == false)

        live.toggleSteps(of: "Jump Rope", in: .warmUp)

        #expect(try row("Jump Rope", in: live).isOpen == false)
    }

    /// Several rows open at once, and a warm-up's row opens alone: Post-workout's stay closed.
    @Test func rowsOpenEachOnTheirOwn() throws {
        let (_, live) = try LiveFixture().started()

        live.toggleSteps(of: "Ankle Protocol", in: .warmUp)
        live.toggleSteps(of: "Dynamic Warm-up", in: .warmUp)

        #expect(live.protocols(of: .warmUp).map(\.isOpen) == [false, true, true])
        #expect(live.protocols(of: .postWorkout).allSatisfy { !$0.isOpen })
    }

    /// One name in both parts is two rows: each opens on its own part alone.
    @Test func aNameInBothPartsOpensOnItsOwnPart() throws {
        let (_, live) = try LiveFixture.withSharedProtocol().started()

        live.toggleSteps(of: "Ankle Protocol", in: .warmUp)

        #expect(try row("Ankle Protocol", of: .warmUp, in: live).isOpen)
        #expect(try row("Ankle Protocol", of: .postWorkout, in: live).isOpen == false)
    }

    /// Opening is looking, not doing: it ticks nothing, and a tick neither opens nor closes the row.
    @Test func openingAndTickingAreApart() throws {
        let (_, live) = try LiveFixture().started()

        live.toggleSteps(of: "Ankle Protocol", in: .warmUp)
        #expect(try row("Ankle Protocol", in: live).isTicked == false)

        live.tick(protocol: "Ankle Protocol", of: .warmUp)
        let ticked = try row("Ankle Protocol", in: live)
        #expect(ticked.isTicked)
        #expect(ticked.isOpen)
    }

    /// Whether a row is open is the screen's, never stored: the workout reopened after a kill has every row closed.
    @Test func anOpenRowIsNotStored() throws {
        let fixture = try LiveFixture()
        let (_, live) = try fixture.started()
        live.toggleSteps(of: "Ankle Protocol", in: .warmUp)

        let reopened = try fixture.reopened()

        #expect(reopened.protocols(of: .warmUp).allSatisfy { !$0.isOpen })
    }
}
