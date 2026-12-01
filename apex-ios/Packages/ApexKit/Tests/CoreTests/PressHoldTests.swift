import Core
import Testing

/// At what ships: 350 ms (Ben, on the phone, 2026-12-01).
struct PressHoldTests {
    private static let minimum = Duration.milliseconds(350)

    @Test func aQuickTapGoesOnShowingUntilTheMinimumIsUp() {
        #expect(PressHold.remaining(pressedFor: .milliseconds(20), minimum: Self.minimum) == .milliseconds(330))
    }

    @Test func aPressThatNeverShowedIsHeldForTheWholeMinimum() {
        #expect(PressHold.remaining(pressedFor: .zero, minimum: Self.minimum) == Self.minimum)
    }

    @Test(arguments: [Duration.milliseconds(350), .milliseconds(351), .seconds(3)])
    func aPressHeldAsLongAsTheMinimumLetsGoAtOnce(pressedFor: Duration) {
        #expect(PressHold.remaining(pressedFor: pressedFor, minimum: Self.minimum) == .zero)
    }
}
