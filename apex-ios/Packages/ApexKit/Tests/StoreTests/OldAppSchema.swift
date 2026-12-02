import Foundation

/// The old app's schema, version 17: `CREATE_TABLES` of `apex-rn/src/db/schema.ts`, copied as it is (the old app is
/// frozen). Tests build their old-format files from it, never from Ben's data.
enum OldAppSchema {
    static let version = 17

    static let sql = """
        -- Programs table: stores imported program definitions
        CREATE TABLE IF NOT EXISTS programs (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          duration_weeks INTEGER NOT NULL,
          created_date TEXT NOT NULL,
          status TEXT NOT NULL DEFAULT 'inactive',
          definition_json TEXT NOT NULL,
          one_rm_values TEXT,
          activated_date TEXT,
          is_sample INTEGER DEFAULT 0,
          bundled_id TEXT,
          updated_at TEXT,
          completed_date TEXT,
          completion_seen INTEGER NOT NULL DEFAULT 0,
          card_dismissed INTEGER NOT NULL DEFAULT 0
        );

        -- Global exercise library (cross-program)
        CREATE TABLE IF NOT EXISTS exercises (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          type TEXT NOT NULL,
          muscle_groups TEXT NOT NULL DEFAULT '[]',
          alternatives TEXT NOT NULL DEFAULT '[]',
          input_fields TEXT,
          weight_increment REAL,
          is_sample INTEGER DEFAULT 0,
          updated_at TEXT
        );

        -- Session logs
        CREATE TABLE IF NOT EXISTS sessions (
          id TEXT PRIMARY KEY,
          program_id TEXT NOT NULL,
          name TEXT,
          week_number INTEGER NOT NULL,
          block_name TEXT NOT NULL,
          day_template_id TEXT NOT NULL,
          scheduled_day TEXT NOT NULL,
          actual_day TEXT NOT NULL,
          date TEXT NOT NULL,
          sleep INTEGER DEFAULT 3,
          soreness INTEGER DEFAULT 3,
          energy INTEGER DEFAULT 3,
          notes TEXT,
          started_at TEXT,
          completed_at TEXT,
          is_sample INTEGER DEFAULT 0,
          updated_at TEXT,
          FOREIGN KEY (program_id) REFERENCES programs(id)
        );

        -- Set logs (the core training data)
        CREATE TABLE IF NOT EXISTS set_logs (
          id TEXT PRIMARY KEY,
          session_id TEXT NOT NULL,
          exercise_id TEXT NOT NULL,
          set_number INTEGER NOT NULL,
          target_weight REAL,
          target_reps INTEGER,
          actual_weight REAL,
          actual_reps INTEGER,
          target_distance REAL,
          actual_distance REAL,
          target_duration REAL,
          actual_duration REAL,
          target_time REAL,
          actual_time REAL,
          rpe REAL,
          status TEXT NOT NULL DEFAULT 'pending',
          timestamp TEXT,
          is_adhoc INTEGER DEFAULT 0,
          is_sample INTEGER DEFAULT 0,
          updated_at TEXT,
          FOREIGN KEY (session_id) REFERENCES sessions(id),
          FOREIGN KEY (exercise_id) REFERENCES exercises(id)
        );

        -- Run logs
        CREATE TABLE IF NOT EXISTS run_logs (
          id TEXT PRIMARY KEY,
          session_id TEXT,
          date TEXT NOT NULL,
          duration_min REAL NOT NULL,
          pain_level INTEGER DEFAULT 0,
          pain_level_24h INTEGER,
          distance REAL,
          notes TEXT,
          included_pickups INTEGER DEFAULT 0,
          is_sample INTEGER DEFAULT 0,
          updated_at TEXT,
          FOREIGN KEY (session_id) REFERENCES sessions(id)
        );

        -- Weekly check-ins
        CREATE TABLE IF NOT EXISTS weekly_checkins (
          id TEXT PRIMARY KEY,
          program_id TEXT NOT NULL,
          week_number INTEGER NOT NULL,
          bodyweight REAL,
          dorsiflexion_left REAL,
          dorsiflexion_right REAL,
          notes TEXT,
          date TEXT NOT NULL,
          FOREIGN KEY (program_id) REFERENCES programs(id)
        );

        -- Schema version tracking
        CREATE TABLE IF NOT EXISTS schema_info (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        );

        -- Exercise-level notes (per exercise per session)
        CREATE TABLE IF NOT EXISTS exercise_notes (
          id TEXT PRIMARY KEY,
          session_id TEXT NOT NULL,
          exercise_id TEXT NOT NULL,
          note TEXT NOT NULL DEFAULT '',
          created_at TEXT NOT NULL,
          is_sample INTEGER DEFAULT 0,
          updated_at TEXT,
          FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE,
          UNIQUE(session_id, exercise_id)
        );

        -- Personal records (e1RM and rep bests)
        CREATE TABLE IF NOT EXISTS personal_records (
          id TEXT PRIMARY KEY,
          exercise_id TEXT NOT NULL,
          record_type TEXT NOT NULL,
          rep_count INTEGER,
          value REAL NOT NULL,
          previous_value REAL,
          session_id TEXT NOT NULL,
          date TEXT NOT NULL,
          is_sample INTEGER DEFAULT 0,
          updated_at TEXT,
          FOREIGN KEY (exercise_id) REFERENCES exercises(id),
          FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE
        );

        -- Session protocols (warmup + conditioning items per session)
        CREATE TABLE IF NOT EXISTS session_protocols (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          session_id TEXT NOT NULL,
          type TEXT NOT NULL,
          protocol_key TEXT,
          protocol_name TEXT NOT NULL,
          completed INTEGER DEFAULT 0,
          sort_order INTEGER DEFAULT 0,
          is_sample INTEGER DEFAULT 0,
          updated_at TEXT,
          FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE
        );

        -- Indexes for common queries
        CREATE INDEX IF NOT EXISTS idx_sessions_program ON sessions(program_id);
        CREATE INDEX IF NOT EXISTS idx_sessions_date ON sessions(date);
        CREATE INDEX IF NOT EXISTS idx_sessions_week ON sessions(program_id, week_number);
        CREATE INDEX IF NOT EXISTS idx_set_logs_session ON set_logs(session_id);
        CREATE INDEX IF NOT EXISTS idx_set_logs_exercise ON set_logs(exercise_id);
        CREATE INDEX IF NOT EXISTS idx_run_logs_date ON run_logs(date);
        CREATE INDEX IF NOT EXISTS idx_checkins_program ON weekly_checkins(program_id, week_number);
        CREATE INDEX IF NOT EXISTS idx_session_protocols_session ON session_protocols(session_id);
        CREATE INDEX IF NOT EXISTS idx_exercise_notes_session ON exercise_notes(session_id);
        CREATE INDEX IF NOT EXISTS idx_personal_records_exercise ON personal_records(exercise_id, record_type, rep_count);
        CREATE INDEX IF NOT EXISTS idx_personal_records_session ON personal_records(session_id);

        -- Daily health data (vendor-agnostic: Whoop, Garmin, etc.)
        CREATE TABLE IF NOT EXISTS daily_health (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          date TEXT NOT NULL UNIQUE,
          source TEXT NOT NULL,
          recovery_score REAL,
          sleep_score REAL,
          hrv_rmssd REAL,
          resting_hr REAL,
          strain_score REAL,
          sleep_duration_min INTEGER,
          spo2 REAL,
          skin_temp_celsius REAL,
          respiratory_rate REAL,
          raw_json TEXT,
          synced_at TEXT NOT NULL,
          created_at TEXT DEFAULT (datetime('now')),
          updated_at TEXT DEFAULT (datetime('now'))
        );

        CREATE INDEX IF NOT EXISTS idx_daily_health_date ON daily_health(date);

        -- Exercise resources (external links: tutorials, videos, etc.)
        CREATE TABLE IF NOT EXISTS exercise_resources (
          id TEXT PRIMARY KEY,
          exercise_id TEXT NOT NULL,
          label TEXT NOT NULL,
          url TEXT NOT NULL,
          created_at TEXT NOT NULL DEFAULT (datetime('now')),
          FOREIGN KEY (exercise_id) REFERENCES exercises(id) ON DELETE CASCADE
        );

        CREATE INDEX IF NOT EXISTS idx_exercise_resources_exercise ON exercise_resources(exercise_id);

        -- Accepted auto-progression adjustments (issue #45)
        CREATE TABLE IF NOT EXISTS weight_adjustments (
          id TEXT PRIMARY KEY,
          exercise_id TEXT NOT NULL,
          program_id TEXT NOT NULL,
          session_id TEXT NOT NULL,
          old_weight REAL NOT NULL,
          new_weight REAL NOT NULL,
          reason TEXT NOT NULL CHECK (reason IN ('easy','misses')),
          created_at TEXT NOT NULL DEFAULT (datetime('now'))
        );

        CREATE INDEX IF NOT EXISTS idx_weight_adjustments_exercise ON weight_adjustments(exercise_id, created_at DESC);
        """
}
