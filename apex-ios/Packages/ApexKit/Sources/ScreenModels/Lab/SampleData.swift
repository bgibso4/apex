#if DEBUG
    /// What the device lab's sample history does to APEX Dev's database: fills it with weeks of sample workouts, or
    /// empties it. The fixtures implement it on the database (`SampleHistory`); a Release build has neither.
    public protocol SampleData {
        /// Replaces everything in the database with the sample history, and says what it wrote.
        func fill() throws -> SampleSummary
        /// Removes everything in the database.
        func empty() throws
    }
#endif
