#if DEBUG
    import Core
    import Foundation
    import ScreenModels
    import Store
    import Synchronization
    import Testing
    import Training

    @testable import TestSupport

    /// The device lab's sample history: weeks of Pillars done before today, on the app's own programs, so History,
    /// PRs, the "Last …" lines and Workout complete have something to show in APEX Dev.
    struct SampleHistoryTests {
        /// Thursday 2026-08-20, the day the mocks are drawn on.
        private static let today = Day.fixture("2026-08-20")
        private static let zone = TimeZone(identifier: "America/Chicago") ?? .gmt

        private func history(_ store: Store, today: Day = Self.today) -> SampleHistory {
            SampleHistory(store: store, today: { today }, zone: { Self.zone })
        }

        private var pillars: Program {
            get throws { try #require(Program.builtIn.first { $0.id == "pillars" }) }
        }

        @Test func aRunOfPillarsStartsOnASundayThreeWeeksBeforeTodaysWeek() throws {
            let store = try Store(.inMemory)

            try history(store).fill()

            let run = try #require(try store.currentRun())
            #expect(run.programID == "pillars")
            #expect(run.startedOn == Day.fixture("2026-07-26"))
            #expect(run.week(on: Self.today, of: try pillars) == 4)
            #expect(run.startedOn.weekday == .sunday)
        }

        @Test func everySessionDatedBeforeTodayIsDoneAndTodaysIsNot() throws {
            let store = try Store(.inMemory)

            let summary = try history(store).fill()

            let run = try #require(try store.currentRun())
            let before = run.sessions(of: try pillars).filter { ($0.day ?? Self.today) < Self.today }
            let done = try store.finishedWorkouts()
            #expect(done.count == before.count)
            #expect(done.map(\.day) == before.compactMap(\.day))
            #expect(done.allSatisfy { $0.zone == Self.zone })
            #expect(try store.openWorkout() == nil)
            #expect(summary == SampleSummary(program: "Pillars", workouts: before.count, weeks: 4))
        }

        /// Every planned set is logged, each with a weight where the exercise takes one, and every exercise rated.
        @Test func aWorkoutHoldsEverySetItPlans() throws {
            let store = try Store(.inMemory)
            try history(store).fill()

            let last = try store.lastTimes(of: try pillars.sessions.flatMap(\.exercises).map(\.exercise.id))
            let squat = try #require(last["back-squat"])
            #expect(squat.inOrder.count >= 3)
            #expect(squat.inOrder.allSatisfy { ($0.pounds ?? 0) > 0 && ($0.reps ?? 0) > 0 })
            #expect(squat.rpe != nil)
            let weighted = try pillars.sessions.flatMap(\.exercises).map(\.exercise).filter(\.takesWeight)
            for exercise in weighted {
                guard let time = last[exercise.id] else { continue }
                #expect(time.inOrder.allSatisfy { $0.pounds != nil }, "\(exercise.id) has a set with no weight")
            }
        }

        /// The main lifts climb week on week, as the program's percentages do (weeks 1 to 4), so the latest week
        /// holds PRs, and today's, heavier again, can set more.
        @Test func theMainLiftsGetHeavierSoThereArePRs() throws {
            let store = try Store(.inMemory)
            try history(store).fill()

            let squat = try #require(try store.liftHistories(of: ["back-squat"])["back-squat"])
            let last = try #require(try store.lastTimes(of: ["back-squat"])["back-squat"]?.inOrder.first)
            #expect(squat.heaviest.values.max() == last.pounds)
            #expect(try store.estimatedMaxes()["back-squat"] == 368)
        }

        @Test func fillingAgainReplacesWhatWasThere() throws {
            let store = try Store(.inMemory)
            try store.startRun(of: "functional-athlete", on: Self.today.adding(days: -2))

            try history(store).fill()
            let first = try store.finishedWorkouts()
            try history(store).fill()

            #expect(try store.currentRun()?.programID == "pillars")
            // The same workouts, written again: new rows, so new ids.
            let again = try store.finishedWorkouts()
            #expect(again.map(\.sessionID) == first.map(\.sessionID))
            #expect(again.map(\.startedAt) == first.map(\.startedAt))
            #expect(again.map(\.finishedAt) == first.map(\.finishedAt))
            #expect(Set(again.map(\.id)).isDisjoint(with: first.map(\.id)))
        }

        /// A fill that fails part way leaves nothing behind it: no half history, and no workout left open weeks
        /// ago. Here the program has two sessions of one name in its week, and a session of a week is done once.
        @Test func aFillThatFailsLeavesNothing() throws {
            let store = try Store(.inMemory)
            let pillars = try pillars
            let monday = try #require(pillars.sessions.first { $0.weekday == .monday })
            let twice = Program(
                id: pillars.id,
                name: pillars.name,
                goal: pillars.goal,
                level: pillars.level,
                line: pillars.line,
                blocks: pillars.blocks,
                weekStart: pillars.weekStart,
                sessions: pillars.sessions + [Program.Session(monday.name, on: .saturday, slots: monday.slots)],
                mainLifts: pillars.mainLifts
            )
            let history = SampleHistory(store: store, program: twice, today: { Self.today }, zone: { Self.zone })

            #expect(throws: (any Error).self) { try history.fill() }

            #expect(try store.currentRun() == nil)
            #expect(try store.openWorkout() == nil)
            #expect(try store.estimatedMaxes() == [:])
        }

        /// On the week's first day, the three weeks before are done and nothing of today's.
        @Test func onASundayTheThreeWeeksBeforeAreDone() throws {
            let store = try Store(.inMemory)
            let sunday = Day.fixture("2026-08-16")

            let summary = try history(store, today: sunday).fill()

            let run = try #require(try store.currentRun())
            #expect(run.week(on: sunday, of: try pillars) == 4)
            #expect(summary.weeks == 3)
            #expect(try store.finishedWorkouts().allSatisfy { $0.day < sunday })
        }

        @Test func emptyingLeavesNothing() throws {
            let store = try Store(.inMemory)
            try history(store).fill()

            try history(store).empty()

            #expect(try store.currentRun() == nil)
            #expect(try store.lastEndedRun() == nil)
            #expect(try store.estimatedMaxes() == [:])
            #expect(try store.lastTimes(of: ["back-squat"]) == [:])
        }

        /// The screens read once, at the end: a workout dated weeks ago never reaches the lock screen.
        @Test func fillingRingsTheBellOnce() throws {
            let bell = StorageBell()
            let rings = SampleRings()
            bell.listen { rings.add() }

            try history(Store(.inMemory, bell: bell)).fill()

            #expect(rings.count == 1)
        }
    }

    /// How many times a bell rang.
    private nonisolated final class SampleRings: Sendable {
        private let rung = Mutex(0)

        var count: Int { rung.withLock { $0 } }

        func add() { rung.withLock { $0 += 1 } }
    }
#endif
