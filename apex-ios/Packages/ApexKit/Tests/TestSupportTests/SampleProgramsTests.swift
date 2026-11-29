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
}
