extension Migrations {
    /// The old records' six added exercises onto the built-ins Ben ruled they are (catalogue build plan step 5; the
    /// old-data answer, 2026-12-23, "Ben's rulings"). The import ran in APEX before the library of 171, so each old
    /// exercise it had no id for came in as an added exercise: Leg Extension, Jump Lunges, Lat Pulldowns - Machine,
    /// Custom Exercise (his hip adductors), Dips / Tricep Work and Curls. `OldIDs` now maps their old ids, so a fresh
    /// import brings them in as the built-ins; this moves what the import already wrote.
    ///
    /// A migration, not a step run at launch: the migrator already runs it once, in order, in one transaction, before
    /// any screen reads, and records that it ran; a run-once step would need a flag of its own to do the same.
    ///
    /// - An added exercise is matched by its exact name: the import kept no old id. One Ben added himself under
    ///   another name is left alone.
    /// - The Curls sets with no weight take 35 lb (Ben: "If there was no weight just record it as 35 lb"); no other
    ///   blank weight changes. His number in a migration, an exception Ben ruled to "his numbers are data".
    /// - Every set moves, none is dropped or doubled. Its number follows any set the built-in already has in that
    ///   workout, in its old order (his file has none, so his keep 1, 2, 3); a set running moves with it.
    /// - What is one an exercise a workout (an RPE, an add, a progression answer, a skip reason, a slot in the
    ///   order) moves where the built-in has none there; where it has one, the built-in's stays and the added one's
    ///   goes. A note is kept as one: the built-in's, then the added one's on a new line. A swap that stood in for the
    ///   added exercise stands in for the built-in, unless that is itself (then it goes). Links move; an archive or
    ///   an edit of the added exercise goes with it; an est. 1RM moves unless the built-in has one.
    ///
    /// The migrator runs with foreign keys off, so no `ON DELETE CASCADE` fires: an exercise's muscles are removed
    /// by name. Every statement is written so that no row can refuse it (`OR IGNORE`, then the leftovers removed): a migration
    /// that fails leaves the database unopened. Run again it finds no exercise of those names and changes nothing.
    static let oldExerciseMergeV30 = """
        CREATE TEMP TABLE old_exercise_merge AS
        WITH ruled (name, built_in) AS (
            VALUES ('Leg Extension', 'leg-extension'), ('Jump Lunges', 'jump-lunge'),
                ('Lat Pulldowns - Machine', 'lat-pulldown-machine'), ('Custom Exercise', 'hip-adduction'),
                ('Dips / Tricep Work', 'dips'), ('Curls', 'db-curls'))
        SELECT exercise.id AS added, ruled.built_in FROM exercise JOIN ruled ON exercise.name = ruled.name;

        UPDATE workout_set SET pounds = 35, kilograms = NULL, updated_at = \(changed)
        WHERE (pounds IS NULL OR pounds = 0)
            AND exercise_id IN (SELECT added FROM old_exercise_merge WHERE built_in = 'db-curls');

        CREATE TEMP TABLE old_exercise_set AS
        SELECT moving.id, moving.workout_id, moving.exercise_id AS added, moving.set_number AS old_number,
            merge.built_in,
            COALESCE((
                SELECT MAX(kept.set_number) FROM workout_set AS kept
                WHERE kept.workout_id = moving.workout_id AND kept.exercise_id = merge.built_in), 0)
            + ROW_NUMBER() OVER (
                PARTITION BY moving.workout_id, merge.built_in ORDER BY moving.exercise_id, moving.set_number)
                AS new_number
        FROM workout_set AS moving JOIN old_exercise_merge AS merge ON moving.exercise_id = merge.added;

        UPDATE workout_timer SET
            set_number = COALESCE((
                SELECT new_number FROM old_exercise_set AS moved
                WHERE moved.workout_id = workout_timer.workout_id AND moved.added = workout_timer.exercise_id
                    AND moved.old_number = workout_timer.set_number), set_number),
            exercise_id = (SELECT built_in FROM old_exercise_merge WHERE added = workout_timer.exercise_id),
            updated_at = \(changed)
        WHERE exercise_id IN (SELECT added FROM old_exercise_merge);

        UPDATE workout_set SET
            exercise_id = (SELECT built_in FROM old_exercise_set AS moved WHERE moved.id = workout_set.id),
            set_number = (SELECT new_number FROM old_exercise_set AS moved WHERE moved.id = workout_set.id),
            updated_at = \(changed)
        WHERE id IN (SELECT id FROM old_exercise_set);

        UPDATE workout_note SET
            text = text || char(10) || (
                SELECT group_concat(old.text, char(10)) FROM workout_note AS old
                JOIN old_exercise_merge AS merge ON old.exercise_id = merge.added
                WHERE old.workout_id = workout_note.workout_id AND merge.built_in = workout_note.exercise_id),
            updated_at = \(changed)
        WHERE EXISTS (
            SELECT 1 FROM workout_note AS old JOIN old_exercise_merge AS merge ON old.exercise_id = merge.added
            WHERE old.workout_id = workout_note.workout_id AND merge.built_in = workout_note.exercise_id);

        \(moved("workout_exercise", column: "exercise_id"))
        \(moved("workout_change", column: "exercise_id"))
        \(moved("workout_progression", column: "exercise_id"))
        \(moved("workout_skip_reason", column: "exercise_id"))
        \(moved("workout_note", column: "exercise_id"))
        \(moved("workout_order", column: "slot_id"))
        \(moved("estimated_max", column: "lift_id"))

        UPDATE OR IGNORE workout_change SET
            replaces = (SELECT built_in FROM old_exercise_merge WHERE added = workout_change.replaces),
            updated_at = \(changed)
        WHERE replaces IN (SELECT added FROM old_exercise_merge);
        DELETE FROM workout_change WHERE replaces IN (SELECT added FROM old_exercise_merge);

        UPDATE exercise_link SET
            exercise_id = (SELECT built_in FROM old_exercise_merge WHERE added = exercise_link.exercise_id),
            updated_at = \(changed)
        WHERE exercise_id IN (SELECT added FROM old_exercise_merge);

        DELETE FROM exercise_archive WHERE exercise_id IN (SELECT added FROM old_exercise_merge);
        DELETE FROM exercise_edit_muscle WHERE exercise_id IN (SELECT added FROM old_exercise_merge);
        DELETE FROM exercise_muscle WHERE exercise_id IN (SELECT added FROM old_exercise_merge);
        DELETE FROM exercise_edit WHERE exercise_id IN (SELECT added FROM old_exercise_merge);
        DELETE FROM exercise WHERE id IN (SELECT added FROM old_exercise_merge);

        DROP TABLE old_exercise_set;
        DROP TABLE old_exercise_merge;
        """

    /// A changed row's `updated_at`: now, never before the row was made (`AGENTS.md`, "Data").
    private static let changed = "MAX(strftime('%Y-%m-%dT%H:%M:%fZ', 'now'), created_at)"

    /// A table's rows of an added exercise moved onto its built-in where the built-in has none in their place; the
    /// rest, the built-in's already there, removed.
    private static func moved(_ table: String, column: String) -> String {
        """
        UPDATE OR IGNORE \(table) SET
            \(column) = (SELECT built_in FROM old_exercise_merge WHERE added = \(table).\(column)),
            updated_at = \(changed)
        WHERE \(column) IN (SELECT added FROM old_exercise_merge);
        DELETE FROM \(table) WHERE \(column) IN (SELECT added FROM old_exercise_merge);
        """
    }
}
