extension Migrations {
    /// A weight typed in kilograms is kept as typed (Ben, 2026-12-03, issue 262, 4: "a weight typed in kg is kept
    /// exactly in its own column"). `pounds` stays the one number every reader works from, converted from what was
    /// typed; `kilograms` holds the number as typed, only when it was typed in kilograms, so 100 kg reads back
    /// "100", never "99.9". Every row stored before this keeps its pounds and has none: nothing was typed in
    /// kilograms before it. A set's kilograms never stands without its pounds. Under the pounds' 10,000 lb.
    static let kilogramsV22 = """
        ALTER TABLE workout_set ADD COLUMN kilograms REAL
            CHECK (kilograms IS NULL OR (kilograms >= 0 AND kilograms < 4536 AND pounds IS NOT NULL));
        ALTER TABLE estimated_max ADD COLUMN kilograms REAL
            CHECK (kilograms IS NULL OR (kilograms > 0 AND kilograms < 4536));
        """
}
