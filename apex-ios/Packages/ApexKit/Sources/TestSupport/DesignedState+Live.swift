import Core
import Foundation
import ScreenModels
import Store
import Training

extension DesignedState {
    /// What the state's mock shows of the live workout: its part, and the card or sheet it has open; for Workout
    /// complete, Finish.
    @MainActor func show(on live: LiveWorkoutModel) {
        showAddExercise(on: live)
        showSwap(on: live)
        if let opened = openedExercise {
            live.show(.exercises)
            live.open(opened)
        }
        switch self {
        case .liveExercises, .liveAllLogged: live.show(.exercises)
        case .livePostWorkout: live.show(.postWorkout)
        case .liveWarmUpSteps: live.toggleSteps(of: "Ankle Protocol", in: .warmUp)
        case .liveSetEditor, .liveSetEditorKilograms:
            live.show(.exercises)
            live.edit("barbell-row", set: 1)
        case .liveTimeEditor: live.edit("suitcase-carry", set: 1)
        case .liveEditSets: live.editSets()
        case .liveComplete, .liveCompleteKilograms, .sessionRead, .sessionReadKilograms, .sessionEdit,
            .sessionEditKilograms:
            live.confirmFinish()
        case .liveSkip:
            // The demo's Skip sheet: Finish workout on the last part, with five exercises not logged.
            live.show(.postWorkout)
            live.askToFinish()
        default: break
        }
    }

    /// The card the state's mock has open on the Exercises part, by its exercise. The demo's Effort slider is
    /// Barbell Row rated and still open, before the slider is let go; its prompt jump, rated 6 and asking.
    private var openedExercise: Exercise.ID? {
        switch self {
        case .liveTimed, .liveTimeEditor: "suitcase-carry"
        case .liveFailure: "plank"
        case .liveRPE, .livePrompt, .liveKilograms, .liveEditSets: "barbell-row"
        case .liveSupersetMember: "plyo-push-up"
        case .liveSupersetHold: "copenhagen-plank"
        default: nil
        }
    }
}

// Session detail's states: the live demo's workout, finished and opened from History.
extension DesignedState {
    /// When the demo's finished Upper Strength · Heavy Pull started: 7:02 on the day the mocks are drawn on. Workout
    /// complete's, Session detail's and Home's evening card's.
    static let demosSessionStart = Date(timeIntervalSince1970: 1_787_209_320)  // 2026-08-20T07:02:00Z

    /// The workout finished and Done, then its History row tapped from Home.
    @MainActor func openSession(in app: AppModel) {
        app.workout.done()
        app.selectedTab = .home
        app.home.openHistory()
        guard case .history(let history) = app.home.path.last, case .groups(let groups) = history.content,
            let row = groups.first?.cards.first?.rows.first
        else { fatalError("The fixture workout is not in History") }
        history.open(row)
        guard case .sessionDetail(let detail) = app.home.path.last else { fatalError("Session detail did not open") }
        Self.writeTheDemosNotes(on: detail)
        if self == .sessionEdit || self == .sessionEditKilograms { detail.startEditing() }
    }

    /// The demo's notes (`app/session.dc.html`), written as Edit session writes them: the workout's, Weighted
    /// Pull-up's and Overhead Press's.
    @MainActor private static func writeTheDemosNotes(on detail: SessionDetailModel) {
        detail.startEditing()
        detail.draft?.notes[nil] = "Left shoulder a bit tight on pull-ups. Gym was busy, rested longer between rows."
        detail.draft?.notes["weighted-pull-up"] = "Grip gave out on the last set. Chalk next time."
        detail.draft?.notes["overhead-press"] = "Belt on for all three."
        detail.save()
        guard detail.draft == nil, detail.failure == nil else { fatalError("The fixture's notes were not saved") }
    }

    /// The demo's Avg RPE on Workout complete, 8.0: Weighted Pull-up 9, Overhead Press 8 and Hammer Curl 8, beside
    /// Barbell Row 8, Plyo Push-up 7 and Copenhagen Plank 8.
    static func rateAsTheDemo(in store: Store) throws {
        for (id, rpe) in [("weighted-pull-up", 9), ("overhead-press", 8), ("hammer-curl", 8)] {
            try store.rate(exerciseID: id, rpe: rpe)
        }
    }
}

extension DesignedState {
    /// A live or Session detail state's Weight setting, and for Session detail the demo's run that day, 3.1 mi in
    /// 28 min, which That day draws (Session Detail Demo `:22`).
    func setUp(_ store: Store, isSession: Bool) throws {
        if isKilograms { try store.setWeightUnit(.kilograms) }
        if isSession {
            try store.saveRun(LoggedRun(day: .mockToday, meters: Measures.meters(3.1, in: .miles), seconds: 28 * 60))
        }
    }
}
