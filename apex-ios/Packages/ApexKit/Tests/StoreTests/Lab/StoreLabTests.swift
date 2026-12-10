#if DEBUG
    import Core
    import Foundation
    import GRDB
    import Synchronization
    import Testing
    import Training

    @testable import Store

    /// What the device lab's sample history needs of the database, in a Debug build: emptying it, and many writes
    /// that tell the screens once.
    struct StoreLabTests {
        private static let started = Date(timeIntervalSince1970: 1_787_234_400)  // 2026-08-20T14:00:00Z

        /// A store with a row in every table that holds user data.
        private func filled(_ store: Store) throws -> Store {
            try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
            try store.chooseWeekStart(.monday, on: try #require(Day(iso: "2026-08-17")))
            try store.pauseRun(on: try #require(Day(iso: "2026-08-18")))
            try store.resumeRun(on: try #require(Day(iso: "2026-08-19")))
            try store.setEstimatedMax(300, for: "back-squat")
            try store.setWeightUnit(.kilograms)
            try store.saveRun(LoggedRun(day: try #require(Day(iso: "2026-08-18")), meters: 5_000, seconds: 1_500))
            try store.add(ExerciseFields(name: "Pec Deck", muscles: [.chest]))
            try store.archive("back-squat", on: try #require(Day(iso: "2026-08-19")))
            try store.edit("back-squat", to: ExerciseFields(name: "High-Bar Squat", muscles: [.quads]))
            try store.addLink(to: "back-squat", address: "https://youtu.be/a", title: "YouTube video")
            try store.seeLinkHint()
            try store.saveHealthDays([HealthDay(day: try #require(Day(iso: "2026-08-19")), recovery: 64)], from: .whoop)
            try store.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: .gmt)
            try store.logSet(
                exerciseID: "row", number: 1, values: SetValues(pounds: 60, reps: 8), at: Self.started, in: .gmt)
            try store.rate(exerciseID: "row", rpe: 8)
            try store.skip(["hammer-curl"], because: .itHurt)
            try store.reorder(["hammer-curl", "row"])
            try store.addToWorkout("lat-pulldown", plan: WorkoutChange.Plan(last: nil), order: nil)
            try store.answer(
                exerciseID: "row", ProgressionAnswer(Progression(direction: .stepUp, pounds: 65), taken: true))
            try store.tick(ProtocolTick(.warmUp, "Dynamic Warm-Up"), at: Self.started, in: .gmt)
            try store.startTimer(
                exerciseID: "plank", number: 1, values: SetValues(seconds: 30), at: Self.started, in: .gmt)
            // A note is written only to a finished workout (Edit session), which would end the timer above: this
            // one goes in as SQL, on the workout in progress, and so does a pain answer.
            try store.queue.write { database in
                try database.execute(
                    sql: """
                        INSERT INTO workout_note (id, workout_id, text, created_at, updated_at)
                        SELECT ?, id, 'Gym was busy.', created_at, created_at FROM workout
                        """,
                    arguments: [Stored.id(UUID())])
                try database.execute(
                    sql: """
                        INSERT INTO workout_pain (id, workout_id, pain, rated_at, rated_zone, created_at, updated_at)
                        SELECT ?, id, 3, created_at, 'GMT', created_at, created_at FROM workout
                        """,
                    arguments: [Stored.id(UUID())])
            }
            return store
        }

        /// Every table but the migrations' own, with its count of rows.
        private func counts(_ store: Store) throws -> [String: Int] {
            try store.queue.read { database in
                let tables = try String.fetchAll(
                    database,
                    sql: """
                        SELECT name FROM sqlite_master
                        WHERE type = 'table' AND name NOT LIKE 'sqlite_%' AND name NOT LIKE 'grdb_%'
                        """)
                return try Dictionary(
                    uniqueKeysWithValues: tables.map { table in
                        (
                            table,
                            try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM \(table.quotedDatabaseIdentifier)")
                                ?? 0
                        )
                    })
            }
        }

        @Test func theFixtureFillsEveryTable() throws {
            let counts = try counts(filled(Store(.inMemory)))

            #expect(!counts.isEmpty)
            #expect(counts.filter { $0.value == 0 }.keys.sorted() == [])
        }

        @Test func emptyingRemovesEveryRowAndKeepsTheSchema() throws {
            let store = try filled(Store(.inMemory))

            try store.eraseEverything()

            #expect(try counts(store).filter { $0.value > 0 }.keys.sorted() == [])
            #expect(try store.currentRun() == nil)
            #expect(try store.estimatedMaxes() == [:])
            // The schema is as it was: a run starts again.
            try store.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
            #expect(try store.currentRun()?.programID == "pillars")
        }

        @Test func emptyingRingsTheBellOnce() throws {
            let (store, rings) = try ringing()

            try store.eraseEverything()

            #expect(rings.count == 1)
        }

        @Test func writesMadeQuietlyRingTheBellOnceAtTheEnd() throws {
            let (store, rings) = try ringing()

            let before = rings.count
            try store.quietly { quiet in
                _ = try filled(quiet)
                #expect(rings.count == before)
            }

            #expect(rings.count == before + 1)
            // The row logged, and the plank's numbers, kept by ▶ with its timer.
            #expect(try store.openWorkout()?.sets.count == 2)
        }

        /// A batch that fails part way rings too: what it wrote before is in the database, and is shown.
        @Test func aQuietBatchThatFailsStillRings() throws {
            let (store, rings) = try ringing()

            #expect(throws: (any Error).self) {
                try store.quietly { quiet in
                    try quiet.startRun(of: "pillars", on: try #require(Day(iso: "2026-08-16")))
                    try quiet.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: .gmt)
                    try quiet.startWorkout(week: 1, sessionID: "upper", at: Self.started, in: .gmt)
                }
            }

            #expect(rings.count == 1)
        }

        private func ringing() throws -> (Store, LabRings) {
            let bell = StorageBell()
            let rings = LabRings()
            bell.listen { rings.add() }
            return (try Store(.inMemory, bell: bell), rings)
        }
    }

    /// How many times a bell rang.
    private final class LabRings: Sendable {
        private let rung = Mutex(0)

        var count: Int { rung.withLock { $0 } }

        func add() { rung.withLock { $0 += 1 } }
    }
#endif
