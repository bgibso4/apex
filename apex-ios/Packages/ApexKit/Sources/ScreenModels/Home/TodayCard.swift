import Core
import Training

/// The card in Today's place on Home, with a program active. Design: home-decisions, the Locked table ("Today card
/// header") and turns 13b, 13f and 20; APEX README, Program actions (the paused card "in Today's place").
public nonisolated enum TodayCard: Equatable, Sendable {
    /// A workout is open: Resume, whatever the day and whatever the run otherwise says (rule taken 1, segment 7's
    /// plan). The Workout tab shows that workout live; Home says the same.
    case resume(ResumeCard)
    /// The run plans a session today.
    case workout(ActionCard)
    /// It plans none.
    case rest(RestDayCard)
    /// The run is paused: nothing is due, whatever the day.
    case paused(ActionCard)
    /// The run is past its last week: the way to the next program.
    case upNext(ActionCard)

    /// Today in the run `progress` is of, which plans `planned`: its sessions by the day each is on, with `open`
    /// the workout in progress, if one is. An open workout comes first; then a paused run is paused before it is
    /// anything else: a day past an open pause is never worked out.
    init(_ progress: RunProgress, planned: [Day: [RunSession]], open: WorkoutRecord? = nil) {
        if let open, let session = progress.program.sessions.first(where: { $0.id == open.sessionID }) {
            self = .resume(ResumeCard(open, of: session, in: progress.program))
        } else if let paused = PausedCard(progress) {
            self = .paused(.paused(paused))
        } else if progress.isFinished {
            self = .upNext(.upNext)
        } else if let sessions = planned[progress.today] {
            self = .workout(.workout(sessions.map(\.session), on: progress.today))
        } else {
            self = .rest(RestDayCard(on: progress.today, planned: planned))
        }
    }
}
