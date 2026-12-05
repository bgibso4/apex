import Core
import Foundation
import ScreenModels
import Store
import Training

/// A workout without a program where it is read back (plan 2026-12-04-workout-without-a-program, PR C; the pictures
/// Ben chose from, docs/decisions/2026-12-04-workout-without-a-program/img/): the mocks' day, Thu Oct 22, after
/// Pillars finished on Sun Oct 18. The History sample's two programs done through that day, then the mocks' hotel
/// workout (`hotelWorkout`): Bench Press, Landmine Press and Lat Pulldown, 10 sets, one PR, 6:12 to 7:35 pm.
extension DesignedState {
    var isWithoutProgramRead: Bool {
        [
            .historyWithoutProgram, .sessionWithoutProgram, .liveWithoutProgramComplete, .calendarWithoutProgram,
            .exerciseWithoutProgram,
        ].contains(self)
    }

    /// Mock 5, History; mock 6, its Session detail with the mock's note and That day's run; Workout complete as
    /// Finish lands on it; Calendar the day after, that day picked, so its card is headed as a past day's; Bench
    /// Press's Sessions page, from Session detail.
    @MainActor func withoutProgramRead() -> AppModel {
        let start = Self.hotelStart
        let isComplete = self == .liveWithoutProgramComplete
        let programs = ProgramsModel.samples(
            programs: Program.samplesForHistory,
            today: self == .calendarWithoutProgram ? Self.hotelDay.adding(days: 1) : Self.hotelDay,
            now: start.addingTimeInterval(83 * 60)
        ) { store in
            try HistoryFixture.write(into: store, programs: Program.samplesForHistory, through: .fixture("2026-10-18"))
            if self == .sessionWithoutProgram {
                // Mock 6's That day: a run of 3.1 mi in 28 min.
                try store.saveRun(
                    LoggedRun(day: Self.hotelDay, meters: Measures.meters(3.1, in: .miles), seconds: 28 * 60))
            }
            try Self.hotelWorkout(in: store, at: start, finished: !isComplete)
        }
        let home = HomeModel(programs: programs, recovery: SampleRecovery())
        let app = AppModel(home: home)
        switch self {
        case .liveWithoutProgramComplete:
            guard let live = app.workout.live else { fatalError("The fixture workout did not open") }
            live.confirmFinish()
        case .calendarWithoutProgram:
            home.openCalendar()
            if case .calendar(let calendar) = home.path.last { calendar.pick(Self.hotelDay) }
        case .historyWithoutProgram:
            home.openHistory()
        default:
            openHotelSession(on: home)
        }
        return app
    }

    /// The hotel workout's Session detail, from its History row, with the mock's note; for Exercise detail, its
    /// Bench Press card tapped, then the Sessions card's Show all.
    @MainActor private func openHotelSession(on home: HomeModel) {
        home.openHistory()
        guard case .history(let history) = home.path.last, case .groups(let groups) = history.content,
            let row = groups.first?.cards.first?.rows.first
        else { fatalError("The fixture workout is not in History") }
        history.open(row)
        guard case .sessionDetail(let detail) = home.path.last else { fatalError("Session detail did not open") }
        detail.startEditing()
        detail.draft?.notes[nil] = "Hotel gym. A landmine, a cable stack and a bench."
        detail.save()
        guard detail.draft == nil, detail.failure == nil else { fatalError("The fixture's note was not saved") }
        guard self == .exerciseWithoutProgram else { return }
        guard case .loaded(let page?) = detail.page,
            let bench = page.exercises.first(where: { $0.exercise.id == "bench-press" })
        else { fatalError("The fixture workout has no Bench Press") }
        detail.open(bench)
        guard case .exercise(let exercise, nil) = home.path.last else { fatalError("Exercise detail did not open") }
        exercise.showAllSessions()
    }

    /// Thursday Oct 22, the mocks' day.
    private static let hotelDay = Day.fixture("2026-10-22")
    /// 6:12 pm that day (GMT), mock 6's start.
    private static let hotelStart = Date(timeIntervalSince1970: 1_792_692_720)  // 2026-10-22T18:12:00Z

    /// Mock 6's workout: Bench Press 4 × 5 at 135 (a PR over the History sample's 105) rated 9, Landmine Press (never
    /// done) 3 × 8 at 45 rated 7, Lat Pulldown 3 × 10 at 70 (under the sample's, so no PR) rated 8: Avg RPE 8.0.
    /// Finished 1 h 23 m in, unless it is left open for Finish.
    private static func hotelWorkout(in store: Store, at start: Date, finished: Bool) throws {
        try store.startWorkoutWithoutProgram(at: start, in: .gmt)
        let landmine = try store.add(ExerciseFields(name: "Landmine Press"))
        let lifts = [
            Lift(id: "bench-press", sets: 4, values: SetValues(pounds: 135, reps: 5), rpe: 9),
            Lift(id: landmine, sets: 3, values: SetValues(pounds: 45, reps: 8), rpe: 7),
            Lift(id: "lat-pulldown", sets: 3, values: SetValues(pounds: 70, reps: 10), rpe: 8),
        ]
        var moment = start
        for (index, lift) in lifts.enumerated() {
            // Written in one millisecond, the adds would tie on their time and fall in a random order: the order is
            // given, as `addToWorkout`'s Do it next writes it.
            try store.addToWorkout(
                lift.id,
                plan: .init(sets: lift.sets, kind: .reps, amount: lift.values.reps ?? 0),
                order: lifts.prefix(index + 1).map(\.id))
            for number in 1...lift.sets {
                moment.addTimeInterval(150)
                try store.logSet(exerciseID: lift.id, number: number, values: lift.values, at: moment, in: .gmt)
            }
            try store.rate(exerciseID: lift.id, rpe: lift.rpe)
        }
        try store.skipRest()
        if finished { try store.finishWorkout(at: start.addingTimeInterval(83 * 60)) }
    }

    /// An exercise of the hotel workout: its sets, all alike, and its RPE.
    private struct Lift {
        let id: Exercise.ID
        let sets: Int
        let values: SetValues
        let rpe: Int
    }
}
