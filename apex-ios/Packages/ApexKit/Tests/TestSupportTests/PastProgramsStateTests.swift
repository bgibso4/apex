import ScreenModels
import TestSupport
import Testing

/// Past programs' designed states hold what their mocks draw.
struct PastProgramsStateTests {
    /// fix1's sample (h-b-list): four runs as the mock has them, with History's Foundations among them; none for the
    /// empty card.
    @Test func pastProgramsAreTheMocksRuns() throws {
        let app = DesignedState.pastProgramsList.appModel()
        guard case .pastPrograms(let past)? = app.progress.path.last, case .loaded(let years) = past.years else {
            Issue.record("Past programs is not on Progress's path: \(app.progress.path)")
            return
        }

        #expect(years.map(\.year) == ["2026", "2025"])
        #expect(
            years.map { $0.runs.map(\.card.name) } == [
                ["Pillars", "Foundations", "Pillars Hypertrophy", "Pillars"], ["Functional Athlete"],
            ])
        let early = try #require(years.first?.runs[2].card)
        #expect(early.eyebrow == "Jun 7 – Jul 2")
        #expect(early.tag == "Ended early")
        #expect(app.progress.pastPrograms?.count == 5)
        #expect(DesignedState.progressPastProgramsEmpty.appModel().progress.pastPrograms?.latest == nil)
    }
}
