import ScreenModels
import TestSupport
import Testing
import Training

/// What the preview's Progression says. Summit and its four est. 1RMs are the preview demo's
/// (`design/export/app/preview.dc.html`).
struct PreviewProgressionTests {
    @Test func aLiftWithAMaxReadsInPoundsFromItsFirstWorkingWeekToItsLast() throws {
        let progression = PreviewProgression(of: try .sample("summit"), maxes: Program.sampleMaxes)

        #expect(progression.lifts.map(\.name) == ["Back Squat", "Bench Press", "Deadlift", "Overhead Press"])
        #expect(
            progression.lifts.map(\.line) == [
                "5×5 · 260 lb → 3×2 · 340 lb", "5×5 · 180 lb → 3×2 · 235 lb", "5×5 · 300 lb → 3×2 · 395 lb",
                "5×5 · 110 lb → 3×2 · 150 lb",
            ])
        #expect(progression.note == "From your est. 1RM")
    }

    @Test func aLiftWithNoMaxReadsInPercentages() throws {
        let progression = PreviewProgression(of: try .sample("summit"), maxes: [:])

        #expect(progression.lifts.map(\.line) == Array(repeating: "5×5 · 70% → 3×2 · 92.5%", count: 4))
        #expect(progression.note == nil)
    }

    @Test func eachLiftReadsInWhatItHas() throws {
        let progression = PreviewProgression(of: try .sample("summit"), maxes: ["bench-press": 255])

        #expect(
            progression.lifts.map(\.line) == [
                "5×5 · 70% → 3×2 · 92.5%", "5×5 · 180 lb → 3×2 · 235 lb", "5×5 · 70% → 3×2 · 92.5%",
                "5×5 · 70% → 3×2 · 92.5%",
            ])
        #expect(progression.note == "From your est. 1RM")
    }

    /// Pillars Hypertrophy is 4×8 from its first week to its last: the sets and reps are said once.
    @Test func endsThatShareTheirSetsAndRepsSayThemOnce() throws {
        let program = try #require(Program.builtIn.first { $0.id == "pillars-hypertrophy" })

        #expect(PreviewProgression(of: program, maxes: ["back-squat": 300]).lifts.first?.line == "4×8 · 235 → 250 lb")
        #expect(PreviewProgression(of: program, maxes: [:]).lifts.first?.line == "4×8 · 79 → 84%")
    }

    /// Functional Athlete runs from 4×8 to its Realization week's 3×3.
    @Test func endsThatDifferEachSayTheirSetsAndReps() throws {
        let program = try #require(Program.builtIn.first { $0.id == "functional-athlete" })

        #expect(PreviewProgression(of: program, maxes: [:]).lifts.first?.line == "4×8 · 75% → 3×3 · 90%")
    }

    /// A deload is never an end: a program that closes on one reads to the week before it.
    @Test func aDeloadIsNeverAnEnd() {
        let program = Program(
            id: "closes-light",
            name: "Closes light",
            goal: "Strength",
            level: "Advanced",
            line: "Ends on a deload.",
            blocks: [Program.Block("Only", weeks: 3, deloadLast: true)],
            weekStart: .sunday,
            sessions: [Program.Session("Lift", on: .monday)],
            mainLifts: [
                MainLift(
                    Lift(id: "lift", name: "Lift"),
                    weeks: [
                        .sets(5, reps: 5, percent: 70), .sets(5, reps: 5, percent: 75), .sets(3, reps: 5, percent: 60),
                    ])
            ]
        )

        #expect(PreviewProgression(of: program, maxes: [:]).lifts.first?.line == "5×5 · 70 → 75%")
    }

    /// Where every week that plans a weight is a deload, the deloads are all there is to say.
    @Test func aLiftOfDeloadsAloneReadsInThem() {
        let lift = MainLift(Lift(id: "lift", name: "Lift"), weeks: [.sets(3, reps: 5, percent: 60)])
        let program = Program(
            id: "light",
            name: "Light",
            goal: "Strength",
            level: "Advanced",
            line: "One easy week.",
            blocks: [Program.Block("Only", weeks: 1, deloadLast: true)],
            weekStart: .sunday,
            sessions: [Program.Session("Lift", on: .monday)],
            mainLifts: [lift]
        )

        #expect(PreviewProgression(of: program, maxes: [:]).lifts.first?.line == "3×5 · 60%")
    }

    @Test func aLiftOfOneWeightSaysItOnce() {
        let program = Program.one(weeks: [.sets(3, reps: 5, percent: 80), .sets(3, reps: 5, percent: 80)])

        #expect(PreviewProgression(of: program, maxes: [:]).lifts.first?.line == "3×5 · 80%")
        #expect(PreviewProgression(of: program, maxes: ["lift": 200]).lifts.first?.line == "3×5 · 160 lb")
    }

    /// The step line: a step per week, as high as the week's percentage sits between the lowest and the highest.
    /// The test week plans no weight, so the line ends before it.
    @Test func theStepsFollowTheWeeksPercentages() throws {
        let steps = try #require(
            PreviewProgression(of: try .sample("summit"), maxes: Program.sampleMaxes).lifts.first?.steps)

        #expect(steps.count == 12)
        #expect(steps[3] == 0)
        #expect(steps[10] == 1)
        #expect(steps[11] == nil)
        #expect(steps[0] == (70.0 - 60) / (92.5 - 60))
        #expect(steps[7] == (65.0 - 60) / (92.5 - 60))
    }

    @Test func aLiftThatNeverChangesIsAFlatLine() {
        let program = Program.one(weeks: [.sets(3, reps: 5, percent: 80), .sets(3, reps: 5, percent: 80)])

        #expect(PreviewProgression(of: program, maxes: [:]).lifts.first?.steps == [0.5, 0.5])
    }

    @Test func aLiftThatOnlyTestsHasNoLineAndSaysSo() {
        let program = Program.one(weeks: [.test, .test])
        let lift = PreviewProgression(of: program, maxes: ["lift": 200]).lifts.first

        #expect(lift?.steps == [nil, nil])
        #expect(lift?.line == "A heavy single")
    }

    @Test func theAccessoriesRowCountsThemAndSaysTheFirstBlocksWork() throws {
        let row = PreviewProgression(of: try .sample("summit"), maxes: [:]).accessories

        #expect(row?.title == "8 accessories")
        #expect(row?.line == "Base 3×10–12 · step up when easy")
    }

    @Test func oneAccessoryIsNotPlural() {
        let program = Program.one(weeks: [.test, .test], accessoryCount: 1)

        #expect(PreviewProgression(of: program, maxes: [:]).accessories?.title == "1 accessory")
        #expect(PreviewProgression(of: program, maxes: [:]).accessories?.line == "Step up when easy")
    }

    /// The demo draws no Progression for Anchor: no main lift, no accessory.
    @Test func aProgramWithNeitherHasNeitherSection() throws {
        let progression = PreviewProgression(of: try .sample("anchor"), maxes: Program.sampleMaxes)

        #expect(progression.lifts == [])
        #expect(progression.accessories == nil)
        #expect(progression.note == nil)
    }
}

extension Program {
    static func sample(_ id: Program.ID) throws -> Program {
        try #require(samples.first { $0.id == id })
    }

    /// A program of one block, with one main lift whose id is "lift".
    static func one(weeks: [MainLift.Work], accessoryCount: Int = 0) -> Program {
        Program(
            id: "one",
            name: "One",
            goal: "Strength",
            level: "Advanced",
            line: "One lift.",
            blocks: [Block("Only", weeks: weeks.count)],
            weekStart: .sunday,
            sessions: [Session("Lift", on: .monday)],
            mainLifts: [MainLift(Lift(id: "lift", name: "Lift"), weeks: weeks)],
            accessoryCount: accessoryCount
        )
    }
}
