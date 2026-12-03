import Foundation
import Training

/// One session in a list of a week's sessions: its day, its name, and what stands at its right.
/// Design: APEX README, Program overview ("a row per session: day and date, name, length or ✓ or Today").
public nonisolated struct SessionLine: Equatable, Identifiable, Sendable {
    /// Which session of its program a line is: the week, from 1, and its place among that week's sessions in the
    /// order they are trained, from 0.
    public struct Place: Hashable, Sendable {
        public let week: Int
        public let index: Int

        package init(week: Int, index: Int) {
            self.week = week
            self.index = index
        }
    }

    public let id: Place
    /// "Mon" for a program with no run; "Mon 17" in a run; "—" while a pause leaves the session undated.
    public let day: String
    public let name: String
    /// "Today", on the day itself, while its session is not done: a row has "✓ or Today" (APEX README). No length
    /// is shown on a row of a week's list (Ben, 2026-11-30, issue 138), whatever a program states.
    public let note: String?
    /// Its day is behind: the name is drawn grey.
    public let isPast: Bool
    /// The finished workout that did it, whatever day it was done on. Nil while it is not done. A done session has
    /// the demo's ✓ at its right and opens that workout's Session detail, not its preview (Ben, 2026-12-01: "the
    /// green check marks ... for all the ones that we actually completed"; "that click should ... go to the
    /// session detail only for the completed workouts").
    public let workout: UUID?

    /// A finished workout did it: the one rule of done in a program's lists, whatever its day.
    public var isDone: Bool { workout != nil }

    package init(id: Place, day: String, name: String, note: String?, isPast: Bool, workout: UUID? = nil) {
        self.id = id
        self.day = day
        self.name = name
        self.note = note
        self.isPast = isPast
        self.workout = workout
    }
}

nonisolated extension [SessionLine] {
    /// "3 of 5": of these sessions, those a finished workout did. A week's row, This week's header and the block's
    /// row all count with it.
    var doneOfAll: String { "\(filter(\.isDone).count) of \(count)" }

    /// The same count as a share, from 0 to 1: a week's column on Home's Program card. 0 with no sessions.
    var doneShare: Double { isEmpty ? 0 : Double(filter(\.isDone).count) / Double(count) }
}

nonisolated extension SessionLine {
    /// The sessions of week `number` of the run, each on its day. One a pause leaves undated has no day to be
    /// behind or to be today: nothing is due while paused. A done one keeps its workout, and so its check, undated
    /// or not: a pause does not undo what was done.
    static func week(_ number: Int, of progress: RunProgress) -> [Self] {
        progress.run.sessions(inWeek: number, of: progress.program).enumerated().map { index, scheduled in
            let id = Place(week: number, index: index)
            let workout = progress.workout(doing: scheduled.session, inWeek: number)?.id
            guard let day = scheduled.day else {
                return Self(
                    id: id,
                    day: RunProgress.undated,
                    name: scheduled.session.name,
                    note: nil,
                    isPast: false,
                    workout: workout
                )
            }
            return Self(
                id: id,
                day: day.weekdayAndDay,
                name: scheduled.session.name,
                note: day == progress.today && workout == nil ? "Today" : nil,
                isPast: day < progress.today,
                workout: workout
            )
        }
    }

    /// The sessions of week `number` of a program with no run, from the day its week opens on, as the day tiles
    /// are drawn.
    static func week(_ number: Int, of program: Program) -> [Self] {
        program.sessionsInOrder.enumerated().map { index, session in
            Self(
                id: Place(week: number, index: index),
                day: session.weekday.short,
                name: session.name,
                note: nil,
                isPast: false
            )
        }
    }
}
