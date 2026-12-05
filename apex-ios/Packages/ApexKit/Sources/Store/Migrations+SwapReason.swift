extension Migrations {
    /// Swap's reason (picker plan 1, PR 2; the live demo's `REASONS`): why Ben swapped, kept with the swap, NULL when
    /// he picked none. The menu's four written out, as `v13` writes the skip reasons; an add has none, since nothing
    /// was swapped. A column added, so every change before it keeps its row and reads as no reason.
    static let workoutChangeReasonV26 = """
        ALTER TABLE workout_change ADD COLUMN reason TEXT CHECK (
            reason IS NULL OR (replaces IS NOT NULL
                AND reason IN ('machine-busy', 'it-hurts', 'no-equipment', 'prefer-another')));
        """
}
