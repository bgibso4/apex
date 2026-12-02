import Training

/// A group of the Program summary's Protocols card, Pre-workout or Post-workout (summary-decisions, Protocols, turns 4
/// and 5): one row per protocol the program's sessions hold, done in so many of the workouts that held it.
public nonisolated struct ProtocolGroup: Equatable, Sendable, Identifiable {
    /// A protocol: "Jump Rope", 51 of 52, its bar moss at 75% or more, grey below.
    public struct Row: Equatable, Sendable, Identifiable {
        public let name: String
        /// The workouts that ticked it.
        public let done: Int
        /// The workouts whose session holds it.
        public let held: Int

        public var id: String { name }
        public var share: Double { Double(done) / Double(held) }
        /// Done in 75% or more of the workouts that held it (turn 5).
        public var isMet: Bool { share >= 0.75 }

        package init(name: String, done: Int, held: Int) {
            self.name = name
            self.done = done
            self.held = held
        }
    }

    /// "Pre-workout", "Post-workout".
    public let title: String
    public let rows: [Row]

    public var id: String { title }

    /// The groups of `program` over `workouts`, warm-up then post-workout, each protocol in the order the week meets
    /// it. A protocol no workout held says nothing, nor a group with none.
    static func groups(of program: Program, in workouts: [HistoryEntry]) -> [Self] {
        [(ProtocolPart.warmUp, "Pre-workout"), (.postWorkout, "Post-workout")].compactMap { part, title in
            var names: [String] = []
            for session in program.sessionsInOrder {
                for name in protocols(of: session, part).map(\.name) where !names.contains(name) {
                    names.append(name)
                }
            }
            let rows = names.compactMap { name -> Row? in
                let held = workouts.filter { protocols(of: $0.session, part).contains { $0.name == name } }
                guard !held.isEmpty else { return nil }
                let done = held.filter { $0.record.ticked.contains(ProtocolTick(part, name)) }.count
                return Row(name: name, done: done, held: held.count)
            }
            return rows.isEmpty ? nil : Self(title: title, rows: rows)
        }
    }

    private static func protocols(of session: Program.Session, _ part: ProtocolPart) -> [TrainingProtocol] {
        switch part {
        case .warmUp: session.warmUp
        case .postWorkout: session.postWorkout
        }
    }
}
