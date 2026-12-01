#if DEBUG
    /// What the device lab's sample history does to APEX Dev's database: fills it with weeks of sample workouts, or
    /// empties it. The fixtures implement it on the database (`SampleHistory`); a Release build has neither.
    public protocol SampleData {
        /// Replaces everything in the database with the sample history, and says what it wrote.
        func fill() throws -> SampleSummary
        /// Removes everything in the database.
        func empty() throws
    }

    /// What a fill wrote: so many finished workouts, of a program, over so many weeks.
    public nonisolated struct SampleSummary: Equatable, Sendable {
        public let program: String
        public let workouts: Int
        public let weeks: Int

        public init(program: String, workouts: Int, weeks: Int) {
            self.program = program
            self.workouts = workouts
            self.weeks = weeks
        }
    }
#endif
