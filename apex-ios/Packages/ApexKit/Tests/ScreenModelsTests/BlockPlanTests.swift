import ScreenModels
import TestSupport
import Testing
import Training

/// A block's sheet: The plan. Summit's are the preview demo's four.
struct BlockPlanTests {
    @Test func aBlockSaysItsPlan() throws {
        let plan = try #require(BlockPlan(ofBlock: 0, in: try .sample("summit")))

        #expect(plan.id == 0)
        #expect(plan.title == "Base")
        #expect(plan.line == "Block 1 of 4")
        #expect(
            plan.rows == [
                Stat(value: "1–4", label: "Weeks"),
                Stat(value: "5×5 · 70 → 75%", label: "Main lifts"),
                Stat(value: "8", label: "RPE cap"),
                Stat(value: "3×10–12, step up when easy", label: "Accessories"),
                Stat(value: "Week 4, no step-ups", label: "Deload"),
            ])
    }

    @Test func aBlockThatOnlyTestsSaysNoneForWhatItLacks() throws {
        let plan = try #require(BlockPlan(ofBlock: 3, in: try .sample("summit")))

        #expect(plan.line == "Block 4 of 4")
        #expect(plan.rows.map(\.value) == ["12", "A heavy single", "None", "None", "None"])
    }

    @Test func aBlockWithNoDeloadSaysNone() throws {
        let plan = try #require(BlockPlan(ofBlock: 2, in: try .sample("summit")))

        #expect(plan.rows.map(\.value) == ["9–11", "3×2 · 87.5 → 92.5%", "9", "2 sets, step up when easy", "None"])
    }

    /// Pillars Hypertrophy gives each lift its own percentages: the block says what they share.
    @Test func liftsThatDifferInPercentagesSayTheirSetsAndReps() throws {
        let program = try #require(Program.builtIn.first { $0.id == "pillars-hypertrophy" })

        let rows = try #require(BlockPlan(ofBlock: 0, in: program)).rows

        #expect(rows.map(\.value) == ["1–6", "4×8", "8", "3×8–15, step up when easy", "None"])
    }

    @Test func liftsThatShareNothingAreSaidToDiffer() throws {
        let one = Program.one(weeks: [.sets(5, reps: 5, percent: 70)])
        let program = Program(
            id: one.id,
            name: one.name,
            goal: one.goal,
            level: one.level,
            line: one.line,
            blocks: one.blocks,
            weekStart: one.weekStart,
            sessions: one.sessions,
            mainLifts: one.mainLifts + [
                MainLift(Exercise(id: "other", name: "Other"), weeks: [.sets(3, reps: 8, percent: 60)])
            ]
        )

        #expect(try #require(BlockPlan(ofBlock: 0, in: program)).rows[1] == Stat(value: "By lift", label: "Main lifts"))
    }

    @Test func aProgramWithNoMainLiftsSaysNone() throws {
        let rows = try #require(BlockPlan(ofBlock: 0, in: try .sample("anchor"))).rows

        #expect(rows[1] == Stat(value: "None", label: "Main lifts"))
    }

    @Test func aBlockTheProgramDoesNotHaveHasNoPlan() throws {
        let summit = try Program.sample("summit")

        #expect(BlockPlan(ofBlock: 4, in: summit) == nil)
        #expect(BlockPlan(ofBlock: -1, in: summit) == nil)
    }

    // MARK: With a run (the overview demo's Pillars, in week 3)

    @Test func inARunABlockSaysWhereItStandsAndItsDates() throws {
        let pillars = try Program.sample("pillars")

        let strength = try #require(BlockPlan(ofBlock: 1, in: pillars, progress: try .pillars()))
        #expect(strength.title == "Strength")
        #expect(strength.line == "Block 2 of 3")
        #expect(strength.note == "Starts Sep 7")
        #expect(strength.rows.first == Stat(value: "6–9 · Sep 7 – Oct 4", label: "Weeks"))
        #expect(strength.rows.last == Stat(value: "Week 9, no step-ups", label: "Deload"))

        let hypertrophy = try #require(BlockPlan(ofBlock: 0, in: pillars, progress: try .pillars()))
        #expect(hypertrophy.note == "Week 3 of 5")
        #expect(hypertrophy.rows.first == Stat(value: "1–5 · Aug 3 – Sep 6", label: "Weeks"))
    }

    @Test func withNoRunABlockHasNoNoteAndNoDates() throws {
        let plan = try #require(BlockPlan(ofBlock: 0, in: try .sample("summit")))

        #expect(plan.note == nil)
        #expect(plan.rows.first == Stat(value: "1–4", label: "Weeks"))
    }
}
