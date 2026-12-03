import Core
import Foundation
import ScreenModels
import Store
import Training

// The program overview's designed states: Pillars in week 3 of 11, opened from Home's card, with its tab, sheet or
// menu where each state's mock has it.
extension DesignedState {
    /// The overview demo: Pillars in week 3 of 11, opened from Home's card, and the demo's est. 1RMs stored.
    /// `pausedOn` is the day the run was paused, for the demo's paused state. `arrange` puts the overview where the
    /// state's mock has it. Block's state logs the sets and ratings its So far counts; Accessories' the same, for
    /// Barbell Row's weights.
    @MainActor func pillarsOverview(
        pausedOn: Day? = nil,
        _ arrange: (ProgramOverviewModel) -> Void
    ) -> AppModel {
        let logging: Logging =
            if self == .overviewBlock || self == .overviewAccessories {
                { try Self.logAsTheBlockDemo(in: $0, week: $1, session: $2, at: $3) }
            } else {
                { _, _, _, _ in }
            }
        let home = HomeModel(
            programs: .samples(
                run: .pillars, pausedOn: pausedOn, maxes: Program.overviewSampleMaxes, today: .mockToday
            ) { store in
                // Every session before today done, as the demo checks each one (Ben, 2026-12-01: the check is
                // for a session done).
                try Self.done(in: store, logging: logging)
                if self == .overviewProgressionKilograms { try store.setWeightUnit(.kilograms) }
            })
        home.openOverview()
        guard case .overview(let overview) = home.path.last else {
            fatalError("The fixture overview of Pillars did not open: \(home.path)")
        }
        arrange(overview)
        return AppModel(home: home)
    }

    /// Puts Pillars' overview where this state's mock has it: on its tab, with its sheet open.
    @MainActor func arrange(_ overview: ProgramOverviewModel) {
        switch self {
        case .overviewProgression, .overviewProgressionKilograms:
            overview.content.tab = .progression
        case .overviewLift:
            overview.content.tab = .progression
            overview.content.open(lift: "back-squat")
        case .overviewBlock:
            // Hypertrophy, the block the run is in: its So far above The plan (the demo's "12 / 25 · 7.6 · 3").
            overview.content.tab = .progression
            overview.content.open(block: 0)
        case .overviewAccessories:
            // Progression's Accessories row opened (overview-decisions 10b): Barbell Row at 145 lb, up 10 since week 1.
            overview.content.tab = .progression
            overview.content.openAccessories()
        case .overviewSchedule:
            // The overview demo after ••• › Change schedule: the sheet, on the day the run's weeks open on.
            overview.changeSchedule()
        case .sessionPreview:
            // The Calendar demo's preview of today's session (calendar-decisions 8a), which a session's row in
            // the overview opens too: Thursday's, the third session of week 3.
            overview.content.open(session: SessionLine.ID(week: 3, index: 2))
        default:
            break
        }
    }

    /// The overview demo's So far for Hypertrophy, "7.6" Avg RPE and "3" PRs, over every session before today done:
    /// Back Squat in weeks 1 to 3 at 185, 195 and 205 × 5 (two PRs), rated 8 each; Barbell Row in weeks 1 to 3 at
    /// 135, 145 and 145 × 8 (one PR), rated 7 in weeks 1 and 2. Five workouts rated: (8 + 8 + 8 + 7 + 7) ÷ 5.
    private static func logAsTheBlockDemo(
        in store: Store, week: Int, session: Program.Session, at start: Date
    ) throws {
        let lifts = [
            "lower-strength-squat": DemoLift(
                exercise: "back-squat", pounds: [185, 195, 205], reps: 5, rpe: [8, 8, 8]),
            "upper-strength-heavy-pull": DemoLift(
                exercise: "barbell-row", pounds: [135, 145, 145], reps: 8, rpe: [7, 7, nil]),
        ]
        guard let lift = lifts[session.id], lift.pounds.indices.contains(week - 1) else { return }
        guard
            let sets = Program.samples[0].planned(session, inWeek: week).flatMap(\.members)
                .first(where: { $0.exercise.id == lift.exercise })?.sets
        else { fatalError("The fixture's \(session.id) has no \(lift.exercise)") }
        let values = SetValues(pounds: lift.pounds[week - 1], reps: lift.reps)
        for number in 1...sets {
            try store.logSet(exerciseID: lift.exercise, number: number, values: values, at: start, in: .gmt)
        }
        if let rpe = lift.rpe[week - 1] {
            try store.rate(exerciseID: lift.exercise, rpe: rpe)
        }
    }

    /// One lift the block demo logs: its weight and rating in each week, from week 1.
    private struct DemoLift {
        let exercise: Exercise.ID
        let pounds: [Double]
        let reps: Int
        let rpe: [Int?]
    }
}
