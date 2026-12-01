#if DEBUG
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
