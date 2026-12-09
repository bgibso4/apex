import Core
import Foundation

/// Old runs of programs this build does not have (Ben, 2026-12-09, issue 234: "Functional Athlete v2" brought over,
/// not left out): each session a workout without a program (plan 2026-12-04-workout-without-a-program), by the
/// rules a program's session follows, less what only a program gives it: a week, a session, its protocols.
extension Fitting {
    /// The program here an old program row is of, by its bundled id or its name; none for one this build lacks.
    func program(of row: OldRecords.Program) -> Program? {
        OldIDs.program(bundledID: row.bundledID, name: row.name).flatMap { id in programs.first { $0.id == id } }
    }

    /// The old program rows started, not sample data, of a program this build does not have, with the day each
    /// was started.
    var notHere: [(row: OldRecords.Program, day: Day)] {
        old.programs.compactMap { row in
            guard !row.isSample, let day = row.activatedOn.flatMap(Day.init(iso:)), program(of: row) == nil else {
                return nil
            }
            return (row, day)
        }
    }

    /// The workouts, oldest first, and each old program's name with how many of its workouts came over. A run
    /// that brought none is still named, left out, so Ben knows which it was: its sessions are then counted only
    /// as what it held, as before, never also by their own reasons.
    mutating func withoutProgram() -> (workouts: [WorkoutRecord], from: [String: Int]) {
        let sessions = Dictionary(grouping: old.sessions.filter { !$0.isSample }, by: \.programID)
        var workouts: [WorkoutRecord] = []
        var from: [String: Int] = [:]
        for (row, day) in notHere {
            let held = sessions[row.id] ?? []
            // No week or session, so none is done twice: every one that holds a workout comes over. Fitted on a
            // copy, kept only when something came over, so a run that brought nothing counts its sessions once.
            var trial = self
            let kept = held.compactMap { trial.candidate($0, place: nil, planned: .withoutProgram, plan: []) }
            guard !kept.isEmpty else {
                drop(.withWhatHeldIt, held.map { 1 + self.held(by: $0.id) }.reduce(0, +))
                let last = row.completedOn.flatMap(Day.init(iso:)) ?? held.compactMap { Day(iso: $0.date) }.max()
                drop(
                    .programNotHere(
                        CarryOverReport.LeftOutRun(
                            name: row.name, firstDay: day, lastDay: max(last ?? day, day), sessions: held.count)))
                continue
            }
            self = trial
            kept.forEach { weigh($0) }
            from[row.name, default: 0] += kept.count
            workouts += kept.map(\.record)
        }
        return (workouts.sorted { $0.startedAt < $1.startedAt }, from)
    }
}
