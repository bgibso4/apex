import ScreenModels
import Store
import Testing
import Training

@testable import TestSupport

/// `history.list`'s sample sets its records on the History demo's PR days (its `PRD`, months counted from 0), the
/// squat of Monday Sep 21 on the Tuesday it was done (9b), and on no other day. But Fri Sep 18: that day's session
/// (a run and hips) holds nothing that takes a weight, so nothing on it can set a record.
@MainActor
struct HistoryFixtureTests {
    private struct NoHistory: Error {}

    @Test func thePRsFallOnTheDemosDays() throws {
        guard case .history(let history)? = DesignedState.historyList.appModel().home.path.last else {
            throw NoHistory()
        }
        history.pill = .records
        guard case .groups(let groups) = history.content else { throw NoHistory() }
        let rows = groups.flatMap(\.cards).flatMap(\.rows)

        #expect(
            rows.map(\.date) == [
                "Tue, Sep 22", "Mon, Sep 14", "Thu, Sep 10", "Thu, Aug 27", "Mon, Aug 17", "Sat, Aug 15",
                "Thu, Aug 13", "Tue, Aug 11", "Wed, Jul 29",
            ])
        #expect(rows.filter { $0.records == "2 PRs" }.map(\.date) == ["Thu, Sep 10", "Mon, Aug 17"])
    }

    /// A drill that takes no weight is logged with none (the sample's Hip CARs, planned for reps), as in the app,
    /// where such a drill is never asked for a weight: it earns no est. 1RM and is never a PR.
    @Test func aDrillThatTakesNoWeightIsLoggedWithNone() throws {
        let store = try Store(.inMemory)
        try HistoryFixture.write(into: store, programs: Program.samplesForHistory)
        let sets = try store.history().runs.flatMap(\.workouts).flatMap(\.sets).filter { $0.exerciseID == "hip-cars" }

        #expect(!sets.isEmpty)
        #expect(sets.allSatisfy { $0.values.pounds == nil })
    }
}
