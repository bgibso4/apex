import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Home's celebration card once the run is past its last week (Home Explorations 13f, 14, 15a and 19b; segment 7's
/// plan, rules taken 7 and 8). The run is the demo's Pillars, eleven weeks from Monday 2026-08-03 to Sunday
/// 2026-10-18, five sessions a week, seen on Monday 2026-10-19 unless a test says otherwise.
struct ProgramCompleteTests {
    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        fixture.today.iso = "2026-10-19"
    }

    @Test func pastItsLastWeekTheCelebrationCardSaysWhatRan() throws {
        let card = try celebration(on: home())

        #expect(card.eyebrow == "✓ Program complete")
        #expect(card.name == "Pillars")
        #expect(card.ran == "11 weeks · Aug 3 – Oct 18")
        let weeks = try Program.sample("pillars").blocks.map(\.weeks.count)
        #expect(card.blocks.map(\.bars.count) == weeks)
    }

    /// The card is the finished run's only: on its last day the run is still in its last week.
    @Test func onItsLastDayThereIsNoCelebration() throws {
        fixture.today.iso = "2026-10-18"

        #expect(try run(on: home()).celebration == nil)
    }

    /// Adherence: sessions done of those dated, as a whole percent. PRs: every PR of the run's workouts, History's
    /// rule. Best streak: the most weeks in a row with every session done.
    @Test func itsNumbersAreTheWholeRuns() throws {
        try doAll(ofWeek: 1)
        try done(
            week: 2, session: "upper-strength-heavy-pull", sets: ["barbell-row": [1: SetValues(pounds: 160, reps: 8)]])
        try done(
            week: 3, session: "upper-strength-heavy-pull", sets: ["barbell-row": [1: SetValues(pounds: 165, reps: 8)]])

        #expect(
            try celebration(on: home()).stats == [
                // 7 of 55.
                SummaryStat([.number("13"), .unit("%")], label: "Adherence"),
                SummaryStat([.number("1")], label: "PR"),
                SummaryStat([.number("1"), .unit(" wk")], label: "Best streak"),
            ])
    }

    @Test func aStreakOfWeeksIsWrittenWks() throws {
        try doAll(ofWeek: 1)
        try doAll(ofWeek: 2)

        #expect(
            try celebration(on: home()).stats.last == SummaryStat([.number("2"), .unit(" wks")], label: "Best streak"))
    }

    /// Each week's bar is filled by the share of its sessions done, as the ended program's columns are.
    @Test func eachWeeksBarIsFilledByItsShareDone() throws {
        try done(week: 2, session: "upper-strength-heavy-pull")

        let bars = try celebration(on: home()).blocks.flatMap(\.bars)
        #expect(Array(bars.map(\.fill).prefix(3)) == [0, 0.2, 0].map { WeekBar.Fill.logged(share: $0, ink: .earned) })
    }

    /// The card's PRs need the run's history: a read of it that fails is a failure, never a card that says none.
    @Test func aHistoryReadThatFailsIsAFailure() throws {
        let storage = FailingStorage(fixture.store)
        storage.failsHistoryRead = true

        guard case .failed = home(storage).program else {
            Issue.record("A failed read showed a card")
            return
        }
    }

    /// A workout of a program this build lacks, in any run, costs the card, never Home and never a card that counts
    /// no PRs (segment 7's plan, rule taken 9).
    @Test func aWorkoutOfAProgramThisBuildLacksCostsTheCelebration() throws {
        try fixture.store.startRun(of: "gone", on: try #require(Day(iso: "2026-07-01")))
        try fixture.store.startWorkout(
            week: 1, sessionID: "gone-session", at: fixture.clock.now.addingTimeInterval(-40 * 86_400), in: .gmt)
        try fixture.store.finishWorkout(at: fixture.clock.now.addingTimeInterval(-40 * 86_400 + 3_600))
        try fixture.store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
        try doAll(ofWeek: 1)

        let run = try run(on: home())
        #expect(run.celebration == nil)
        guard case .upNext = run.today else {
            Issue.record("Home is not Up next: \(run.today)")
            return
        }
    }

    /// While a workout is open the history is not read, so the card waits rather than count no PRs.
    @Test func whileAWorkoutIsOpenThereIsNoCelebration() throws {
        try fixture.store.startWorkout(
            week: 11, sessionID: "upper-strength-heavy-pull", at: fixture.clock.now, in: .gmt)

        #expect(try run(on: home()).celebration == nil)
    }

    /// Every session of week `week` done.
    private func doAll(ofWeek week: Int) throws {
        for session in try Program.sample("pillars").sessionsInOrder {
            try done(week: week, session: session.id)
        }
    }

    /// Starts and finishes session `session` of week `week`, with `sets` logged, an hour later each time so
    /// the history keeps their order.
    private func done(week: Int, session: String, sets: [String: [Int: SetValues]] = [:]) throws {
        let start = fixture.clock.now
        try fixture.store.startWorkout(week: week, sessionID: session, at: start, in: .gmt)
        for (id, values) in sets {
            for (number, set) in values {
                try fixture.store.logSet(exerciseID: id, number: number, values: set, at: start, in: .gmt)
            }
        }
        try fixture.store.finishWorkout(at: start.addingTimeInterval(54 * 60))
        fixture.clock.now = start.addingTimeInterval(3_600)
    }

    private func home(_ storage: (any AppStorage)? = nil) -> HomeModel {
        let today = fixture.today
        let clock = fixture.clock
        return HomeModel(
            programs: ProgramsModel(
                programs: Program.samples,
                storage: storage ?? fixture.store,
                today: { today.day },
                now: { clock.now },
                zone: { .gmt }
            ))
    }

    private func run(on home: HomeModel) throws -> HomeRun {
        guard case .loaded(.active(let run)) = home.program else { throw NoRun(program: "\(home.program)") }
        return run
    }

    private func celebration(on home: HomeModel) throws -> ProgramComplete {
        guard let card = try run(on: home).celebration else { throw NoRun(program: "\(home.program)") }
        return card
    }

    private struct NoRun: Error {
        let program: String
    }
}
