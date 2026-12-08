import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Progression's Accessories row opens its sheet (overview-decisions, turn 7, 10b Locked; the overview demo's
/// Accessories sheet: "They step up when they feel easy", This block "3×10–12 · RPE ≤ 8", a row an accessory with
/// "This week 3×10 · 185 lb" and "+10 lb" or "No change"). The run is the sample Pillars from Monday 2026-08-03,
/// seen on Thursday 2026-08-20, in its week 3 of the Hypertrophy block; its Thursday holds Barbell Row 4 × 8.
struct AccessoriesPlanTests: SummaryTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        fixture.today.iso = "2026-08-20"
    }

    /// The sheet lists every accessory the program's sessions hold, once each, under the block the run is in.
    @Test func itListsEveryAccessoryUnderThisBlock() throws {
        let plan = try accessories()

        #expect(plan.title == "Accessories")
        #expect(plan.line == "They step up when they feel easy")
        #expect(plan.label == "This block")
        #expect(plan.note == "3×10–12 · RPE ≤ 8")
        #expect(plan.rows.contains { $0.id == "hammer-curl" })
        #expect(Set(plan.rows.map(\.id)).count == plan.rows.count)
    }

    /// An accessory done says the weight last lifted and how much it rose since the run's first; one not done yet
    /// says its week's work alone.
    @Test func aRowSaysThisWeeksWorkItsWeightAndItsRise() throws {
        try row(week: 1, 40)
        try row(week: 2, 42.5)

        let plan = try accessories()

        let row = try #require(plan.rows.first { $0.id == "barbell-row" })
        #expect(row.name == "Barbell Row")
        #expect(row.line == "This week 4×8 · 42.5 lb")
        #expect(row.change == "+2.5 lb")
        let curl = try #require(plan.rows.first { $0.id == "hammer-curl" })
        #expect(curl.line == "This week 4×12")
        #expect(curl.change == nil)
    }

    /// The same weight as at the start is "No change".
    @Test func theSameWeightIsNoChange() throws {
        try row(week: 1, 40)
        try row(week: 2, 40)

        #expect(try accessories().rows.first { $0.id == "barbell-row" }?.change == "No change")
    }

    /// A weight that went down says so, with the minus sign.
    @Test func aLighterWeightIsAFall() throws {
        try row(week: 1, 45)
        try row(week: 2, 40)

        #expect(try accessories().rows.first { $0.id == "barbell-row" }?.change == "−5 lb")
    }

    /// The weights follow the Weight setting: 42.5 lb is 19.3 kg, 2.5 lb up is 1.1 kg up.
    @Test func theWeightsFollowTheSetting() throws {
        try row(week: 1, 40)
        try row(week: 2, 42.5)
        try fixture.store.setWeightUnit(.kilograms)

        let row = try #require(try accessories().rows.first { $0.id == "barbell-row" })
        #expect(row.line == "This week 4×8 · 19.3 kg")
        #expect(row.change == "+1.1 kg")
    }

    /// A program not started (its preview): the plainest sheet, without what needs a run. Its first block with
    /// accessory work, by name, and each accessory's first week of work.
    @Test func aPreviewSaysThePlanAlone() throws {
        let content = ProgramContentModel(program: try pillars, storage: fixture.store)

        content.openAccessories()

        guard case .accessories(let plan) = content.sheet else {
            Issue.record("No Accessories sheet: \(String(describing: content.sheet))")
            return
        }
        #expect(plan.label == "Hypertrophy")
        #expect(plan.note == "3×10–12 · RPE ≤ 8")
        let row = try #require(plan.rows.first { $0.id == "barbell-row" })
        #expect(row.line == "4×8")
        #expect(row.change == nil)
    }

    /// The Progression row that opens the sheet counts the sheet's rows, in a run and in a preview (J10: the
    /// overview said "8 accessories" over a sheet of 7).
    @Test func theRowThatOpensTheSheetCountsItsRows() throws {
        let home = home()
        home.openOverview()
        guard case .overview(let overview) = home.path.last else { throw NoSheet() }
        let preview = ProgramContentModel(program: try pillars, storage: fixture.store)

        for content in [overview.content, preview] {
            guard case .loaded(let progression) = content.progression else { throw NoSheet() }
            content.openAccessories()
            guard case .accessories(let plan) = content.sheet else { throw NoSheet() }
            #expect(plan.rows.count > 1)
            #expect(progression.accessories?.title == "\(plan.rows.count) accessories")
        }
    }

    /// Thursday's Barbell Row of `week` done, every set `pounds` × 8.
    private func row(week: Int, _ pounds: Double) throws {
        let pull = "upper-strength-heavy-pull"
        let sets = try every("barbell-row", week: week, session: pull, lift(pounds, 8))
        try done(week: week, session: pull, sets: ["barbell-row": sets])
    }

    private var pillars: Program {
        get throws { try #require(Program.samples.first { $0.id == "pillars" }) }
    }

    private func accessories() throws -> AccessoriesPlan {
        let home = home()
        home.openOverview()
        guard case .overview(let overview) = home.path.last else { throw NoSheet() }
        overview.content.openAccessories()
        guard case .accessories(let plan) = overview.content.sheet else { throw NoSheet() }
        return plan
    }

    private struct NoSheet: Error {}
}
