import Core
import Training

/// The card in Today's place on Home, with a program active. Design: home-decisions, the Locked table ("Today card
/// header") and turns 13b, 13f and 20; APEX README, Program actions (the paused card "in Today's place").
public nonisolated enum TodayCard: Equatable, Sendable {
    /// A workout is open: Resume, whatever the day and whatever the run otherwise says (rule taken 1, segment 7's
    /// plan). The Workout tab shows that workout live; Home says the same.
    case resume(ResumeCard)
    /// A workout of the run was finished today and nothing dated today is left to do: the earned card that opens
    /// it (Home Explorations 13c).
    case evening(EveningCard)
    /// The run plans a session today.
    case workout(ActionCard)
    /// It plans none.
    case rest(RestDayCard)
    /// The run is paused: nothing is due, whatever the day.
    case paused(ActionCard)
    /// The run is past its last week: the way to the next program.
    case upNext(ActionCard)

    /// Today in the run `progress` is of, which plans `planned`: its sessions by the day each is on, with `open`
    /// the workout in progress, if one is, and `finished` the run's finished workouts with their numbers, newest
    /// first (empty when not read). An open workout comes first, of the run's session or of no program; then a
    /// paused run is paused before it is anything else: a day past an open pause is never worked out.
    init(
        _ progress: RunProgress,
        planned: [Day: [RunSession]],
        open: WorkoutRecord? = nil,
        finished: [HistoryEntry] = []
    ) {
        if let open, open.place == nil {
            self = .resume(ResumeCard(open, of: .withoutProgram, in: nil))
        } else if let open, let session = progress.program.sessions.first(where: { $0.id == open.place?.sessionID }) {
            self = .resume(ResumeCard(open, of: session, in: progress.program))
        } else if let paused = PausedCard(progress) {
            self = .paused(.paused(paused))
        } else if progress.isFinished {
            self = .upNext(.upNext)
        } else if let evening = Self.evening(progress, planned: planned, finished: finished) {
            self = .evening(evening)
        } else if let sessions = planned[progress.today] {
            self = .workout(.workout(sessions.map(\.session), on: progress.today))
        } else {
            self = .rest(RestDayCard(on: progress.today, planned: planned))
        }
    }

    /// The later workout of the run finished today, once every session dated today is done, whenever it was done
    /// (segment 7's plan, rule taken 5): two today with one done keeps the other's card. Midnight ends it.
    private static func evening(
        _ progress: RunProgress, planned: [Day: [RunSession]], finished: [HistoryEntry]
    ) -> EveningCard? {
        let today = progress.today
        let due = planned[today] ?? []
        guard due.allSatisfy({ progress.workout(doing: $0.session, inWeek: $0.week) != nil }) else { return nil }
        return finished.first { $0.day == today }.flatMap(EveningCard.init)
    }
}
