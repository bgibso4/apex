import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Home's Resume card while a workout is open (Home Explorations 10a, its bar 11a ii, its button 20c). The run is
/// the demo's Pillars, started on 2026-08-03; the workout is Thursday 2026-08-20's Upper Strength · Heavy Pull,
/// started at 14:00 in GMT.
struct ResumeCardTests {
    private let store: Store
    private let clock = Today("2026-08-20")
    private let started = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z
    private static let session = "upper-strength-heavy-pull"

    init() throws {
        store = try Store(.inMemory)
        try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-03")))
    }

    @Test func itSaysWhenItStartedWhatItIsAndWhereHeIs() throws {
        try store.startWorkout(week: 3, sessionID: Self.session, at: started, in: .gmt)
        try logEverySet(of: ["weighted-pull-up", "barbell-row"])

        let card = try resume(on: home())

        #expect(card.eyebrow == "In progress · started 2:00")
        #expect(card.title == "Upper Strength · Heavy Pull")
        #expect(card.progress == "Exercise 3 of 6 · Overhead Press")
        #expect(card.primary == "Resume Workout")
        #expect(card.segments == [.done, .done, .current, .ahead, .ahead, .ahead])
    }

    /// The elapsed time is the live workout's clock, from the workout's start (`LiveWorkoutModel.clock`).
    @Test func theLineTicksFromTheStart() throws {
        try store.startWorkout(week: 3, sessionID: Self.session, at: started, in: .gmt)

        let card = try resume(on: home())

        #expect(card.line(at: started.addingTimeInterval(19 * 60 + 24)) == "Exercise 1 of 6 · Weighted Pull-up · 19:24")
        #expect(card.line(at: started.addingTimeInterval(3852)) == "Exercise 1 of 6 · Weighted Pull-up · 1:04:12")
    }

    /// An exercise with a set logged and a set left is the current one: done is every set logged.
    @Test func anExerciseHalfDoneIsTheCurrentOne() throws {
        try store.startWorkout(week: 3, sessionID: Self.session, at: started, in: .gmt)
        try store.logSet(
            exerciseID: "weighted-pull-up", number: 1, values: SetValues(pounds: 25, reps: 5), at: started, in: .gmt)

        let card = try resume(on: home())

        #expect(card.progress == "Exercise 1 of 6 · Weighted Pull-up")
        #expect(card.segments.first == .current)
    }

    /// In a superset the current one is the member the live workout opens: the one with fewest sets logged.
    @Test func inASupersetItIsTheMemberThatOpens() throws {
        try store.startWorkout(week: 3, sessionID: Self.session, at: started, in: .gmt)
        try logEverySet(of: ["weighted-pull-up", "barbell-row", "overhead-press"])
        try store.logSet(
            exerciseID: "plyo-push-up", number: 1, values: SetValues(reps: 8), at: started, in: .gmt)

        let card = try resume(on: home())

        #expect(card.progress == "Exercise 5 of 6 · Copenhagen Plank")
        #expect(card.segments == [.done, .done, .done, .ahead, .current, .ahead])
    }

    /// A segment is grey because its exercise is done, wherever it is: done out of order is done.
    @Test func anExerciseDoneOutOfOrderIsDone() throws {
        try store.startWorkout(week: 3, sessionID: Self.session, at: started, in: .gmt)
        try logEverySet(of: ["hammer-curl"])

        let card = try resume(on: home())

        #expect(card.segments == [.current, .ahead, .ahead, .ahead, .ahead, .done])
    }

    @Test func everySetLoggedSaysSo() throws {
        try store.startWorkout(week: 3, sessionID: Self.session, at: started, in: .gmt)
        try logEverySet(of: Self.exercises)

        let card = try resume(on: home())

        #expect(card.progress == "All 6 exercises logged")
        #expect(card.segments == Array(repeating: .done, count: 6))
    }

    /// Rule taken 1: Resume wins over the day's own session when the workout open is another day's.
    @Test func itWinsOverTheDaysOwnSession() throws {
        clock.iso = "2026-08-21"
        try store.startWorkout(week: 3, sessionID: Self.session, at: started, in: .gmt)

        let card = try resume(on: home())

        #expect(card.title == "Upper Strength · Heavy Pull")
    }

    /// Rule taken 1: Resume wins Today's place whatever the run otherwise says.
    @Test func itWinsOverAPausedRunAndARestDay() throws {
        clock.iso = "2026-08-19"
        let model = home()
        guard case .rest = try today(on: model) else {
            Issue.record("2026-08-19 is not a rest day: \(model.program)")
            return
        }
        try store.startWorkout(week: 3, sessionID: Self.session, at: started, in: .gmt)
        model.refresh()
        #expect(model.topCard == .resume("pillars"))
        _ = try resume(on: model)

        try store.pauseRun(on: try #require(Day(iso: "2026-08-19")))
        model.refresh()
        _ = try resume(on: model)
    }

    /// Rule taken 2: Resume Workout opens the Workout tab, where the live workout is.
    @Test func resumeWorkoutOpensTheWorkoutTab() throws {
        try store.startWorkout(week: 3, sessionID: Self.session, at: started, in: .gmt)
        let app = AppModel(home: home())
        app.selectedTab = .home

        app.home.secondary(of: try today(on: app.home))
        #expect(app.selectedTab == .home)

        app.home.primary(of: try today(on: app.home))

        #expect(app.selectedTab == .workout)
    }

    private static let exercises = [
        "weighted-pull-up", "barbell-row", "overhead-press", "plyo-push-up", "copenhagen-plank", "hammer-curl",
    ]

    /// Logs every set of `exercises` in the open workout, as many as week 3 plans.
    private func logEverySet(of exercises: [String]) throws {
        let program = try #require(Program.samples.first { $0.id == "pillars" })
        let session = try #require(program.sessions.first { $0.id == Self.session })
        let record = try #require(try store.openWorkout())
        let live = LiveWorkout(program: program, session: session, record: record, maxes: [:])
        for id in exercises {
            let entry = try #require(live.exercises.first { $0.exercise.id == id })
            for row in entry.rows {
                let values = SetValues(pounds: 25, reps: 8, seconds: 30)
                try store.logSet(exerciseID: id, number: row.number, values: values, at: started, in: .gmt)
            }
        }
    }

    private func home() -> HomeModel {
        let clock = clock
        return HomeModel(programs: ProgramsModel(programs: Program.samples, storage: store) { clock.day })
    }

    private func today(on model: HomeModel) throws -> TodayCard {
        guard case .loaded(.active(let home)) = model.program else {
            Issue.record("Home does not show an active program: \(model.program)")
            throw NoCard()
        }
        return home.today
    }

    private func resume(on model: HomeModel) throws -> ResumeCard {
        guard case .resume(let card) = try today(on: model) else {
            Issue.record("Home does not show the Resume card: \(model.program)")
            throw NoCard()
        }
        return card
    }

    private struct NoCard: Error {}
}
