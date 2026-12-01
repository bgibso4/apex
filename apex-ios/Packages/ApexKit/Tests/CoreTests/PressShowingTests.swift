import Core
import Testing

struct PressShowingTests {
    /// What ships: 350 ms (Ben, on the phone, 2026-12-01).
    private static let minimum = Duration.milliseconds(350)
    private let start = ContinuousClock.now

    private func at(_ milliseconds: Int) -> ContinuousClock.Instant {
        start.advanced(by: .milliseconds(milliseconds))
    }

    // MARK: iOS's press alone (the lab's other choice, "When iOS says")

    @Test func aCardAtRestShowsNothing() {
        let press = PressShowing()

        #expect(!press.isShown)
        #expect(press.remaining(at: at(0), minimum: Self.minimum) == nil)
    }

    /// A tap in a scroll view: iOS says pressed and released in one millisecond.
    @Test func aTapIOSReportsShowsForTheWholeMinimum() {
        var press = PressShowing()

        press.system(pressed: true, at: at(80))
        press.system(pressed: false, at: at(80))

        #expect(press.since == at(80))
        #expect(press.remaining(at: at(80), minimum: Self.minimum) == .milliseconds(350))
    }

    @Test func nothingLetsGoWhileIOSStillHoldsThePress() {
        var press = PressShowing()

        press.system(pressed: true, at: at(0))

        #expect(press.remaining(at: at(400), minimum: Self.minimum) == nil)
    }

    @Test func aPressAgainWhileTheLastLetsGoStartsAgain() {
        var press = PressShowing()
        press.system(pressed: true, at: at(0))
        press.system(pressed: false, at: at(10))

        press.system(pressed: true, at: at(100))

        #expect(press.since == at(100))
    }

    @Test func lettingGoReturnsToRest() {
        var press = PressShowing()
        press.system(pressed: true, at: at(0))
        press.system(pressed: false, at: at(10))

        press.letGo()

        #expect(!press.isShown)
    }

    @Test func aLetGoThatComesWhileTheCardIsPressedAgainChangesNothing() {
        var press = PressShowing()
        press.system(pressed: true, at: at(0))
        press.system(pressed: false, at: at(10))
        press.system(pressed: true, at: at(100))

        press.letGo()

        #expect(press.since == at(100))
    }

    // MARK: Shown when the finger lands (what ships, "On touch")

    @Test func aFingerLandingShowsThePressAtOnce() {
        var press = PressShowing()

        press.fingerLanded(at: at(0))

        #expect(press.since == at(0))
        #expect(press.remaining(at: at(50), minimum: Self.minimum) == nil)
    }

    /// The order measured on the simulator: the finger lifts at 80 ms, and iOS says pressed, then released, a
    /// millisecond later. The press is counted from the landing.
    @Test func aTapIsCountedFromTheLandingThroughIOSsLatePress() {
        var press = PressShowing()

        press.fingerLanded(at: at(0))
        press.fingerLifted()
        press.system(pressed: true, at: at(81))
        press.system(pressed: false, at: at(81))

        #expect(press.since == at(0))
        #expect(press.remaining(at: at(81), minimum: Self.minimum) == .milliseconds(269))
    }

    @Test func aHoldLongerThanTheMinimumLetsGoAtOnceWhenLifted() {
        var press = PressShowing()
        press.fingerLanded(at: at(0))
        press.system(pressed: true, at: at(150))

        press.system(pressed: false, at: at(400))
        press.fingerLifted()

        #expect(press.remaining(at: at(400), minimum: Self.minimum) == .zero)
    }

    /// A hold shorter than the least time: iOS says pressed after about 150 ms, before the finger lifts, and the
    /// press goes on showing for what is left, counted from the landing.
    @Test func aHoldShorterThanTheMinimumShowsForWhatIsLeft() {
        var press = PressShowing()
        press.fingerLanded(at: at(0))
        press.system(pressed: true, at: at(150))

        press.system(pressed: false, at: at(200))
        press.fingerLifted()

        #expect(press.since == at(0))
        #expect(press.remaining(at: at(200), minimum: Self.minimum) == .milliseconds(150))
    }

    @Test func aScrollThatBeganOnTheCardLetsGoAtOnce() {
        var press = PressShowing()
        press.fingerLanded(at: at(0))

        press.fingerLeft()

        #expect(!press.isShown)
    }

    @Test func aFingerThatLeavesAPressIOSConfirmedLeavesItToIOS() {
        var press = PressShowing()
        press.fingerLanded(at: at(0))
        press.system(pressed: true, at: at(150))

        press.fingerLeft()

        #expect(press.since == at(0))
        #expect(press.remaining(at: at(200), minimum: Self.minimum) == nil)
    }

    @Test func aNewLandingStartsANewPress() {
        var press = PressShowing()
        press.fingerLanded(at: at(0))
        press.fingerLifted()

        press.fingerLanded(at: at(100))

        #expect(press.since == at(100))
    }

    @Test func aSecondTapDuringTheHoldIsCountedFromItsOwnLanding() {
        var press = PressShowing()
        press.fingerLanded(at: at(0))
        press.fingerLifted()
        press.system(pressed: true, at: at(80))
        press.system(pressed: false, at: at(80))

        press.fingerLanded(at: at(120))
        press.fingerLifted()
        press.system(pressed: true, at: at(200))
        press.system(pressed: false, at: at(200))

        #expect(press.since == at(120))
        #expect(press.remaining(at: at(200), minimum: Self.minimum) == .milliseconds(270))
    }

    /// A finger that slid off sideways and lifted: iOS may still call it a tap, and that press starts anew.
    @Test func iOSsPressAfterTheFingerLeftStartsAgain() {
        var press = PressShowing()
        press.fingerLanded(at: at(0))
        press.fingerLeft()

        press.system(pressed: true, at: at(90))

        #expect(press.since == at(90))
    }

    @Test func aFingerLandingWhileIOSHoldsThePressStartsIt() {
        var press = PressShowing()
        press.system(pressed: true, at: at(0))

        press.fingerLanded(at: at(50))

        #expect(press.since == at(50))
        #expect(press.remaining(at: at(100), minimum: Self.minimum) == nil)
    }

    @Test func aLetGoAfterAScrollChangesNothing() {
        var press = PressShowing()
        press.fingerLanded(at: at(0))
        press.fingerLeft()

        press.letGo()

        #expect(!press.isShown)
    }
}
