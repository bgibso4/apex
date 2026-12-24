import Core
import Foundation
import Training

/// A finished workout as History knows it: its program and run, its session, what it holds, and its numbers as
/// Workout complete said them (`WorkoutSummary`: the same sets and PRs, from the same rule).
public nonisolated struct HistoryEntry: Equatable, Sendable {
    /// Its program and run. Nil for a workout without a program (plan 2026-12-04-workout-without-a-program).
    public let ofRun: HistoryRun?
    /// `Program.Session.withoutProgram` without one.
    public let session: Program.Session
    public let record: WorkoutRecord
    public let summary: WorkoutSummary
    /// Done on another day than the run planned it (APEX README, "Week circles": the grey Moved tag; History 9b).
    /// A session a pause left undated is never moved.
    public let isMoved: Bool
    /// The session's exercises with a set logged, in its order: what the search, Body part and Exercise match.
    public let trained: [Exercise]

    /// The day it counts for (`WorkoutRecord.day`).
    public var day: Day { record.day }

    /// A workout of a program or a session this build does not have: shown as the read's failure, as the rest of
    /// the app shows a run it cannot place.
    struct NotInThisBuild: Error, CustomStringConvertible {
        let description: String
    }

    /// Every workout of `history`, of a run or not, newest first. Each one's PRs are judged against every workout
    /// before it, of any run or none (`LiftHistory`, as the live workout judges them against the store's read).
    /// `catalog` names an exercise its program does not hold as Ben edited it (issue 449).
    static func entries(
        of history: WorkoutHistory, programs: [Program], catalog: ExerciseCatalog = .unedited
    ) throws -> [Self] {
        let ofRuns = try history.runs.flatMap { run in
            let program = try Self.program(of: run.run, among: programs)
            let ofRun = HistoryRun(id: run.id, program: program, run: run.run)
            return run.workouts.map { (ofRun: Optional(ofRun), record: $0) }
        }
        let workouts = (ofRuns + history.withoutProgram.map { (ofRun: nil, record: $0) })
            .sorted { $0.record.startedAt < $1.record.startedAt }
        var histories: [Exercise.ID: LiftHistory] = [:]
        var entries: [Self] = []
        for (ofRun, record) in workouts {
            let session = try Self.session(of: record, in: ofRun?.program)
            guard
                let summary = WorkoutSummary(
                    program: ofRun?.program, session: session, record: record, histories: histories, catalog: catalog)
            else { throw NotInThisBuild(description: "A workout in History is not finished") }
            let logged = Dictionary(grouping: record.sets.filter(\.isLogged), by: \.exerciseID)
            entries.append(
                Self(
                    ofRun: ofRun,
                    session: session,
                    record: record,
                    summary: summary,
                    isMoved: ofRun.flatMap { Self.planned(record, of: $0.program, in: $0.run) }.map { $0 != record.day }
                        ?? false,
                    trained: (session.exercises.map(\.exercise) + summary.swapped.map(\.exercise)
                        + summary.added.map(\.exercise))
                        .filter { logged[$0.id] != nil }
                ))
            for (exerciseID, sets) in logged {
                histories[exerciseID] = histories[exerciseID].map { $0.adding(sets) } ?? LiftHistory.of(sets)
            }
        }
        return entries.reversed()
    }

    /// `run`'s program, among `programs`.
    private static func program(of run: ProgramRun, among programs: [Program]) throws -> Program {
        guard let program = programs.first(where: { $0.id == run.programID }) else {
            throw NotInThisBuild(description: "A workout is of a program this build does not have: \(run.programID)")
        }
        return program
    }

    /// The session `record` did of `program`; `Program.Session.withoutProgram` for a workout without one.
    private static func session(of record: WorkoutRecord, in program: Program?) throws -> Program.Session {
        guard let program else { return .withoutProgram }
        guard let place = record.place, let session = program.sessions.first(where: { $0.id == place.sessionID })
        else {
            throw NotInThisBuild(
                description:
                    "A workout is of a session \(program.name) does not have: \(record.place?.sessionID ?? "none")")
        }
        return session
    }

    /// The day the run plans `record`'s session in its week. A pause never moves a session done by the day it began
    /// (`ProgramRun.done`): done, then paused that evening and resumed later, it stays where it was. Nil when a
    /// pause leaves it undated.
    private static func planned(_ record: WorkoutRecord, of program: Program, in run: ProgramRun) -> Day? {
        guard let place = record.place else { return nil }
        return run.sessions(inWeek: place.week, of: program).first { $0.session.id == place.sessionID }?.day
    }
}
