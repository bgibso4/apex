import Core
import Testing

struct PressHoldTests {
    private static let minimum = Duration.milliseconds(150)

    @Test func aQuickTapGoesOnShowingUntilTheMinimumIsUp() {
        #expect(PressHold.remaining(pressedFor: .milliseconds(20), minimum: Self.minimum) == .milliseconds(130))
    }

    @Test func aPressThatNeverShowedIsHeldForTheWholeMinimum() {
        #expect(PressHold.remaining(pressedFor: .zero, minimum: Self.minimum) == Self.minimum)
    }

    @Test(arguments: [Duration.milliseconds(150), .milliseconds(151), .seconds(3)])
    func aPressHeldAsLongAsTheMinimumLetsGoAtOnce(pressedFor: Duration) {
        #expect(PressHold.remaining(pressedFor: pressedFor, minimum: Self.minimum) == .zero)
    }
}
