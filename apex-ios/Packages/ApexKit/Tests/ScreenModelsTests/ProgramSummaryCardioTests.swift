import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// The Program summary's Cardio section (Program Summary Demo `:26`): Runs, Time and Longest, from every run dated
/// from the run's first day to its last (NEEDS BEN 7), folded or not; none logged hides it (NEEDS BEN 6). The run is
/// the sample Pillars from Monday 2026-08-03, its last day Sunday 2026-10-18, seen on Monday 2026-10-19.
struct ProgramSummaryCardioTests: SummaryTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        fixture.today.iso = "2026-10-19"
        try done(week: 1, session: "lower-strength-squat")
    }

    /// `miles` in `minutes` on `iso`.
    private func ran(_ miles: Double, in minutes: Int, on iso: String) throws {
        try fixture.store.saveRun(
            LoggedRun(
                day: try #require(Day(iso: iso)), meters: Measures.meters(miles, in: .miles), seconds: minutes * 60))
    }

    private func lines(_ storage: (any AppStorage)? = nil) throws -> [[String?]] {
        try summary(on: home(storage)).cardio.map { [$0.label, $0.strong, $0.rest] }
    }

    /// 13.4 mi in 128 min: 9:33 a mile. The longest is a tie of 5.2 mi, which goes to the later day.
    @Test func runsTimeAndLongest() throws {
        try ran(3, in: 30, on: "2026-08-10")
        try ran(5.2, in: 50, on: "2026-09-05")
        try ran(5.2, in: 48, on: "2026-10-11")

        #expect(
            try lines() == [
                ["Runs", "3", " · 13.4 mi"],
                ["Time", "2 h 8 m", " · avg 9:33 /mi"],
                ["Longest", "5.2 mi", " · Oct 11"],
            ])
    }

    @Test func aRunBeforeTheFirstDayOrAfterTheLastIsOut() throws {
        try ran(3, in: 30, on: "2026-08-02")
        try ran(4, in: 40, on: "2026-08-03")
        try ran(5, in: 50, on: "2026-10-19")

        #expect(try lines().first == ["Runs", "1", " · 4.0 mi"])
    }

    @Test func anEndedRunCountsToTheDayItEnded() throws {
        try ran(4, in: 40, on: "2026-08-20")
        try ran(5, in: 50, on: "2026-08-21")
        fixture.today.iso = "2026-08-20"
        try fixture.store.endRun(on: fixture.today.day)

        #expect(try lines().first == ["Runs", "1", " · 4.0 mi"])
    }

    @Test func inKilometresTheLinesAreInKilometres() throws {
        try ran(3.1, in: 28, on: "2026-08-10")
        try fixture.store.setDistanceUnit(.kilometers)

        #expect(try lines().map { $0[2] } == [" · 5.0 km", " · avg 5:37 /km", " · Aug 10"])
        #expect(try lines()[2][1] == "5.0 km")
    }

    @Test func noRunIsNoSection() throws {
        #expect(try summary(on: home()).cardio.isEmpty)
    }

    @Test func aFailedRunsReadFailsThePage() throws {
        let storage = FailingStorage(fixture.store)
        storage.failsRunsRead = true
        let home = home(storage)
        home.openSummary()

        guard case .summary(let model) = home.path.last, case .failed = model.page else {
            Issue.record("expected the summary to fail, got \(home.path)")
            return
        }
    }
}
