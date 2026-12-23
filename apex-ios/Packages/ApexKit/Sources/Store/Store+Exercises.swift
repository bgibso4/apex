import Core
import Foundation
import GRDB
import Training

/// The tables `exercise`, `exercise_muscle` and `exercise_archive` (migration `v14`), `exercise_edit` and
/// `exercise_edit_muscle` (`v16`), the four rebuilt with how a set is counted and its weight (`v29`): the exercises Ben added, the built-in ones he edited, and the ones he archived,
/// built-in or added (`ExercisesStorage`). An exercise's links are `Store+ExerciseLinks.swift`.
extension Store: ExercisesStorage {
    public func exercises() throws -> StoredExercises {
        try queue.read { database in
            let added = try Self.addedExercises(in: database)
            var archived: [Exercise.ID: Day] = [:]
            for row in try Row.fetchAll(database, sql: "SELECT exercise_id, archived_on FROM exercise_archive") {
                archived[row["exercise_id"]] = try Self.day(row["archived_on"])
            }
            var editedMuscles: [String: Set<Muscle>] = [:]
            for row in try Row.fetchAll(database, sql: "SELECT exercise_id, muscle FROM exercise_edit_muscle") {
                editedMuscles[row["exercise_id"], default: []].insert(try Self.muscle(row["muscle"]))
            }
            var edited: [Exercise.ID: ExerciseFields] = [:]
            for row in try Row.fetchAll(
                database,
                sql: """
                    SELECT exercise_id, name, equipment, counted_by, weight, lift_type, progression_step, note
                    FROM exercise_edit
                    """)
            {
                let id: String = row["exercise_id"]
                edited[id] = ExerciseFields(
                    name: row["name"],
                    muscles: editedMuscles[id] ?? [],
                    equipment: try (row["equipment"] as String?).map(Self.equipment),
                    liftType: try Self.liftType(row["lift_type"]),
                    progressionStep: row["progression_step"],
                    note: row["note"],
                    countedBy: try (row["counted_by"] as String?).map(Self.countedBy),
                    weight: try (row["weight"] as String?).map(Self.weight)
                )
            }
            return StoredExercises(added: added, archived: archived, edited: edited)
        }
    }

    /// The exercises Ben added that `condition` picks (all of them by default), with their muscles, by name then
    /// id: All exercises' list, and a workout's changes (`Store+WorkoutChanges.swift`).
    static func addedExercises(
        in database: Database, where condition: String = "1", arguments: StatementArguments = []
    ) throws -> [Exercise] {
        var muscles: [String: Set<Muscle>] = [:]
        for row in try Row.fetchAll(
            database,
            sql: """
                SELECT exercise_id, muscle FROM exercise_muscle
                WHERE exercise_id IN (SELECT id FROM exercise WHERE \(condition))
                """,
            arguments: arguments)
        {
            muscles[row["exercise_id"], default: []].insert(try muscle(row["muscle"]))
        }
        return try Row.fetchAll(
            database,
            sql: """
                SELECT id, name, equipment, counted_by, weight, lift_type, progression_step, note FROM exercise
                WHERE \(condition)
                ORDER BY name COLLATE NOCASE, id
                """,
            arguments: arguments
        ).map { row in
            let id: String = row["id"]
            return Exercise(
                id: id,
                name: row["name"],
                countedBy: try countedBy(row["counted_by"]),
                weight: try weight(row["weight"]),
                trains: muscles[id] ?? [],
                equipment: try (row["equipment"] as String?).map(Self.equipment),
                liftType: try liftType(row["lift_type"]),
                progressionStep: row["progression_step"],
                note: row["note"]
            )
        }
    }

    @discardableResult
    public func add(_ exercise: ExerciseFields) throws -> Exercise.ID {
        let id = Stored.id(UUID())
        let changed = Stored.instant(now())
        try write { try Self.insert(exercise, id: id, changed: changed, in: $0) }
        return id
    }

    /// An added exercise and its muscles: what New exercise and the old records import write.
    static func insert(_ exercise: ExerciseFields, id: Exercise.ID, changed: String, in database: Database) throws {
        try database.execute(
            sql: """
                INSERT INTO exercise (id, name, equipment, counted_by, weight, lift_type, progression_step, note,
                    created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
            arguments: [
                id, exercise.name.trimmingCharacters(in: .whitespacesAndNewlines), exercise.equipment.map(stored),
                stored(exercise.addedCountedBy), stored(exercise.addedWeight), exercise.liftType.rawValue,
                exercise.progressionStep, note(exercise), changed, changed,
            ])
        for muscle in exercise.muscles {
            try database.execute(
                sql: "INSERT INTO exercise_muscle (exercise_id, muscle) VALUES (?, ?)",
                arguments: [id, stored(muscle)])
        }
    }

    public func edit(_ id: Exercise.ID, to fields: ExerciseFields) throws {
        let changed = Stored.instant(now())
        let name = fields.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let equipment = fields.equipment.map(Self.stored)
        try write { database in
            // One Ben added has no library behind it, so its row always says how it is counted and weighed.
            try database.execute(
                sql: """
                    UPDATE exercise SET name = ?, equipment = ?, counted_by = ?, weight = ?, lift_type = ?,
                        progression_step = ?, note = ?, updated_at = MAX(?, created_at)
                    WHERE id = ?
                    """,
                arguments: [
                    name, equipment, Self.stored(fields.addedCountedBy), Self.stored(fields.addedWeight),
                    fields.liftType.rawValue, fields.progressionStep, Self.note(fields), changed, id,
                ])
            let isAdded = database.changesCount > 0
            let table = isAdded ? "exercise_muscle" : "exercise_edit_muscle"
            if !isAdded {
                // A built-in's edit says only what Ben picked: no counting or weight is the library's.
                try database.execute(
                    sql: """
                        INSERT INTO exercise_edit (name, equipment, counted_by, weight, lift_type, progression_step,
                            note, created_at, updated_at, exercise_id)
                        VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?8, ?9)
                        ON CONFLICT (exercise_id) DO UPDATE SET name = excluded.name, equipment = excluded.equipment,
                            counted_by = excluded.counted_by, weight = excluded.weight,
                            lift_type = excluded.lift_type, progression_step = excluded.progression_step,
                            note = excluded.note, updated_at = MAX(excluded.updated_at, created_at)
                        """,
                    arguments: [
                        name, equipment, fields.countedBy.map(Self.stored), fields.weight.map(Self.stored),
                        fields.liftType.rawValue, fields.progressionStep, Self.note(fields), changed, id,
                    ])
            }
            try database.execute(sql: "DELETE FROM \(table) WHERE exercise_id = ?", arguments: [id])
            for muscle in fields.muscles {
                try database.execute(
                    sql: "INSERT INTO \(table) (exercise_id, muscle) VALUES (?, ?)",
                    arguments: [id, Self.stored(muscle)])
            }
        }
    }

    public func archive(_ id: Exercise.ID, on day: Day) throws {
        let changed = Stored.instant(now())
        try write { database in
            try database.execute(
                sql: """
                    INSERT INTO exercise_archive (exercise_id, archived_on, created_at, updated_at)
                    VALUES (?, ?, ?, ?) ON CONFLICT (exercise_id) DO NOTHING
                    """,
                arguments: [id, day.iso, changed, changed])
        }
    }

    public func unarchive(_ id: Exercise.ID) throws {
        try write { database in
            try database.execute(sql: "DELETE FROM exercise_archive WHERE exercise_id = ?", arguments: [id])
        }
    }

    /// A note of only spaces is none.
    private static func note(_ fields: ExerciseFields) -> String? {
        fields.note.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.flatMap { $0.isEmpty ? nil : $0 }
    }
}
