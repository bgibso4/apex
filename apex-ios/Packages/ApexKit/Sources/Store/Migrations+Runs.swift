extension Migrations {
    /// The runs Ben logs by hand on the Run tab (plan 2026-12-03-run-tab): one row a run, changed in place by Edit
    /// run. The day he ran is a date (`ran_on`), as a program run's first day is: the design logs no time of day.
    /// The distance is meters, as typed and never rounded, whatever the Distance setting says (`Units`). A pain is
    /// the check-in's 0 to 10, an RPE the workout's 6 to 10; each is optional. A note is never only spaces. That a
    /// run dated today has no pain after is the app's rule, not the table's: the table cannot know the day it is.
    /// `v17` is on a branch not yet merged; `v19` needs it no more than `v18` did.
    static let loggedRunsV19 = """
        CREATE TABLE logged_run (
            id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '\(Stored.idShape)'),
            ran_on TEXT NOT NULL CHECK (ran_on GLOB '\(Stored.dayShape)'),
            meters REAL NOT NULL CHECK (meters > 0),
            seconds INTEGER NOT NULL CHECK (seconds > 0),
            place TEXT NOT NULL CHECK (place IN ('treadmill', 'outside')),
            intervals INTEGER NOT NULL CHECK (intervals IN (0, 1)),
            pain_during INTEGER CHECK (pain_during IS NULL OR pain_during BETWEEN 0 AND 10),
            pain_after INTEGER CHECK (pain_after IS NULL OR pain_after BETWEEN 0 AND 10),
            rpe INTEGER CHECK (rpe IS NULL OR rpe BETWEEN 6 AND 10),
            note TEXT CHECK (note IS NULL OR trim(note) <> ''),
            created_at TEXT NOT NULL CHECK (created_at GLOB '\(Stored.instantShape)'),
            updated_at TEXT NOT NULL CHECK (updated_at GLOB '\(Stored.instantShape)'),
            CHECK (updated_at >= created_at)
        ) STRICT;
        CREATE INDEX logged_run_day ON logged_run (ran_on);
        """
}
