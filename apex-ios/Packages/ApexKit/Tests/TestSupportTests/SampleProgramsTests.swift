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

    /// The demos draw no Progression for the other five, so only Summit has main lifts to check.
    @Test func everyMainLiftHasWorkForEveryWeek() {
        for program in Program.samples {
            for lift in program.mainLifts {
                #expect(lift.weeks.count == program.weekCount, "\(program.id): \(lift.lift.id)")
            }
        }
    }
}
