import Core
import TestSupport
import Testing
import Training

/// The mock's sample programs, as `design/export/app/library.dc.html` draws them.
struct SampleProgramsTests {
    @Test func theyAreTheMocksSixInItsOrder() {
        #expect(Program.samples.map(\.name) == ["Pillars", "Anchor", "Summit", "Foundations", "Rebuild", "Engine"])
        #expect(Program.samples.map(\.weekCount) == [11, 6, 12, 8, 4, 8])
        #expect(Program.samples.map(\.daysAWeek) == [5, 4, 4, 3, 3, 4])
        #expect(Set(Program.samples.map(\.id)).count == 6)
    }

    /// A sample block has a short form only where one reads naturally: the two words Ben's own programs shorten.
    /// Summit's one-week Test has none, so where its name does not fit under its bar it is not drawn.
    @Test func onlyHypertrophyAndStrengthHaveAShortForm() {
        let shortened = Program.samples.flatMap(\.blocks).filter { $0.shortName != nil }

        #expect(shortened.map(\.name) == ["Hypertrophy", "Strength", "Strength"])
        #expect(shortened.map(\.shortName) == ["Hyp", "Str", "Str"])
    }

    /// Summit's week is the one `design/export/app/preview.dc.html` lists under every week.
    @Test func summitsWeekIsThePreviewDemos() throws {
        let summit = try #require(Program.samples.first { $0.id == "summit" })

        let names = summit.sessions.map(\.name)
        #expect(names == ["Lower · Squat", "Upper · Bench", "Lower · Deadlift", "Upper · Press"])
        let weekdays = summit.sessions.map(\.weekday)
        #expect(weekdays == [.monday, .tuesday, .thursday, .saturday])
    }

    /// Summit's main lifts are the four the preview demo's Progression lists, with the weeks its lift sheets draw.
    @Test func summitsMainLiftsAreThePreviewDemos() throws {
        let summit = try #require(Program.samples.first { $0.id == "summit" })

        #expect(summit.mainLifts.map(\.lift.name) == ["Back Squat", "Bench Press", "Deadlift", "Overhead Press"])
        for lift in summit.mainLifts {
            #expect(
                lift.weeks == [
                    .sets(5, reps: 5, percent: 70), .sets(5, reps: 5, percent: 72.5), .sets(5, reps: 5, percent: 75),
                    .sets(3, reps: 5, percent: 60),
                    .sets(4, reps: 4, percent: 77.5), .sets(4, reps: 4, percent: 80), .sets(4, reps: 4, percent: 82.5),
                    .sets(3, reps: 3, percent: 65),
                    .sets(3, reps: 2, percent: 87.5), .sets(3, reps: 2, percent: 90), .sets(3, reps: 2, percent: 92.5),
                    .test,
                ])
        }
        #expect(summit.accessoryCount == 8)
        #expect(summit.blocks.map(\.rpeCap) == [8, 9, 9, nil])
        #expect(summit.blocks.map(\.accessories) == ["3×10–12", "3×8", "2 sets", nil])
    }

    /// Pillars' main lifts are the four the overview demo's Progression lists, and every planned weight of the three
    /// barbell lifts is the one its lift sheets draw (`design/export/app/program.dc.html`).
    @Test func pillarsMainLiftsPlanTheOverviewDemosWeights() throws {
        let pillars = try #require(Program.samples.first { $0.id == "pillars" })
        let demo: [Exercise.ID: [Int]] = [
            "back-squat": [240, 250, 260, 265, 220, 275, 285, 300, 240, 325, 350],
            "bench-press": [175, 185, 190, 195, 165, 205, 210, 225, 175, 240, 260],
            "trap-bar-deadlift": [270, 280, 290, 300, 250, 310, 320, 340, 270, 365, 390],
            // The demo's added weight (+25, +27, +29, … +54) is no 5 lb step and follows no one est. 1RM: these are
            // the steps nearest its week 3, the one the overview draws (+30 for its +29; issue 375, B4).
            "weighted-pull-up": [25, 30, 30, 30, 25, 30, 30, 35, 25, 35, 40],
        ]

        #expect(
            pillars.mainLifts.map(\.lift.name) == [
                "Back Squat", "Bench Press", "Trap Bar Deadlift", "Weighted Pull-up",
            ])
        #expect(Set(Program.overviewSampleMaxes.keys) == Set(demo.keys))
        for lift in pillars.mainLifts {
            guard let max = Program.overviewSampleMaxes[lift.lift.id] else { continue }
            let planned = lift.weeks.map { work -> Int? in
                guard case .sets(_, _, let percent) = work else { return nil }
                return PlannedWeight.pounds(percent: percent, of: max)
            }
            #expect(planned == demo[lift.lift.id], "\(lift.lift.id)")
        }
        // Counted from the sessions the demos list, as its Accessories sheet lists them (J10).
        #expect(pillars.accessoryCount == 7)
        #expect(pillars.blocks.map(\.rpeCap) == [8, 9, 9])
        #expect(pillars.blocks.map(\.accessories) == ["3×10–12", "3×8", "2 sets"])
    }

    /// The demos draw no Progression for the other four, so only Summit and Pillars have main lifts to check.
    @Test func everyMainLiftHasWorkForEveryWeek() {
        for program in Program.samples {
            for lift in program.mainLifts {
                #expect(lift.weeks.count == program.weekCount, "\(program.id): \(lift.lift.id)")
            }
        }
    }

    /// Thursday, the day the mocks are drawn on, is the six the Workout demo lists (`workout.dc.html`), the
    /// push-up and the plank a superset, with its warm-up of about 12 minutes and its two post-workout protocols.
    @Test func pillarsThursdayIsTheWorkoutDemos() throws {
        let pillars = try #require(Program.samples.first { $0.id == "pillars" })
        let thursday = try #require(pillars.sessions(on: .thursday).first)

        #expect(
            thursday.exercises.map(\.exercise.name) == [
                "Weighted Pull-up", "Barbell Row", "Overhead Press", "Plyo Push-up", "Copenhagen Plank", "Hammer Curl",
            ])
        guard case .superset(let members) = thursday.slots[3] else {
            Issue.record("Thursday's fourth slot is not a superset: \(thursday.slots[3])")
            return
        }
        #expect(members.count == 2)
        #expect(thursday.warmUp.compactMap(\.minutes).reduce(0, +) == 12)
        #expect(thursday.postWorkout.map(\.name) == ["Hip Mobility", "Dead Hang"])
        // Every exercise has work in each of the eleven weeks.
        #expect(pillars.planned(thursday, inWeek: 11).flatMap(\.members).count == 6)
        // Pillars' count is its sessions' (J10), never a stated one: some of them list exercises.
        #expect(pillars.accessoryCount == pillars.accessories(inWeek: 11).count)
    }
}
