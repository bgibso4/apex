import Foundation

/// What an old session holds, fitted row by row.
extension Fitting {
    /// The sets done, and each exercise's RPE: the old app wrote one to every set it rated, so the last set's.
    mutating func loggedSets(of sessionID: String, startedAt start: Date) -> (
        [LoggedSet], [Exercise.ID: Double]
    ) {
        var logged: [LoggedSet] = []
        var rpes: [Exercise.ID: Double] = [:]
        for set in (sets[sessionID] ?? []).sorted(by: { $0.number < $1.number }) {
            guard set.status == "completed" || set.status == "completed_below" else {
                drop(.notDone)
                continue
            }
            let exercise = exercises.id(of: set.exerciseID)
            guard !logged.contains(where: { $0.exerciseID == exercise && $0.number == set.number }) else {
                drop(.setNumberTwice)
                continue
            }
            guard Self.fits(set) else {
                drop(.outsideTable)
                continue
            }
            logged.append(
                LoggedSet(
                    exerciseID: exercise,
                    number: set.number,
                    values: SetValues(
                        pounds: set.pounds,
                        reps: set.reps,
                        seconds: set.seconds.map { Int($0.rounded()) },
                        meters: set.meters.map { Int($0.rounded()) }),
                    loggedAt: set.loggedAt.flatMap(Self.moment) ?? start))
            if let rpe = set.rpe { rpes[exercise] = rpe }
        }
        return (logged, rpes)
    }

    mutating func ticks(of sessionID: String, in session: Program.Session) -> Set<ProtocolTick> {
        var ticked: Set<ProtocolTick> = []
        for row in protocols[sessionID] ?? [] {
            guard row.completed else {
                drop(.notDone)
                continue
            }
            let part: ProtocolPart? = ["warmup": .warmUp, "conditioning": .postWorkout][row.type]
            let listed = part.map { $0 == .warmUp ? session.warmUp : session.postWorkout } ?? []
            // The old app wrote a finisher as its whole line ("5-8 min: KB Swings, …"), which the built-in splits
            // into name and time: read it the same way, so it matches only the finisher with that name and time.
            let read = TrainingProtocol.finisher(row.name)
            guard let part, let done = listed.first(where: { $0.name == row.name || $0 == read }) else {
                drop(.protocolNotInSession)
                continue
            }
            if !ticked.insert(ProtocolTick(part, done.name)).inserted { drop(.repeated) }
        }
        return ticked
    }

    mutating func workoutNotes(of session: OldRecords.Session) -> WorkoutNotes {
        var written = WorkoutNotes()
        written[nil] = (session.notes ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        for note in notes[session.id] ?? [] {
            let exercise = exercises.id(of: note.exerciseID)
            let text = note.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else {
                drop(.blank)
                continue
            }
            written[exercise] = text
        }
        return written
    }

    /// Each exercise's accepted progression: the latest, when one was accepted twice.
    mutating func answers(of sessionID: String) -> [Exercise.ID: ProgressionAnswer] {
        var answers: [Exercise.ID: ProgressionAnswer] = [:]
        for row in (adjustments[sessionID] ?? []).sorted(by: { $0.createdAt < $1.createdAt }) {
            let exercise = exercises.id(of: row.exerciseID)
            guard row.newPounds > 0, row.newPounds < Self.poundsLimit else {
                drop(.outsideTable)
                continue
            }
            if answers[exercise] != nil { drop(.repeated) }
            let direction: Progression.Direction = row.reason == "easy" ? .stepUp : .stepDown
            answers[exercise] = ProgressionAnswer(Progression(direction: direction, pounds: row.newPounds), taken: true)
        }
        return answers
    }

    /// The exercises logged in a workout that its week's plan (`planned`, as the workout is drawn) leaves out: the
    /// old app's Add exercise (`set_logs.is_adhoc`; it had no swap), each the workout's change as the live Add
    /// exercise keeps it, so Session detail, its set counts and History draw it. In the order first done, each
    /// planned as it was done.
    static func added(to planned: [ExerciseSlot<PlannedExercise>], from logged: [LoggedSet]) -> [WorkoutChange] {
        let planned = Set(planned.flatMap(\.members).map(\.exercise.id))
        let unplanned = Dictionary(grouping: logged.filter { !planned.contains($0.exerciseID) }, by: \.exerciseID)
        func firstDone(_ sets: [LoggedSet]) -> Date { sets.compactMap(\.loggedAt).min() ?? .distantFuture }
        return unplanned.sorted { (firstDone($0.value), $0.key) < (firstDone($1.value), $1.key) }.map { id, sets in
            let done = LastTime(sets: Dictionary(sets.map { ($0.number, $0.values) }) { first, _ in first }, rpe: nil)
            return WorkoutChange(exerciseID: id, replaces: nil, plan: WorkoutChange.Plan(last: done))
        }
    }
}
