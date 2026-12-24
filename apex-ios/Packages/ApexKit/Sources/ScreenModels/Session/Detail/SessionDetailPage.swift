import Core
import Foundation
import Training

/// Session detail's read page, as words: the date for the bar, the top card, That day, the exercises and the
/// protocols. Design: session-decisions, Locked; the Session Detail Demo's read page.
public nonisolated struct SessionDetailPage: Equatable, Sendable {
    /// Recovery · Sleep · Strain on the workout's day, each "—" when the source has none (10b: dashes).
    public struct ThatDay: Equatable, Sendable {
        public let recovery: String
        public let sleep: String
        public let strain: String

        /// No recovery that day, but a run: the card shows, each third "—" (10b).
        static let undated = Self(
            recovery: RunProgress.undated, sleep: RunProgress.undated, strain: RunProgress.undated)

        private init(recovery: String, sleep: String, strain: String) {
            self.recovery = recovery
            self.sleep = sleep
            self.strain = strain
        }

        /// `report`'s numbers for `day`. Calendar's day card says them too.
        init(_ report: RecoveryReport, on day: Day) {
            let score = report.days.last { $0.day == day }?.percent
            recovery = score.map(RecoveryReport.shown(percent:)) ?? RunProgress.undated
            sleep = report.sleep.map(RecoveryReport.shown(percent:)) ?? RunProgress.undated
            strain = report.strain.map(RecoveryReport.shown(strain:)) ?? RunProgress.undated
        }
    }

    /// "Thu, Aug 20": the bar's title and the page's large one (turn 1).
    public let title: String
    /// The top card: eyebrow, session name, the time range and Time · PRs · Sets · Avg RPE, from the same value
    /// Workout complete draws (APEX README, "Workout complete": "Session detail's top card"); its `records` are the
    /// PRs section after That day, Workout complete's own (Ben, 2026-12-01).
    public let heading: WorkoutComplete
    /// Nil when there is nothing to show: no recovery that day and no run. A run with no recovery: dashes (10b).
    public let thatDay: ThatDay?
    /// The day's runs, one row each under That day's thirds, when this is the day's first workout (`CardioFold`;
    /// Session Detail Demo `:22`).
    public let cardio: [CardioLine]
    /// The workout's own note, under Notes; nil hides the section (the demo's `d_hasWnote`).
    public let note: String?
    /// Each exercise with a set logged, in the session's order, its weights in the Weight setting: shown, and in
    /// Edit session's form typed (issue 262, 4).
    public let exercises: [SessionExerciseCard]
    /// Empty for a session with none: the section is hidden (10b).
    public let protocols: [SessionProtocolGroup]
    /// "4 of 5": the protocols done, at the section's right.
    public let protocolCount: String
    /// "Delete Upper Strength · Heavy Pull on Thu, Aug 20? This can’t be undone."
    public let deleteMessage: String

    init?(
        program: Program?,
        session: Program.Session,
        workout: FinishedWorkout,
        catalog: ExerciseCatalog,
        recovery: RecoveryReport?,
        runs: [LoggedRun],
        measures: Measures
    ) {
        let record = workout.record
        guard
            let heading = WorkoutComplete(
                program: program,
                session: session,
                record: record,
                histories: workout.histories,
                catalog: catalog,
                measures: measures)
        else { return nil }
        title = record.day.weekdayMonthAndDay
        self.heading = heading
        cardio = runs.map { CardioLine($0, measures: measures) }
        thatDay = recovery.map { ThatDay($0, on: record.day) } ?? (runs.isEmpty ? nil : .undated)
        let live = LiveWorkout(
            program: program,
            session: session,
            record: record,
            maxes: [:],
            histories: workout.histories,
            catalog: catalog
        )
        note = record.notes.read(nil)
        let started = live.exercises.filter(\.isStarted)
        exercises = started.map {
            SessionExerciseCard(
                $0, isPlanned: program != nil, note: record.notes.read($0.planned.exercise.id), measures)
        }
        let groups: [(ProtocolPart, [TrainingProtocol])] = [
            (.warmUp, session.warmUp), (.postWorkout, session.postWorkout),
        ]
        protocols = groups.filter { !$0.1.isEmpty }.map { part, list in
            SessionProtocolGroup(part, list, ticked: record.ticked)
        }
        let items = protocols.flatMap(\.items)
        protocolCount = "\(items.filter(\.isDone).count) of \(items.count)"
        deleteMessage = "Delete \(session.name) on \(title)? This can’t be undone."
    }
}
