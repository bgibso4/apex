import Core
import ScreenModels
import TestSupport
import Testing
import Training

/// What the preview's Progression says. Summit and its four est. 1RMs are the preview demo's
/// (`design/export/app/preview.dc.html`).
struct ProgramProgressionTests {
    @Test func aLiftWithAMaxReadsInPoundsFromItsFirstWorkingWeekToItsLast() throws {
        let progression = ProgramProgression(of: try .sample("summit"), maxes: Program.sampleMaxes)

        #expect(progression.lifts.map(\.name) == ["Back Squat", "Bench Press", "Deadlift", "Overhead Press"])
        #expect(
            progression.lifts.map(\.line) == [
                "5×5 · 260 lb → 3×2 · 340 lb", "5×5 · 180 lb → 3×2 · 235 lb", "5×5 · 300 lb → 3×2 · 395 lb",
                "5×5 · 110 lb → 3×2 · 150 lb",
            ])
        #expect(progression.note == "From your est. 1RM")
    }

    @Test func aLiftWithNoMaxReadsInPercentages() throws {
        let progression = ProgramProgression(of: try .sample("summit"), maxes: [:])

        #expect(progression.lifts.map(\.line) == Array(repeating: "5×5 · 70% → 3×2 · 92.5%", count: 4))
        #expect(progression.note == nil)
    }

    @Test func eachLiftReadsInWhatItHas() throws {
        let progression = ProgramProgression(of: try .sample("summit"), maxes: ["bench-press": 255])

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

        #expect(ProgramProgression(of: program, maxes: ["back-squat": 300]).lifts.first?.line == "4×8 · 235 → 250 lb")
        #expect(ProgramProgression(of: program, maxes: [:]).lifts.first?.line == "4×8 · 79 → 84%")
    }

    /// Functional Athlete runs from 4×8 to its Realization week's 3×3.
    @Test func endsThatDifferEachSayTheirSetsAndReps() throws {
        let program = try #require(Program.builtIn.first { $0.id == "functional-athlete" })

        #expect(ProgramProgression(of: program, maxes: [:]).lifts.first?.line == "4×8 · 75% → 3×3 · 90%")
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
                    Exercise(id: "lift", name: "Lift"),
                    weeks: [
                        .sets(5, reps: 5, percent: 70), .sets(5, reps: 5, percent: 75), .sets(3, reps: 5, percent: 60),
                    ])
            ]
        )

        #expect(ProgramProgression(of: program, maxes: [:]).lifts.first?.line == "5×5 · 70 → 75%")
    }

    /// Where every week that plans a weight is a deload, the deloads are all there is to say.
    @Test func aLiftOfDeloadsAloneReadsInThem() {
        let lift = MainLift(Exercise(id: "lift", name: "Lift"), weeks: [.sets(3, reps: 5, percent: 60)])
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

        #expect(ProgramProgression(of: program, maxes: [:]).lifts.first?.line == "3×5 · 60%")
    }

    @Test func aLiftOfOneWeightSaysItOnce() {
        let program = Program.one(weeks: [.sets(3, reps: 5, percent: 80), .sets(3, reps: 5, percent: 80)])

        #expect(ProgramProgression(of: program, maxes: [:]).lifts.first?.line == "3×5 · 80%")
        #expect(ProgramProgression(of: program, maxes: ["lift": 200]).lifts.first?.line == "3×5 · 160 lb")
    }

    /// The step line: a step per week, as high as the week's percentage sits between the lowest and the highest.
    /// The test week plans no weight, so the line ends before it.
    @Test func theStepsFollowTheWeeksPercentages() throws {
        let steps = try #require(
            ProgramProgression(of: try .sample("summit"), maxes: Program.sampleMaxes).lifts.first?.steps)

        #expect(steps.count == 12)
        #expect(steps[3] == 0)
        #expect(steps[10] == 1)
        #expect(steps[11] == nil)
        #expect(steps[0] == (70.0 - 60) / (92.5 - 60))
        #expect(steps[7] == (65.0 - 60) / (92.5 - 60))
    }

    @Test func aLiftThatNeverChangesIsAFlatLine() {
        let program = Program.one(weeks: [.sets(3, reps: 5, percent: 80), .sets(3, reps: 5, percent: 80)])

        #expect(ProgramProgression(of: program, maxes: [:]).lifts.first?.steps == [0.5, 0.5])
    }

    @Test func aLiftThatOnlyTestsHasNoLineAndSaysSo() {
        let program = Program.one(weeks: [.test, .test])
        let lift = ProgramProgression(of: program, maxes: ["lift": 200]).lifts.first

        #expect(lift?.steps == [nil, nil])
        #expect(lift?.line == "A heavy single")
    }

    @Test func theAccessoriesRowCountsThemAndSaysTheFirstBlocksWork() throws {
        let row = ProgramProgression(of: try .sample("summit"), maxes: [:]).accessories

        #expect(row?.title == "8 accessories")
        #expect(row?.line == "Base 3×10–12 · step up when easy")
    }

    /// The row counts what its sheet lists: the accessories of the week the sheet shows, not every one the program
    /// names (J10: the overview said "8 accessories" over a sheet of 7). One with no work that week is not counted.
    @Test func theAccessoriesRowCountsTheWeekItsSheetLists() {
        let curl = Exercise(id: "curl", name: "Curl")
        let raise = Exercise(id: "raise", name: "Raise")
        let slots: [ExerciseSlot<SessionExercise>] = [
            .single(.accessory(curl, [SetWork(sets: 3, .reps(12))])),
            .single(.accessory(raise, [])),
        ]
        let program = Program(
            id: "short",
            name: "Short",
            goal: "Strength",
            level: "Beginner",
            line: "One week.",
            blocks: [Program.Block("Base", weeks: 1, accessories: "3×12")],
            weekStart: .sunday,
            sessions: [Program.Session("A", on: .monday, slots: slots)]
        )

        #expect(program.accessoryCount == 2)
        #expect(program.accessoryCount(inWeek: 1) == 1)
        #expect(ProgramProgression(of: program, maxes: [:]).accessories?.title == "1 accessory")
    }

    /// A week whose accessories all stop short plans none: its sheet would list nothing, so there is no row.
    @Test func aWeekThatPlansNoAccessoryHasNoRow() {
        let program = Program(
            id: "none",
            name: "None",
            goal: "Strength",
            level: "Beginner",
            line: "One week.",
            blocks: [Program.Block("Base", weeks: 1, accessories: "3×12")],
            weekStart: .sunday,
            sessions: [
                Program.Session("A", on: .monday, slots: [.single(.accessory(Exercise(id: "c", name: "C"), []))])
            ]
        )

        #expect(program.accessoryCount == 1)
        #expect(ProgramProgression(of: program, maxes: [:]).accessories == nil)
    }

    @Test func oneAccessoryIsNotPlural() {
        let program = Program.one(weeks: [.test, .test], accessoryCount: 1)

        #expect(ProgramProgression(of: program, maxes: [:]).accessories?.title == "1 accessory")
        #expect(ProgramProgression(of: program, maxes: [:]).accessories?.line == "Step up when easy")
    }

    /// The demo draws no Progression for Anchor: no main lift, no accessory.
    @Test func aProgramWithNeitherHasNeitherSection() throws {
        let progression = ProgramProgression(of: try .sample("anchor"), maxes: Program.sampleMaxes)

        #expect(progression.lifts == [])
        #expect(progression.accessories == nil)
        #expect(progression.note == nil)
    }

    // MARK: With a run (the overview demo's Pillars, in week 3)

    @Test func inARunALiftSaysThisWeeksWorkInPoundsOrInPercentages() throws {
        let progression = ProgramProgression(
            of: try .sample("pillars"), maxes: Program.overviewSampleMaxes, progress: try .pillars())

        #expect(
            progression.lifts.map(\.line) == [
                "This week 4×7 · 260 lb", "This week 4×7 · 190 lb", "This week 4×7 · 290 lb", "This week 4×7 · +30 lb",
            ])
        #expect(progression.note == "Planned weight")
        #expect(progression.lifts.map(\.currentStep) == [2, 2, 2, 2])
    }

    /// Ben, 2026-12-05, issue 375: "Weighted pull-up, planned load: Added weight, +29 lb".
    @Test func aLoadAddedToTheBodyIsSignedThisWeekAndAcrossItsPlan() throws {
        let pillars = try Program.sample("pillars")
        let inRun = ProgramProgression(of: pillars, maxes: Program.overviewSampleMaxes, progress: try .pillars())
        let preview = ProgramProgression(of: pillars, maxes: Program.overviewSampleMaxes)

        #expect(inRun.lifts.last?.line == "This week 4×7 · +30 lb")
        #expect(preview.lifts.last?.line == "4×8 · +25 lb → 1×1 · +40 lb")
        #expect(inRun.lifts.first?.line == "This week 4×7 · 260 lb")
    }

    @Test func inARunWithNoMaxesNothingIsSaidToBeAPlannedWeight() throws {
        let progression = ProgramProgression(of: try .sample("pillars"), maxes: [:], progress: try .pillars())

        #expect(progression.note == nil)
        #expect(progression.lifts.first?.line == "This week 4×7 · 70.5%")
    }

    @Test func aWeekThatTestsSaysSo() throws {
        let program = Program.one(weeks: [.sets(3, reps: 3, percent: 90), .test])
        let run = ProgramRun(programID: program.id, startedOn: try #require(Day(iso: "2026-08-03")))
        let progress = RunProgress(run: run, of: program, on: try #require(Day(iso: "2026-08-10")))

        let lift = ProgramProgression(of: program, maxes: ["lift": 200], progress: progress).lifts.first

        #expect(lift?.line == "Heavy single this week")
        #expect(lift?.currentStep == 1)
    }

    /// Review focus: outside the run's weeks there is no "this week", so a lift reads as it does in a preview.
    @Test(arguments: ["2026-08-02", "2026-10-19"])
    func outsideTheRunsWeeksALiftSaysItsWholePlan(iso: String) throws {
        let progression = ProgramProgression(
            of: try .sample("pillars"), maxes: Program.overviewSampleMaxes, progress: try .pillars(on: iso))

        #expect(progression.lifts.first?.line == "4×8 · 240 lb → 1×1 · 350 lb")
        #expect(progression.lifts.first?.currentStep == nil)
        #expect(progression.accessories?.line == "Hypertrophy 3×10–12 · step up when easy")
    }

    @Test func inARunTheAccessoriesAreTheBlocksTheRunIsIn() throws {
        let pillars = try Program.sample("pillars")

        #expect(
            ProgramProgression(of: pillars, maxes: [:], progress: try .pillars()).accessories?.line
                == "This block 3×10–12 · step up when easy")
        #expect(
            ProgramProgression(of: pillars, maxes: [:], progress: try .pillars(on: "2026-09-10")).accessories?.line
                == "This block 3×8 · step up when easy")
    }

    @Test func withNoRunNoStepIsCurrent() throws {
        let progression = ProgramProgression(of: try .sample("summit"), maxes: Program.sampleMaxes)

        #expect(progression.lifts.allSatisfy { $0.currentStep == nil })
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
            mainLifts: [MainLift(Exercise(id: "lift", name: "Lift"), weeks: weeks)],
            accessoryCount: accessoryCount
        )
    }
}
