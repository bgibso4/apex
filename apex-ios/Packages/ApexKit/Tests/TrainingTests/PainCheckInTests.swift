import Core
import Testing
import Training

/// When the next-day pain check-in asks about a run (home-decisions turn 22; plan 2026-12-03-run-check-in): on the
/// day after its day and the day after that, by calendar days, while its Pain after is not given.
struct PainCheckInTests {
    private func run(on day: String = "2026-08-18", painAfter: Int? = nil) throws -> LoggedRun {
        LoggedRun(day: try #require(Day(iso: day)), meters: 5_000, seconds: 1_800, painAfter: painAfter)
    }

    private func due(_ run: LoggedRun, on day: String) throws -> Bool {
        PainCheckIn.isDue(run, on: try #require(Day(iso: day)))
    }

    @Test func itIsDueTheDayAfterAndTheDayAfterThatOnly() throws {
        let run = try run()
        #expect(try !due(run, on: "2026-08-17"))
        #expect(try !due(run, on: "2026-08-18"))
        #expect(try due(run, on: "2026-08-19"))
        #expect(try due(run, on: "2026-08-20"))
        #expect(try !due(run, on: "2026-08-21"))
    }

    /// Across a month's end, by calendar days.
    @Test func itCountsCalendarDaysAcrossAMonth() throws {
        let run = try run(on: "2026-08-31")
        #expect(try due(run, on: "2026-09-02"))
        #expect(try !due(run, on: "2026-09-03"))
    }

    /// "No delayed rating": a Pain after given, 0 among them, is never asked again.
    @Test func aGivenPainAfterIsNeverDue() throws {
        #expect(try !due(run(painAfter: 0), on: "2026-08-19"))
        #expect(try !due(run(painAfter: 6), on: "2026-08-20"))
    }

    /// The scale every check reads: 0, none, to 10, the worst (turn 21: "0 to 10").
    @Test func theScaleIs0Through10() {
        #expect(PainCheckIn.scale == 0...10)
    }
}
