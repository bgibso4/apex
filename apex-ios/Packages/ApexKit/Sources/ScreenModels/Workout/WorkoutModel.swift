import Core
import Observation
import Training

/// The Workout tab at rest: this week of the run the app is on, the day picked on its strip, and that day's
/// session laid out. It shows the run Programs' one read found, as Home does, so the two tabs never disagree.
/// Design: workout-decisions, "Workout tab at rest: where it stands"; workout-notes, "The Workout tab at rest".
@Observable public final class WorkoutModel {
    /// The day picked on the strip, and the day it was picked on: a pick lasts the day it was made, and the tab
    /// opens on today again the next (workout-notes: "The tab opens on today").
    private var pick: (day: Day, madeOn: Day)?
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
    /// none, and never a week whose main lifts have lost their weights to a read that failed.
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
            return maxes.map { WorkoutContent(progress, picked: pickedDay(on: progress.today), maxes: $0) }
        }
    }

    /// A day of the strip: shows it. Rest days included (workout-decisions turn 3: "every day tappable").
    public func pick(_ day: Day) {
        guard let today = programs.activeProgress?.today else { return }
        pick = (day, today)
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

    private func pickedDay(on today: Day) -> Day? {
        guard let pick, pick.madeOn == today else { return nil }
        return pick.day
    }
}

nonisolated extension WorkoutContent {
    /// The tab for the run `progress` is of. A paused run and one past its last week show Home's card for them and
    /// no day: nothing is due while paused, and nothing is left to train once the run is done.
    fileprivate init(_ progress: RunProgress, picked: Day?, maxes: [Exercise.ID: Double]) {
        let subheader = progress.subheader
        // Which of the two it is, and that paused comes first, is Today's own rule on Home.
        switch TodayCard(progress, planned: progress.planned) {
        case .paused(let card):
            self.init(subheader: subheader, body: .card(card, .resume))
        case .upNext(let card):
            self.init(subheader: subheader, body: .card(card, .choosePrograms))
        case .workout, .rest:
            self.init(subheader: subheader, body: .week(WorkoutWeek(progress, picked: picked, maxes: maxes)))
        }
    }
}
