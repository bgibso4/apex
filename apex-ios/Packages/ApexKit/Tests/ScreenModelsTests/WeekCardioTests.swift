import Core
import Foundation
import ScreenModels
import Store
import Testing
import Training

/// The run dot on Home's This week and the Workout tab's strip (Ben, 2026-12-04: the day circle's round 2, the run
/// dot under every circle, as Calendar's): a day is dotted when a run was logged that date, whatever its circle,
/// in both of the strips' meanings. Pillars from Sunday, Aug 2 2026 (Saturday rest); today Saturday, Aug 22, so the
/// week is Aug 16 to 22.
struct WeekCardioTests {
    private struct Unexpected: Error {}

    private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt
    private static let power = "athletic-power-conditioning"
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try Self.day("2026-08-02"))
    }

    private static func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }

    private func done(_ session: String, week: Int, on iso: String) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = Self.zone
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        let start = try #require(
            calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 7)))
        try store.startWorkout(week: week, sessionID: session, at: start, in: Self.zone)
        try store.finishWorkout(at: start.addingTimeInterval(3_600))
    }

    private func ran(on iso: String) throws {
        try store.saveRun(
            LoggedRun(day: try Self.day(iso), meters: Measures.meters(3.1, in: .miles), seconds: 28 * 60))
    }

    private func app(storage: (any AppStorage)? = nil, today iso: String = "2026-08-22") throws -> AppModel {
        let today = try Self.day(iso)
        let programs = ProgramsModel(programs: Program.builtIn, storage: storage ?? store, today: { today })
        return AppModel(home: HomeModel(programs: programs))
    }

    private func homeWeek(of app: AppModel) throws -> [WeekStripDay] {
        switch app.home.program {
        case .loaded(.active(let run)): run.week
        case .loaded(.ended(let ended)): ended.week
        default: throw Unexpected()
        }
    }

    private func strip(of app: AppModel) throws -> [WeekStripDay] {
        guard case .loaded(let content) = app.workout.content, case .week(let week) = content.body else {
            throw Unexpected()
        }
        return week.strip
    }

    private func dotted(_ week: [WeekStripDay]) -> [String] {
        week.filter(\.hasCardio).map(\.day.iso)
    }

    @Test func homesWeekDotsEachDayWithARunWhateverItsCircle() throws {
        try done(Self.power, week: 3, on: "2026-08-16")
        try ran(on: "2026-08-16")
        try ran(on: "2026-08-19")
        try ran(on: "2026-08-22")
        let week = try homeWeek(of: app())

        #expect(dotted(week) == ["2026-08-16", "2026-08-19", "2026-08-22"])
        #expect(week[0].mark == .done)
        #expect(week[6].mark == .today)
    }

    /// The strip's circles are sessions, done whatever day, but the dot is the date's.
    @Test func theWorkoutStripDotsTheSameDays() throws {
        try done(Self.power, week: 3, on: "2026-08-16")
        try ran(on: "2026-08-16")
        try ran(on: "2026-08-19")
        try ran(on: "2026-08-22")

        #expect(try dotted(strip(of: app())) == ["2026-08-16", "2026-08-19", "2026-08-22"])
    }

    @Test func aRunOutsideTheWeekDotsNothing() throws {
        try ran(on: "2026-08-15")
        let app = try app()

        #expect(try dotted(homeWeek(of: app)).isEmpty)
        #expect(try dotted(strip(of: app)).isEmpty)
    }

    /// The Run tab's write rings the storage's bell, which refreshes the app: the dot follows with no wiring of its own.
    @Test func aRunLoggedLaterIsDottedAfterTheRefresh() throws {
        let app = try app()
        try ran(on: "2026-08-21")
        app.refresh()

        #expect(try dotted(homeWeek(of: app)) == ["2026-08-21"])
        #expect(try dotted(strip(of: app)) == ["2026-08-21"])
    }

    /// The dots are context: a failed read of the runs leaves the strip drawn with none, and is logged. Home is
    /// already that read's failure through its check-in (`HomeModel.program`).
    @Test func aFailedRunReadLeavesTheStripWithoutDots() throws {
        try ran(on: "2026-08-19")
        let storage = FailingStorage(store)
        storage.failsRunsRead = true
        let app = try app(storage: storage)

        #expect(try dotted(strip(of: app)).isEmpty)
        #expect(try strip(of: app).count == 7)
        guard case .failed = app.home.program else { throw Unexpected() }
    }

    @Test func theEndedRunsWeekDotsItsRuns() throws {
        try ran(on: "2026-08-18")
        try store.endRun(on: try Self.day("2026-08-20"))

        #expect(try dotted(homeWeek(of: app())) == ["2026-08-18"])
    }
}
