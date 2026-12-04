import Core
import Testing

struct KeyboardStepsTests {
    @Test func noFieldTypingShowsNoBar() {
        #expect(!KeyboardSteps(position: nil, count: 3).showsBar)
    }

    @Test func oneFieldHasDoneAlone() {
        let steps = KeyboardSteps(position: 0, count: 1)
        #expect(steps.showsBar)
        #expect(!steps.hasArrows)
    }

    @Test func theArrowsStopAtEachEnd() {
        let first = KeyboardSteps(position: 0, count: 3)
        #expect(first.hasArrows)
        #expect(first.target(-1) == nil)
        #expect(first.target(1) == 1)

        let last = KeyboardSteps(position: 2, count: 3)
        #expect(last.target(1) == nil)
        #expect(last.target(-1) == 1)
    }
}
