import Core
import Foundation
import Training

/// A finished workout as History knows it: its program and run, its session, what it holds, and its numbers as
/// Workout complete said them (`WorkoutSummary`: the same sets and PRs, from the same rule).
public nonisolated struct HistoryEntry: Equatable, Sendable {
    public let program: Program
    public let run: ProgramRun
    /// The run's stored id (`RunHistory.id`): what History groups by.
    let runID: String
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

    /// Every workout of `runs`, newest first. Each one's PRs are judged against every workout before it, of any
    /// run (`LiftHistory`, as the live workout judges them against the store's read).
    static func entries(of runs: [RunHistory], programs: [Program]) throws -> [Self] {
        let workouts = runs.flatMap { history in history.workouts.map { (run: history, record: $0) } }
            .sorted { $0.record.startedAt < $1.record.startedAt }
        var histories: [Exercise.ID: LiftHistory] = [:]
        var entries: [Self] = []
        for (history, record) in workouts {
            let run = history.run
            guard let program = programs.first(where: { $0.id == run.programID }) else {
                throw NotInThisBuild(
                    description: "A workout is of a program this build does not have: \(run.programID)")
            }
            guard let session = program.sessions.first(where: { $0.id == record.sessionID }),
                let summary = WorkoutSummary(program: program, session: session, record: record, histories: histories)
            else {
                throw NotInThisBuild(
                    description: "A workout is of a session \(program.name) does not have: \(record.sessionID)")
            }
            let logged = Dictionary(grouping: record.sets.filter(\.isLogged), by: \.exerciseID)
            entries.append(
                Self(
                    program: program,
                    run: run,
                    runID: history.id,
                    session: session,
                    record: record,
                    summary: summary,
                    isMoved: Self.planned(record, of: program, in: run).map { $0 != record.day } ?? false,
                    trained: session.exercises.map(\.exercise).filter { logged[$0.id] != nil }
                ))
            for (exerciseID, sets) in logged {
                histories[exerciseID] = histories[exerciseID].map { $0.adding(sets) } ?? LiftHistory.of(sets)
            }
        }
        return entries.reversed()
    }

    /// The day the run planned `record`'s session in its week, as the run stood when it was done: a pause that began
    /// that day or later moves what was still to come, never a session already done (done, then paused that
    /// evening and resumed later, it was not moved). Nil when a pause leaves it undated.
    private static func planned(_ record: WorkoutRecord, of program: Program, in run: ProgramRun) -> Day? {
        let then = ProgramRun(
            programID: run.programID,
            startedOn: run.startedOn,
            pauses: run.pauses.filter { $0.pausedOn < record.day },
            weekStarts: run.weekStarts
        )
        return then.sessions(inWeek: record.week, of: program).first { $0.session.id == record.sessionID }?.day
    }
}
