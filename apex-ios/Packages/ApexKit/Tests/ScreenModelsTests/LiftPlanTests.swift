import ScreenModels
import TestSupport
import Testing
import Training

/// A lift's sheet: its weeks by block. Summit's Back Squat at 368 lb is the preview demo's first sheet.
struct LiftPlanTests {
    private func plan(max: Double? = 368) throws -> LiftPlan {
        let summit = try Program.sample("summit")
        return LiftPlan(of: try #require(summit.mainLifts.first), in: summit, max: max)
    }

    @Test func itIsTitledWithTheLiftAndSaysWhereItsWeightsComeFrom() throws {
        let plan = try plan()

        #expect(plan.id == "back-squat")
        #expect(plan.title == "Back Squat")
        #expect(plan.line == "In Summit · from your est. 1RM 368 lb")
    }

    @Test func aMaxIsSaidToTheNearestPound() throws {
        #expect(try plan(max: 367.6).line == "In Summit · from your est. 1RM 368 lb")
    }

    /// A block's label says its working weeks in percentages, whatever the rows read in.
    @Test func everyBlockSaysItsScheme() throws {
        let plan = try plan()

        #expect(plan.blocks.map(\.name) == ["Base", "Build", "Peak", "Test"])
        #expect(
            plan.blocks.map(\.note) == [
                "5×5 · 70 → 75%", "4×4 · 77.5 → 82.5%", "3×2 · 87.5 → 92.5%", "A heavy single",
            ])
        #expect(plan.blocks.map(\.rows.count) == [4, 4, 3, 1])
    }

    @Test func aWeekSaysItsSchemeItsPercentageAndItsWeight() throws {
        let rows = try plan().blocks.flatMap(\.rows)

        #expect(rows.map(\.id) == Array(1...12))
        #expect(
            rows[1]
                == LiftPlan.Row(
                    id: 2, week: "Week 2", scheme: "5×5", isDeload: false, percent: "72.5%", value: "265 lb"))
        #expect(
            rows[3]
                == LiftPlan.Row(id: 4, week: "Week 4", scheme: "3×5", isDeload: true, percent: "60%", value: "220 lb"))
        #expect(rows.filter(\.isDeload).map(\.id) == [4, 8])
    }

    @Test func aTestWeekPlansNoWeight() throws {
        let last = try #require(try plan().blocks.last?.rows.last)

        #expect(
            last
                == LiftPlan.Row(
                    id: 12, week: "Week 12", scheme: "Heavy single", isDeload: false, percent: nil, value: "Test"))
    }

    /// With no est. 1RM the percentage is the week's amount: it takes the weight's place.
    @Test func withNoMaxAWeekReadsInItsPercentage() throws {
        let plan = try plan(max: nil)

        #expect(plan.line == "In Summit · no est. 1RM yet")
        #expect(plan.blocks.first?.note == "5×5 · 70 → 75%")
        #expect(
            plan.blocks.first?.rows[1]
                == LiftPlan.Row(id: 2, week: "Week 2", scheme: "5×5", isDeload: false, percent: nil, value: "72.5%"))
        #expect(plan.blocks.last?.rows.last?.value == "Test")
    }

    // MARK: With a run (the overview demo's Back Squat sheet, in week 3 of Pillars)

    @Test func inARunTheSheetSaysItIsPlannedAndItsBlocksSayTheirSetsAndReps() throws {
        let plan = try pillarsPlan()

        #expect(plan.line == "Planned in Pillars · from your est. 1RM 368 lb")
        #expect(plan.blocks.map(\.name) == ["Hypertrophy", "Strength", "Peak"])
        #expect(plan.blocks.map(\.note) == ["4×8 → 4×6", "5×5 → 5×3", "4×2 → 1×1"])
    }

    @Test func inARunTheWeeksBehindAreDoneThisWeekIsCurrentAndAWeightStandsAlone() throws {
        let rows = try pillarsPlan().blocks.flatMap(\.rows)

        #expect(rows.map(\.fill) == [.done, .done, .current] + Array(repeating: .upcoming, count: 8))
        #expect(
            rows.map(\.value) == [
                "240 lb", "250 lb", "260 lb", "265 lb", "220 lb", "275 lb", "285 lb", "300 lb", "240 lb", "325 lb",
                "350 lb",
            ])
        #expect(rows.allSatisfy { $0.percent == nil })
        #expect(rows.filter(\.isDeload).map(\.id) == [5, 9])
    }

    @Test func inARunWithNoMaxAWeekReadsInItsPercentage() throws {
        let plan = try pillarsPlan(max: nil)

        #expect(plan.line == "Planned in Pillars · no est. 1RM yet")
        #expect(plan.blocks.first?.rows.map(\.value) == ["65%", "68%", "70.5%", "72.5%", "60%"])
    }

    /// The overview demo's Weighted Pull-up sheet: "Planned in Pillars · added weight", each week "+25 lb".
    @Test func aLoadAddedToTheBodyIsSaidSoAndEachWeekIsSigned() throws {
        let pillars = try Program.sample("pillars")
        let pullUp = try #require(pillars.mainLifts.last)
        let plan = LiftPlan(of: pullUp, in: pillars, max: 41, progress: try .pillars())
        let preview = LiftPlan(of: pullUp, in: pillars, max: 41)

        #expect(plan.line == "Planned in Pillars · added weight")
        #expect(plan.blocks.first?.rows.map(\.value) == ["+25 lb", "+30 lb", "+30 lb", "+30 lb", "+25 lb"])
        #expect(preview.line == "In Pillars · added weight")
        #expect(LiftPlan(of: pullUp, in: pillars, max: nil).line == "In Pillars · no est. 1RM yet")
    }

    @Test func withNoRunNoWeekShowsProgress() throws {
        #expect(try plan().blocks.flatMap(\.rows).allSatisfy { $0.fill == .plain })
    }

    private func pillarsPlan(max: Double? = 368) throws -> LiftPlan {
        let pillars = try Program.sample("pillars")
        return LiftPlan(of: try #require(pillars.mainLifts.first), in: pillars, max: max, progress: try .pillars())
    }
}
