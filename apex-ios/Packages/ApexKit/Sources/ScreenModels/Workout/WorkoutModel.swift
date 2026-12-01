import Core
import Observation
import Training

/// The Workout tab at rest: this week of the run the app is on, the day picked on its strip, and that day's
/// session laid out. It shows the run Programs' one read found, as Home does, so the two tabs never disagree.
/// Design: workout-decisions, "Workout tab at rest: where it stands"; workout-notes, "The Workout tab at rest".
@Observable public final class WorkoutModel {
    /// The day picked on the strip, with the day it was picked on and the run it was picked in. A pick lasts the
    /// day it was made, and the tab opens on today again the next (workout-notes: "The tab opens on today"); it
    /// is of that run, and a program started the same day opens on today too.
    private var pick: Pick?
    /// The est. 1RMs, or the failure of their read: a main lift's row plans its weight from one.
    private var maxes: Loaded<[Exercise.ID: Double]>
    private let programs: ProgramsModel

    /// Opens Programs. The app sets it: Programs is pushed over Home, and this tab does not know the others.
    var choosePrograms: () -> Void = {}
    /// Resumes the run, as Home's paused card does. The app sets it.
    var resume: () -> Void = {}
    /// Reads the app's data again. The app sets it: the read is one for every tab.
    var readAgain: () -> Void = {}

    public init(programs: ProgramsModel) {
        self.programs = programs
        maxes = programs.estimatedMaxes()
    }

    /// What the tab shows, or the failure of the read it comes from. Never "no program" without a read that found
    /// none, and never a week whose main lifts have lost their weights to a read that failed. The cards that show
    /// no day read no est. 1RM, so a failed read of those takes none of them away.
    public var content: Loaded<WorkoutContent> {
        switch programs.activeCard {
        case .failed(let failure):
            return .failed(failure)
        case .loaded(let card):
            guard card != nil, let progress = programs.activeProgress else {
                return .loaded(
                    WorkoutContent(
                        subheader: nil, body: .card(.noProgram(eyebrow: programs.lastEnded?.line), .choosePrograms)))
            }
            let planned = progress.planned
            // Which card, and that paused comes before finished, is Today's own rule on Home.
            switch TodayCard(progress, planned: planned) {
            case .paused(let card):
                return .loaded(WorkoutContent(subheader: progress.subheader, body: .card(card, .resume)))
            case .upNext(let card):
                return .loaded(WorkoutContent(subheader: progress.subheader, body: .card(card, .choosePrograms)))
            case .workout, .rest:
                return maxes.map { maxes in
                    let week = WorkoutWeek(progress, planned: planned, picked: pickedDay(in: progress), maxes: maxes)
                    return WorkoutContent(subheader: progress.subheader, body: .week(week))
                }
            }
        }
    }

    /// A day of the strip: shows it. Rest days included (workout-decisions turn 3: "every day tappable").
    public func pick(_ day: Day) {
        guard let progress = programs.activeProgress else { return }
        pick = Pick(day: day, madeOn: progress.today, run: progress.run)
    }

    /// Puts the tab on today. Home's Start Workout and Preview session land here (home-decisions 4c).
    public func showToday() {
        pick = nil
    }

    /// The button of the tab's one card, when it shows a card and no day.
    public func act(_ action: WorkoutAction) {
        switch action {
        case .choosePrograms: choosePrograms()
        case .resume: resume()
        }
    }

    /// Start Workout and Do this today. They start nothing yet: the live workout is the next segment's
    /// (roadmap, 5), and until then the button is drawn and a tap does nothing.
    public func start() {}

    /// The tab appeared: the app reads again, the day and the run with it.
    public func appeared() {
        readAgain()
    }

    /// Reads the est. 1RMs again. The app calls it after the read of the run.
    func refresh() {
        maxes = programs.estimatedMaxes()
    }

    private func pickedDay(in progress: RunProgress) -> Day? {
        guard let pick, pick.madeOn == progress.today, pick.run.isSameRun(as: progress.run) else { return nil }
        return pick.day
    }

    /// A day picked on the strip.
    private struct Pick {
        let day: Day
        let madeOn: Day
        let run: ProgramRun
    }
}
