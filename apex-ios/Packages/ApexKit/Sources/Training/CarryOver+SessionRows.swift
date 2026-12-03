import Core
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
            guard let exercise = OldIDs.exercises[set.exerciseID] else {
                drop(.exerciseNotHere(set.exerciseID))
                continue
            }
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
            guard let part, listed.contains(where: { $0.name == row.name }) else {
                drop(.protocolNotInSession)
                continue
            }
            if !ticked.insert(ProtocolTick(part, row.name)).inserted { drop(.repeated) }
        }
        return ticked
    }

    mutating func workoutNotes(of session: OldRecords.Session) -> WorkoutNotes {
        var written = WorkoutNotes()
        written[nil] = session.notes ?? ""
        for note in notes[session.id] ?? [] {
            guard let exercise = OldIDs.exercises[note.exerciseID] else {
                drop(.exerciseNotHere(note.exerciseID))
                continue
            }
            guard !note.text.allSatisfy(\.isWhitespace) else {
                drop(.blank)
                continue
            }
            written[exercise] = note.text
        }
        return written
    }

    /// Each exercise's accepted progression: the latest, when one was accepted twice.
    mutating func answers(of sessionID: String) -> [Exercise.ID: ProgressionAnswer] {
        var answers: [Exercise.ID: ProgressionAnswer] = [:]
        for row in (adjustments[sessionID] ?? []).sorted(by: { $0.createdAt < $1.createdAt }) {
            guard let exercise = OldIDs.exercises[row.exerciseID] else {
                drop(.exerciseNotHere(row.exerciseID))
                continue
            }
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
}
