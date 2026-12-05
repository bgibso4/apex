import Foundation
import GRDB
import Training

/// The `workout_change` table (migration `v17`): the exercises swapped in for planned ones and those added to the
/// workout in progress. Read with the workout (`WorkoutRecord.changes`).
extension Store {
    /// Swap: `exerciseID` stands in for the planned `planned`, with why when Ben picked a reason, and takes its place
    /// in the order Ben chose in the same write. Refused for an exercise already in the workout as a change. With no
    /// workout in progress it throws.
    public func swap(_ planned: Exercise.ID, for exerciseID: Exercise.ID, because reason: SwapReason? = nil) throws {
        let changed = Stored.instant(now())
        try write { database in
            let workoutID = try Self.openWorkoutID(in: database)
            try Self.refuseStoodInFor(exerciseID, in: workoutID, database)
            try database.execute(
                sql: """
                    INSERT INTO workout_change (id, workout_id, exercise_id, replaces, reason, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                    """,
                arguments: [Stored.id(UUID()), workoutID, exerciseID, planned, reason?.rawValue, changed, changed])
            try Self.renameSlot(planned, to: exerciseID, of: workoutID, at: changed, in: database)
        }
    }

    /// Undo swap: the planned `planned` is done again, back in its place in the order. Nothing to undo changes
    /// nothing. With no workout in progress it throws.
    public func undoSwap(of planned: Exercise.ID) throws {
        let changed = Stored.instant(now())
        try write { database in
            let workoutID = try Self.openWorkoutID(in: database)
            guard
                let exerciseID = try String.fetchOne(
                    database,
                    sql: "SELECT exercise_id FROM workout_change WHERE workout_id = ? AND replaces = ?",
                    arguments: [workoutID, planned])
            else { return }
            try database.execute(
                sql: "DELETE FROM workout_change WHERE workout_id = ? AND replaces = ?",
                arguments: [workoutID, planned])
            try Self.renameSlot(exerciseID, to: planned, of: workoutID, at: changed, in: database)
        }
    }

    /// Swap on an exercise Ben added: `exerciseID` takes its place, in the same row of `workout_change` (so in
    /// the same place in the order), planned by `plan`; what the first had written goes with it (`forgetWritten`). Refused once a set of it is logged, and for one the workout did not add.
    public func replaceAdded(_ added: Exercise.ID, with exerciseID: Exercise.ID, plan: WorkoutChange.Plan) throws {
        let changed = Stored.instant(now())
        try write { database in
            let workoutID = try Self.openWorkoutID(in: database)
            try Self.refuseStoodInFor(exerciseID, in: workoutID, database)
            let logged = try Bool.fetchOne(
                database,
                sql: """
                    SELECT EXISTS (SELECT 1 FROM workout_set
                        WHERE workout_id = ? AND exercise_id = ? AND logged_at IS NOT NULL)
                    """,
                arguments: [workoutID, added])
            if logged == true { throw StoreError.setsLogged(added) }
            try database.execute(
                sql: """
                    UPDATE workout_change SET exercise_id = ?, planned_sets = ?, planned_kind = ?, planned_amount = ?,
                        updated_at = MAX(?, created_at)
                    WHERE workout_id = ? AND exercise_id = ? AND replaces IS NULL
                    """,
                arguments: [exerciseID, plan.sets, plan.kind.rawValue, plan.amount, changed, workoutID, added])
            guard database.changesCount == 1 else { throw StoreError.notAdded(added) }
            try Self.forgetWritten(of: added, in: workoutID, database)
            try Self.renameSlot(added, to: exerciseID, of: workoutID, at: changed, in: database)
        }
    }

    /// What an added exercise leaving the workout (Swap on it, Reorder's bin) had written there goes with it: its
    /// sets (none logged: neither is offered then), its count, a timer, its note and a skip reason, so one brought
    /// back later starts afresh.
    static func forgetWritten(of exerciseID: Exercise.ID, in workoutID: String, _ database: Database) throws {
        for table in ["workout_set", "workout_timer", "workout_exercise", "workout_note", "workout_skip_reason"] {
            try database.execute(
                sql: "DELETE FROM \(table) WHERE workout_id = ? AND exercise_id = ?",
                arguments: [workoutID, exerciseID])
        }
    }

    /// Add exercise's ✓: `exerciseID` joins the workout as `plan` sets it out, and `order`, when given, is kept as
    /// its slots' order in the same write (Next). Refused for an exercise already added or swapped in. With no
    /// workout in progress it throws.
    public func addToWorkout(_ exerciseID: Exercise.ID, plan: WorkoutChange.Plan, order: [Exercise.ID]?) throws {
        let changed = Stored.instant(now())
        try write { database in
            let workoutID = try Self.openWorkoutID(in: database)
            try Self.refuseStoodInFor(exerciseID, in: workoutID, database)
            try Self.insertAdd(exerciseID, plan: plan, to: workoutID, at: changed, in: database)
            if let order { try Self.keepOrder(order, of: workoutID, at: changed, in: database) }
        }
    }

    /// An exercise added to the workout `workoutID` as `plan` sets it out, at `changed`: Add exercise's ✓, and the
    /// old records' Add exercise brought over (`Store+OldRecords.swift`).
    static func insertAdd(
        _ exerciseID: Exercise.ID,
        plan: WorkoutChange.Plan,
        to workoutID: String,
        at changed: String,
        in database: Database
    ) throws {
        try database.execute(
            sql: """
                INSERT INTO workout_change (
                    id, workout_id, exercise_id, replaces, planned_sets, planned_kind, planned_amount,
                    created_at, updated_at)
                VALUES (?, ?, ?, NULL, ?, ?, ?, ?, ?)
                """,
            arguments: [
                Stored.id(UUID()), workoutID, exerciseID, plan.sets, plan.kind.rawValue, plan.amount, changed, changed,
            ])
    }

    /// The changes of the workouts `condition` picks (a statement on `workout_id`), by workout id, each workout's by
    /// when they were made, then id; an exercise Ben made comes with its change. Two statements, however many
    /// workouts: the workout in progress, and History's every finished workout.
    static func changes(
        ofWorkouts condition: String, arguments: StatementArguments = [], in database: Database
    ) throws -> [String: [WorkoutChange]] {
        let made = Dictionary(
            uniqueKeysWithValues: try addedExercises(
                in: database,
                where: "id IN (SELECT exercise_id FROM workout_change WHERE \(condition))",
                arguments: arguments
            ).map { ($0.id, $0) })
        var changes: [String: [WorkoutChange]] = [:]
        for row in try Row.fetchAll(
            database,
            sql: """
                SELECT workout_id, exercise_id, replaces, planned_sets, planned_kind, planned_amount, reason
                FROM workout_change WHERE \(condition)
                ORDER BY created_at, id
                """,
            arguments: arguments)
        {
            changes[row["workout_id"], default: []].append(
                WorkoutChange(
                    exerciseID: row["exercise_id"],
                    replaces: row["replaces"],
                    stored: made[row["exercise_id"]],
                    plan: plan(of: row),
                    reason: try reason(of: row)
                ))
        }
        return changes
    }

    /// What Add planned, from a row of `workout_change`; nil for a swap, or an add kept before `v20`. The table's
    /// checks keep the three columns together and the kind one of the three.
    private static func plan(of row: Row) -> WorkoutChange.Plan? {
        let sets: Int? = row["planned_sets"]
        let kind: String? = row["planned_kind"]
        let amount: Int? = row["planned_amount"]
        guard let sets, let kind = kind.flatMap(WorkoutChange.PlanKind.init(rawValue:)), let amount else { return nil }
        return WorkoutChange.Plan(sets: sets, kind: kind, amount: amount)
    }

    /// Why a swap was made, from a row of `workout_change`; nil for none. A reason the menu does not have (a newer
    /// build's) is said, never read as none.
    private static func reason(of row: Row) throws -> SwapReason? {
        guard let text: String = row["reason"] else { return nil }
        guard let reason = SwapReason(rawValue: text) else { throw StoreError.notASwapReason(text) }
        return reason
    }

    static func changes(ofWorkout id: String, in database: Database) throws -> [WorkoutChange] {
        try changes(ofWorkouts: "workout_id = ?", arguments: [id], in: database)[id] ?? []
    }

    /// An exercise a swap stood in for is in the workout still (Undo swap brings it back): refused, as the unique
    /// index refuses one already swapped in or added.
    private static func refuseStoodInFor(_ exerciseID: Exercise.ID, in workoutID: String, _ database: Database) throws {
        let stoodInFor = try Bool.fetchOne(
            database,
            sql: "SELECT EXISTS (SELECT 1 FROM workout_change WHERE workout_id = ? AND replaces = ?)",
            arguments: [workoutID, exerciseID])
        if stoodInFor == true { throw StoreError.alreadyInWorkout(exerciseID) }
    }

    /// A slot known by its first exercise takes the name of the one that now stands first in it.
    private static func renameSlot(
        _ slotID: Exercise.ID, to newID: Exercise.ID, of workoutID: String, at changed: String, in database: Database
    ) throws {
        try database.execute(
            sql: """
                UPDATE workout_order SET slot_id = ?, updated_at = MAX(?, created_at)
                WHERE workout_id = ? AND slot_id = ?
                """,
            arguments: [newID, changed, workoutID, slotID])
    }
}
