CREATE TABLE estimated_max (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    lift_id TEXT NOT NULL UNIQUE CHECK (lift_id <> '' AND lift_id NOT GLOB '*[^a-z0-9-]*'),
    pounds REAL NOT NULL CHECK (pounds > 0 AND pounds < 10000),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'), kilograms REAL
    CHECK (kilograms IS NULL OR (kilograms > 0 AND kilograms < 4536)),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE TABLE "exercise" (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    name TEXT NOT NULL CHECK (trim(name) <> ''),
    equipment TEXT CHECK (equipment IN ('barbell', 'dumbbell', 'cable', 'machine', 'bodyweight', 'kettlebell', 'smith-machine', 'trap-bar', 'ez-bar', 'landmine', 'sled', 'medicine-ball', 'band', 'cardio-machine', 'other')),
    counted_by TEXT NOT NULL CHECK (counted_by IN ('reps', 'time-hold', 'time-work', 'time-unclocked', 'distance', 'round')),
    weight TEXT NOT NULL CHECK (weight IN ('none', 'whole', 'added')),
    lift_type TEXT NOT NULL CHECK (lift_type IN ('automatic', 'main-lift', 'accessory')),
    progression_step REAL NOT NULL CHECK (progression_step IN (2.5, 5, 10, 15)),
    note TEXT CHECK (note IS NULL OR trim(note) <> ''),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE TABLE exercise_archive (
    exercise_id TEXT PRIMARY KEY NOT NULL
        CHECK (exercise_id <> '' AND exercise_id NOT GLOB '*[^a-z0-9-]*'),
    archived_on TEXT NOT NULL CHECK (archived_on GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE TABLE "exercise_edit" (
    exercise_id TEXT PRIMARY KEY NOT NULL
        CHECK (exercise_id <> '' AND exercise_id NOT GLOB '*[^a-z0-9-]*'),
    name TEXT NOT NULL CHECK (trim(name) <> ''),
    equipment TEXT CHECK (equipment IN ('barbell', 'dumbbell', 'cable', 'machine', 'bodyweight', 'kettlebell', 'smith-machine', 'trap-bar', 'ez-bar', 'landmine', 'sled', 'medicine-ball', 'band', 'cardio-machine', 'other')),
    counted_by TEXT CHECK (counted_by IN ('reps', 'time-hold', 'time-work', 'time-unclocked', 'distance', 'round')),
    weight TEXT CHECK (weight IN ('none', 'whole', 'added')),
    lift_type TEXT NOT NULL CHECK (lift_type IN ('automatic', 'main-lift', 'accessory')),
    progression_step REAL NOT NULL CHECK (progression_step IN (2.5, 5, 10, 15)),
    note TEXT CHECK (note IS NULL OR trim(note) <> ''),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE TABLE "exercise_edit_muscle" (
    exercise_id TEXT NOT NULL REFERENCES exercise_edit (exercise_id) ON DELETE CASCADE,
    muscle TEXT NOT NULL CHECK (muscle IN ('quads', 'glutes', 'hamstrings', 'calves', 'adductors', 'hip-flexors', 'shins', 'lats', 'upper-back', 'lower-back', 'neck', 'chest', 'front-delts', 'rear-delts', 'side-delts', 'rotator-cuff', 'triceps', 'biceps', 'forearms', 'core', 'obliques')),
    PRIMARY KEY (exercise_id, muscle)
) STRICT;

CREATE TABLE "exercise_link" (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '*[^a-z0-9-]*'),
    address TEXT NOT NULL CHECK (trim(address) <> ''),
    title TEXT NOT NULL CHECK (trim(title) <> ''),
    image_file TEXT CHECK (image_file IS NULL OR image_file = id || '.jpg'),
    fetched_at TEXT CHECK (fetched_at IS NULL OR fetched_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE INDEX exercise_link_exercise ON exercise_link (exercise_id);

CREATE TABLE "exercise_muscle" (
    exercise_id TEXT NOT NULL REFERENCES exercise (id) ON DELETE CASCADE,
    muscle TEXT NOT NULL CHECK (muscle IN ('quads', 'glutes', 'hamstrings', 'calves', 'adductors', 'hip-flexors', 'shins', 'lats', 'upper-back', 'lower-back', 'neck', 'chest', 'front-delts', 'rear-delts', 'side-delts', 'rotator-cuff', 'triceps', 'biceps', 'forearms', 'core', 'obliques')),
    PRIMARY KEY (exercise_id, muscle)
) STRICT;

CREATE TABLE health_day (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    day TEXT NOT NULL CHECK (day GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
    source TEXT NOT NULL CHECK (source IN ('whoop')),
    recovery INTEGER CHECK (recovery BETWEEN 0 AND 100),
    sleep INTEGER CHECK (sleep BETWEEN 0 AND 100),
    strain REAL CHECK (strain BETWEEN 0 AND 21),
    hrv REAL CHECK (hrv >= 0),
    resting_heart_rate REAL CHECK (resting_heart_rate >= 0),
    minutes_asleep INTEGER CHECK (minutes_asleep BETWEEN 0 AND 1440),
    spo2 REAL CHECK (spo2 BETWEEN 0 AND 100),
    skin_temperature REAL CHECK (skin_temperature >= 0),
    breathing_rate REAL CHECK (breathing_rate >= 0),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE UNIQUE INDEX health_day_one ON health_day (day, source);

CREATE TABLE hint_seen (
    hint TEXT PRIMARY KEY NOT NULL CHECK (hint IN ('resources-press-and-hold')),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE TABLE logged_run (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    ran_on TEXT NOT NULL CHECK (ran_on GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
    meters REAL NOT NULL CHECK (meters > 0),
    seconds INTEGER NOT NULL CHECK (seconds > 0),
    place TEXT NOT NULL CHECK (place IN ('treadmill', 'outside')),
    intervals INTEGER NOT NULL CHECK (intervals IN (0, 1)),
    pain_during INTEGER CHECK (pain_during IS NULL OR pain_during BETWEEN 0 AND 10),
    pain_after INTEGER CHECK (pain_after IS NULL OR pain_after BETWEEN 0 AND 10),
    rpe INTEGER CHECK (rpe IS NULL OR rpe BETWEEN 6 AND 10),
    note TEXT CHECK (note IS NULL OR trim(note) <> ''),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE INDEX logged_run_day ON logged_run (ran_on);

CREATE TABLE program_pause (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    run_id TEXT NOT NULL REFERENCES program_run (id),
    paused_on TEXT NOT NULL CHECK (paused_on GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
    resumed_on TEXT CHECK (resumed_on IS NULL OR resumed_on GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (resumed_on IS NULL OR resumed_on >= paused_on),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE UNIQUE INDEX program_pause_open ON program_pause (run_id)
    WHERE resumed_on IS NULL;

CREATE INDEX program_pause_run ON program_pause (run_id);

CREATE TABLE "program_run" (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    program_id TEXT NOT NULL CHECK (program_id <> ''),
    started_on TEXT NOT NULL CHECK (started_on GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    ended_on TEXT CHECK (ended_on IS NULL OR ended_on GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
    CHECK (updated_at >= created_at),
    CHECK (ended_on IS NULL OR ended_on >= started_on)
) STRICT;

CREATE UNIQUE INDEX program_run_current ON program_run ((ended_on IS NULL))
    WHERE ended_on IS NULL;

CREATE TABLE program_week_start (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    run_id TEXT NOT NULL REFERENCES program_run (id),
    weekday TEXT NOT NULL CHECK (weekday IN ('monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday')),
    chosen_on TEXT NOT NULL CHECK (chosen_on GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE UNIQUE INDEX program_week_start_day ON program_week_start (run_id, chosen_on);

CREATE TABLE "setting" (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    name TEXT NOT NULL CHECK (name <> ''),
    value TEXT NOT NULL CHECK (value <> ''),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE UNIQUE INDEX setting_one ON setting (name);

CREATE TABLE "workout" (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    run_id TEXT REFERENCES program_run (id),
    week INTEGER CHECK (week IS NULL OR week >= 1),
    session_id TEXT CHECK (session_id IS NULL OR (session_id <> '' AND session_id NOT GLOB '*[^a-z0-9-]*')),
    started_at TEXT NOT NULL CHECK (started_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    started_zone TEXT NOT NULL CHECK (started_zone <> ''),
    finished_at TEXT CHECK (finished_at IS NULL OR finished_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (finished_at IS NULL OR finished_at >= started_at),
    CHECK (updated_at >= created_at),
    CHECK ((run_id IS NULL) = (week IS NULL) AND (week IS NULL) = (session_id IS NULL))
) STRICT;

CREATE TABLE "workout_change" (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    workout_id TEXT NOT NULL REFERENCES workout (id),
    exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '*[^a-z0-9-]*'),
    replaces TEXT CHECK (
        replaces IS NULL OR (replaces <> '' AND replaces NOT GLOB '*[^a-z0-9-]*'
            AND replaces <> exercise_id)),
    planned_sets INTEGER CHECK (planned_sets IS NULL OR planned_sets >= 1),
    planned_kind TEXT CHECK (planned_kind IS NULL OR planned_kind IN ('reps', 'seconds', 'meters')),
    planned_amount INTEGER CHECK (planned_amount IS NULL OR planned_amount >= 0),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'), reason TEXT CHECK (
    reason IS NULL OR (replaces IS NOT NULL
        AND reason IN ('machine-busy', 'it-hurts', 'no-equipment', 'prefer-another'))),
    CHECK (updated_at >= created_at),
    CHECK ((planned_sets IS NULL) = (planned_kind IS NULL)
        AND (planned_kind IS NULL) = (planned_amount IS NULL)),
    CHECK (planned_sets IS NULL OR replaces IS NULL)
) STRICT;

CREATE UNIQUE INDEX workout_change_one ON workout_change (workout_id, exercise_id);

CREATE UNIQUE INDEX workout_change_replaces ON workout_change (workout_id, replaces);

CREATE TABLE workout_exercise (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    workout_id TEXT NOT NULL REFERENCES workout (id),
    exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '*[^a-z0-9-]*'),
    rpe INTEGER CHECK (rpe IS NULL OR rpe BETWEEN 6 AND 10),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'), sets INTEGER CHECK (sets IS NULL OR sets >= 1),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE UNIQUE INDEX workout_exercise_one ON workout_exercise (workout_id, exercise_id);

CREATE TABLE workout_note (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    workout_id TEXT NOT NULL REFERENCES workout (id),
    exercise_id TEXT CHECK (exercise_id <> '' AND exercise_id NOT GLOB '*[^a-z0-9-]*'),
    text TEXT NOT NULL CHECK (trim(text) <> ''),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE UNIQUE INDEX workout_note_one ON workout_note (workout_id, COALESCE(exercise_id, ''));

CREATE UNIQUE INDEX workout_open ON workout ((finished_at IS NULL)) WHERE finished_at IS NULL;

CREATE TABLE workout_order (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    workout_id TEXT NOT NULL REFERENCES workout (id),
    slot_id TEXT NOT NULL CHECK (slot_id <> '' AND slot_id NOT GLOB '*[^a-z0-9-]*'),
    position INTEGER NOT NULL CHECK (position >= 0),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE UNIQUE INDEX workout_order_one ON workout_order (workout_id, slot_id);

CREATE TABLE workout_pain (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    workout_id TEXT NOT NULL REFERENCES workout (id),
    pain INTEGER NOT NULL CHECK (pain BETWEEN 0 AND 10),
    rated_at TEXT NOT NULL CHECK (rated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    rated_zone TEXT NOT NULL CHECK (rated_zone <> ''),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE UNIQUE INDEX workout_pain_one ON workout_pain (workout_id);

CREATE TABLE "workout_progression" (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    workout_id TEXT NOT NULL REFERENCES workout (id),
    exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '*[^a-z0-9-]*'),
    direction TEXT NOT NULL CHECK (direction IN ('up', 'down')),
    pounds REAL CHECK (pounds > 0 AND pounds < 10000),
    seconds INTEGER CHECK (seconds > 0 AND seconds < 86400),
    taken INTEGER NOT NULL CHECK (taken IN (0, 1)),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at),
    CHECK ((pounds IS NULL) <> (seconds IS NULL))
) STRICT;

CREATE UNIQUE INDEX workout_progression_one ON workout_progression (workout_id, exercise_id);

CREATE TABLE workout_protocol (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    workout_id TEXT NOT NULL REFERENCES workout (id),
    part TEXT NOT NULL CHECK (part IN ('warm-up', 'post-workout')),
    name TEXT NOT NULL CHECK (name <> ''),
    ticked_at TEXT NOT NULL CHECK (ticked_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    ticked_zone TEXT NOT NULL CHECK (ticked_zone <> ''),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE UNIQUE INDEX workout_protocol_one ON workout_protocol (workout_id, part, name);

CREATE UNIQUE INDEX workout_session ON workout (run_id, week, session_id);

CREATE TABLE workout_set (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    workout_id TEXT NOT NULL REFERENCES workout (id),
    exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '*[^a-z0-9-]*'),
    set_number INTEGER NOT NULL CHECK (set_number >= 1),
    pounds REAL CHECK (pounds IS NULL OR (pounds >= 0 AND pounds < 10000)),
    reps INTEGER CHECK (reps IS NULL OR reps >= 0),
    seconds INTEGER CHECK (seconds IS NULL OR seconds >= 0),
    meters INTEGER CHECK (meters IS NULL OR meters >= 0),
    logged_at TEXT CHECK (logged_at IS NULL OR logged_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    logged_zone TEXT CHECK (logged_zone IS NULL OR logged_zone <> ''),
    rest_skipped INTEGER NOT NULL DEFAULT 0 CHECK (rest_skipped IN (0, 1)),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'), kilograms REAL
    CHECK (kilograms IS NULL OR (kilograms >= 0 AND kilograms < 4536 AND pounds IS NOT NULL)),
    CHECK ((logged_at IS NULL) = (logged_zone IS NULL)),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE UNIQUE INDEX workout_set_place ON workout_set (workout_id, exercise_id, set_number);

CREATE TABLE workout_skip_reason (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    workout_id TEXT NOT NULL REFERENCES workout (id),
    exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '*[^a-z0-9-]*'),
    reason TEXT NOT NULL CHECK (reason IN ('ran-out-of-time', 'no-equipment', 'machine-busy', 'it-hurt')),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE UNIQUE INDEX workout_skip_reason_one ON workout_skip_reason (workout_id, exercise_id);

CREATE TABLE workout_timer (
    id TEXT PRIMARY KEY NOT NULL CHECK (id GLOB '[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]'),
    workout_id TEXT NOT NULL REFERENCES workout (id),
    exercise_id TEXT NOT NULL CHECK (exercise_id <> '' AND exercise_id NOT GLOB '*[^a-z0-9-]*'),
    set_number INTEGER NOT NULL CHECK (set_number >= 1),
    started_at TEXT NOT NULL CHECK (started_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    started_zone TEXT NOT NULL CHECK (started_zone <> ''),
    created_at TEXT NOT NULL CHECK (created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    updated_at TEXT NOT NULL CHECK (updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9].[0-9][0-9][0-9]Z'),
    CHECK (updated_at >= created_at)
) STRICT;

CREATE UNIQUE INDEX workout_timer_one ON workout_timer (workout_id);
