import Core
import Foundation
import ScreenModels
import Store
import Training

// The other screens' states: the Workout tab at rest, and a program's two screens.
extension DesignedState {
    /// The Workout demo: the Workout tab, with Pillars in week 3 of 11 and the overview demo's est. 1RMs stored,
    /// so a main lift's row plans its weight.
    @MainActor func workoutTab() -> AppModel {
        switch self {
        case .workoutNoProgram:
            // The demo's `No program` switch: Pillars, ended on the day the mocks are drawn on.
            return AppModel(
                selectedTab: .workout,
                home: HomeModel(programs: .samples(run: .pillars, endedOn: .mockToday, today: .mockToday)))
        case .workoutRestDay:
            // The demo's `Rest day today` switch: the Wednesday before the day the mocks are drawn on, Monday's and
            // Tuesday's sessions done and its run of 3.4 mi in 32 min logged today (the demo's `rest` and `RUN`).
            return pillarsWorkout(today: .mockRestDay) { store in
                try Self.done(in: store, before: .mockRestDay)
                try store.saveRun(
                    LoggedRun(day: .mockRestDay, meters: Measures.meters(3.4, in: .miles), seconds: 32 * 60))
            }
        case .workoutOtherDay:
            // The demo after a tap on F: Friday, the day after the mocks' day.
            let app = pillarsWorkout(today: .mockToday)
            app.workout.pick(Day.mockToday.adding(days: 1))
            return app
        default:
            // The demo as it opens: Thursday, today's session.
            return pillarsWorkout(today: .mockToday)
        }
    }

    @MainActor private func pillarsWorkout(today: Day, logged: (Store) throws -> Void = { _ in }) -> AppModel {
        AppModel(
            selectedTab: .workout,
            home: HomeModel(
                programs: .samples(
                    run: .pillars, maxes: Program.overviewSampleMaxes, today: today, workout: logged)))
    }

    /// Puts Summit's preview where this state's mock has it: on its tab, with its sheet open.
    @MainActor func arrange(_ preview: ProgramPreviewModel) {
        switch self {
        case .previewProgression:
            preview.content.tab = .progression
        case .previewLift:
            preview.content.tab = .progression
            preview.content.open(lift: "back-squat")
        case .previewBlock:
            preview.content.tab = .progression
            preview.content.open(block: 0)
        // e4a: Start tapped with Overhead Press's est. 1RM missing, the mock's 135 typed.
        case .previewStartAsks:
            preview.start()
            preview.asking?.draft = "135"
        default:
            break
        }
    }

    /// The preview demo: Summit, opened from Programs with no program active, and the demo's est. 1RMs stored.
    /// `arrange` puts the preview where the state's mock has it.
    @MainActor func summitPreview(_ arrange: (ProgramPreviewModel) -> Void) -> AppModel {
        let home = HomeModel(
            // e4a's Start asks for Overhead Press: its est. 1RM is left out.
            programs: .samples(
                maxes: self == .previewStartAsks
                    ? Program.sampleMaxes.filter { $0.key != "overhead-press" } : Program.sampleMaxes,
                today: .mockToday),
            path: [.programs]
        )
        home.open(program: "summit")
        guard case .preview(let preview) = home.path.last else {
            fatalError("The fixture preview of Summit did not open: \(home.path)")
        }
        arrange(preview)
        return AppModel(home: home)
    }
}
