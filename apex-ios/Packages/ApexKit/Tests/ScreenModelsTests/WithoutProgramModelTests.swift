import Core
import Foundation
import ScreenModels
import Store
import Testing
import Training

/// A workout without a program, wherever it is read (plan 2026-12-04-workout-without-a-program, PR A): nothing in the
/// app starts one yet, so each test starts it through the store, beside the Workout demo's Pillars on Thursday
/// 2026-08-20 at 2:00 pm (GMT). Titled "Workout", said "Without a program", its sets counted against no plan.
@MainActor struct WithoutProgramModelTests {
    private struct Unexpected: Error {}

    private let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
    }

    private var start: Date { fixture.clock.now }

    /// Pillars on, then a workout without a program begun at 2:00 pm, with Back Squat added: three sets planned, two
    /// of them logged at 225 × 5.
    private func begun() throws -> AppModel {
        let app = try fixture.app()
        try fixture.store.startWorkoutWithoutProgram(at: start, in: .gmt)
        try fixture.store.addToWorkout(
            "back-squat", plan: WorkoutChange.Plan(sets: 3, kind: .reps, amount: 5), order: nil)
        for number in 1...2 {
            let values = SetValues(pounds: 225, reps: 5)
            let moment = start.addingTimeInterval(Double(number) * 300)
            try fixture.store.logSet(exerciseID: "back-squat", number: number, values: values, at: moment, in: .gmt)
        }
        return app
    }

    /// `begun()`, finished at 2:30 pm through the live workout.
    private func finished() throws -> (AppModel, UUID) {
        let app = try begun()
        let id = try #require(try fixture.store.openWorkout()?.id)
        fixture.clock.now = start.addingTimeInterval(1_800)
        try #require(app.workout.live).confirmFinish()
        return (app, id)
    }

    @Test func theLiveWorkoutIsTitledWorkoutAndSaysWithoutAProgram() throws {
        let live = try #require(try begun().workout.live)

        #expect(live.program == nil)
        #expect(live.session.name == "Workout")
        #expect(live.eyebrow == "Without a program")
        #expect(live.workout.exercises.map(\.exercise.id) == ["back-squat"])
    }

    @Test func homeResumesItWhileARunIsOn() throws {
        let app = try begun()
        guard case .loaded(.active(let home)) = app.home.program, case .resume(let card) = home.today else {
            throw Unexpected()
        }

        #expect(card.title == "Workout")
        #expect(card.progress == "Exercise 1 of 1 · Back Squat")
    }

    /// Without a program every exercise is an add, so Added would list the whole workout: it is left out, as the
    /// cards' Added tag is (docs/decisions/2026-12-04-workout-without-a-program, "No Added tag on its cards").
    @Test func workoutCompleteCountsItsSetsAgainstNoPlan() throws {
        let (app, _) = try finished()
        let complete = try #require(app.workout.complete)

        #expect(complete.eyebrow == "Without a program")
        #expect(complete.title == "Workout")
        #expect(complete.stats.first { $0.label == "Sets" } == SummaryStat([.number("2")], label: "Sets"))
        #expect(complete.added.isEmpty)
    }

    @Test func sessionDetailReadsItWithNoRun() throws {
        let (_, id) = try finished()

        let page = try LiveFixture.page(of: fixture.sessionDetail(id))

        #expect(page.heading.eyebrow == "Without a program")
        #expect(page.heading.title == "Workout")
        #expect(page.heading.stats.first { $0.label == "Sets" } == SummaryStat([.number("2")], label: "Sets"))
        #expect(page.exercises.count == 1)
        // Mock 6: no plan, so no Target line, and no set is short of one.
        #expect(page.exercises.first?.target == nil)
        #expect(page.exercises.first?.rows.allSatisfy { !$0.isShort } == true)
    }

    /// History: a group of its own, after the run's, titled "Without a program"; its row "Workout", "1 exercise · 2
    /// sets": with every workout titled the same, the row says how many exercises it held (mock 5).
    @Test func historyGroupsItApart() throws {
        let (app, _) = try finished()

        guard case .groups(let groups) = app.home.programs.history().content else { throw Unexpected() }

        let group = try #require(groups.first)
        #expect(group.title == "Without a program")
        #expect(group.count == "1 session")
        let row = try #require(group.cards.first?.rows.first)
        #expect(row.title == "Workout")
        #expect(row.sets == "1 exercise · 2 sets")
    }

    /// Done in the middle of a run, it splits the run's group in two: each its own id, each counting the run's every
    /// workout.
    @Test func historySplitsARunAroundIt() throws {
        let app = try fixture.app()
        let store = fixture.store
        let session = "upper-strength-heavy-pull"
        try store.startWorkout(week: 2, sessionID: session, at: start.addingTimeInterval(-7 * 86_400), in: .gmt)
        try store.finishWorkout(at: start.addingTimeInterval(-7 * 86_400 + 3_600))
        try store.startWorkoutWithoutProgram(at: start, in: .gmt)
        try store.finishWorkout(at: start.addingTimeInterval(1_800))
        try store.startWorkout(week: 3, sessionID: session, at: start.addingTimeInterval(7_200), in: .gmt)
        try store.finishWorkout(at: start.addingTimeInterval(10_800))

        guard case .groups(let groups) = app.home.programs.history().content else { throw Unexpected() }

        #expect(groups.map(\.title) == ["Pillars · Aug 3", "Without a program", "Pillars · Aug 3"])
        #expect(groups.map(\.count) == ["2 sessions", "1 session", "2 sessions"])
        #expect(Set(groups.map(\.id)).count == 3)
    }

    /// Picking a program in History's filter leaves it out: it is of none.
    @Test func historysProgramFilterLeavesItOut() throws {
        let (app, _) = try finished()
        let history = app.home.programs.history()

        history.toggle("pillars", in: .program)

        guard case .groups(let groups) = history.content else { return }
        #expect(!groups.contains { $0.title == "Without a program" })
    }

    /// Read the day after: today's card says "Today", whatever was done.
    @Test func calendarsDayCardSaysWithoutAProgram() throws {
        _ = try finished()
        let next = try #require(Day(iso: "2026-08-21"))
        let calendar = ProgramsModel(programs: Program.samples, storage: fixture.store, today: { next })
            .calendar(recovery: nil)

        calendar.pick(try #require(Day(iso: "2026-08-20")))

        let card = try #require(calendar.cards.first)
        #expect(calendar.cards.count == 1)
        #expect(card.eyebrow == "Thu, Aug 20 · Without a program")
        #expect(card.title == "Workout")
        #expect(card.line == "30 min · 1 exercise · 2 sets")
    }
}
