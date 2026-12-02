import Core
import Testing

/// Where a tap or a drag on a scale lands: the nearest whole step across the track, held to its ends (the Home demo's
/// check-in, `Math.round(clamp((x - left) / width) * 10)`).
struct ScaleTapTests {
    @Test func theEndsAreTheScalesEnds() {
        #expect(ScaleTap.value(at: 0, width: 300, in: 0...10) == 0)
        #expect(ScaleTap.value(at: 300, width: 300, in: 0...10) == 10)
    }

    @Test func beyondTheTrackIsHeldToItsEnds() {
        #expect(ScaleTap.value(at: -40, width: 300, in: 0...10) == 0)
        #expect(ScaleTap.value(at: 420, width: 300, in: 0...10) == 10)
    }

    @Test func theNearestStepIsTaken() {
        #expect(ScaleTap.value(at: 150, width: 300, in: 0...10) == 5)
        #expect(ScaleTap.value(at: 44, width: 300, in: 0...10) == 1)
        #expect(ScaleTap.value(at: 46, width: 300, in: 0...10) == 2)
        #expect(ScaleTap.value(at: 15, width: 300, in: 0...10) == 1)
    }

    @Test func aScaleThatDoesNotStartAtZeroCountsFromItsLowerEnd() {
        #expect(ScaleTap.value(at: 0, width: 400, in: 1...5) == 1)
        #expect(ScaleTap.value(at: 200, width: 400, in: 1...5) == 3)
        #expect(ScaleTap.value(at: 400, width: 400, in: 1...5) == 5)
    }

    @Test func aTrackNotLaidOutYetGivesNothing() {
        #expect(ScaleTap.value(at: 10, width: 0, in: 0...10) == nil)
    }

    @Test func aValuesPlaceIsItsShareOfTheTrack() {
        #expect(ScaleTap.share(of: 0, in: 0...10) == 0)
        #expect(ScaleTap.share(of: 4, in: 0...10) == 0.4)
        #expect(ScaleTap.share(of: 10, in: 0...10) == 1)
    }
}
