import ScreenModels
import TestSupport
import Testing

struct HomeScrolledLongNameTests {
    /// Ben's screenshot of 2026-12-04 (issue 134): Functional Athlete, the longest name, in week 1, with the check-in
    /// showing, scrolled until Today's title is half under the bar, where the bar's line is the whole subheader.
    @Test func homeScrolledLongNameIsBensScreenshot() {
        let state = DesignedState.homeScrolledLongName
        let model = state.appModel()

        guard case .loaded(.active(let home)) = model.home.program else {
            Issue.record("Home shows no active program: \(model.home.program)")
            return
        }
        #expect(home.subheader == "Functional Athlete · Week 1 of 11 · Hypertrophy")
        guard case .loaded(.some) = model.home.checkIn.card else {
            Issue.record("No check-in shows: \(model.home.checkIn.card)")
            return
        }
        #expect(state.scrolled > 0)
        #expect(DesignedState.homeWorkoutDay.scrolled == 0)
    }
}
