import Testing
import Training

struct PlannedWeightTests {
    /// The preview demo's numbers (`design/export/app/preview.dc.html`): every weight there is this rounding of
    /// its percentage of the lift's est. 1RM.
    @Test(arguments: [
        (70.0, 368.0, 260), (72.5, 368.0, 265), (60.0, 368.0, 220), (92.5, 368.0, 340), (92.5, 255.0, 235),
        (70.0, 160.0, 110), (92.5, 160.0, 150),
    ])
    func aPlannedWeightIsTheNearestFivePounds(percent: Double, max: Double, pounds: Int) {
        #expect(PlannedWeight.pounds(percent: percent, of: max) == pounds)
    }

    /// 70% of 425 lb is 297.5, and of 325 lb 227.5. Worked out through 0.7, the second comes to a hair under its
    /// half step and would round down.
    @Test func aHalfStepGoesUp() {
        #expect(PlannedWeight.pounds(percent: 70, of: 425) == 300)
        #expect(PlannedWeight.pounds(percent: 70, of: 325) == 230)
        #expect(PlannedWeight.pounds(percent: 70, of: 175) == 125)
        #expect(PlannedWeight.pounds(percent: 50, of: 205) == 105)
    }

    @Test func aWeightUnderHalfAStepIsNothing() {
        #expect(PlannedWeight.pounds(percent: 10, of: 20) == 0)
    }
}
