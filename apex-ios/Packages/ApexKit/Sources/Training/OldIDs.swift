import Core
import Foundation

/// The old app's ids, and this build's for the same program or exercise: the table Ben can check (carryover
/// decisions, 2026-12-01: "Old exercise names are matched to the new ones by a table you can check"). Written out by
/// hand from his definitions (`apex-rn/src/data/*.json`), by name. What it does not list has no home here, and the
/// import leaves it out and says so (`CarryOver`).
enum OldIDs {
    /// A program row's `bundled_id`.
    static let programs: [String: Program.ID] = [
        "functional-athlete": "functional-athlete",
        "functional-athlete-pillars": "pillars",
        "pillars-hypertrophy": "pillars-hypertrophy",
    ]

    /// A program row from before the old app kept a bundled id, by its name.
    static let programNames: [String: Program.ID] = [
        "Functional Athlete": "functional-athlete",
        "Functional Athlete — Pillars": "pillars",
        "Pillars — Hypertrophy": "pillars-hypertrophy",
    ]

    /// Every exercise of his definitions whose name this build has (46 of 53). Any other old exercise with sets comes
    /// over as an added exercise (`CarryOver.added`), as `agility_drills`, `broad_jump`, `curls`,
    /// `light_farmers_carry`, `nordic_curl`, `sled_push` and `tricep_dips` would, and as the real file's
    /// `jump_lunges`, `lat_pulldowns_machine` and `leg_extension` do (issue 234).
    static let exercises: [String: Exercise.ID] = [
        "back_squat": "back-squat",
        "barbell_row": "barbell-row",
        "bench_press": "bench-press",
        "box_jump": "box-jump",
        "box_jump_lateral": "one-foot-lateral-box-jump",
        "bulgarian_split_squat": "bulgarian-split-squat",
        "close_stance_smith_squat": "close-stance-smith-squat",
        "copenhagen_plank": "copenhagen-plank",
        "core_circuit": "core-circuit",
        "cossack_squat": "cossack-squat",
        "cossack_squat_bw": "cossack-squat-bw",
        "db_curls": "db-curls",
        "db_hang_high_pull": "db-hang-high-pull",
        "dips": "dips",
        "easy_run": "easy-run",
        "face_pulls": "face-pulls",
        "farmers_carry": "farmers-carry",
        "hammer_row": "hammer-row",
        "hip_abduction": "hip-abduction",
        "hip_adduction": "hip-adduction",
        "hip_flexor_curl": "hip-flexor-curl",
        "hip_ir_liftoff": "90-90-hip-ir-lift-off",
        "hip_mobility_flow": "hip-mobility-flow",
        "hip_thrust": "hip-thrust",
        "incline_bench_bb": "incline-bench-press",
        "incline_db_press": "incline-db-press",
        "kb_swings_heavy": "kb-swings-heavy",
        "landmine_explosive_row": "landmine-explosive-row",
        "landmine_rotation": "landmine-rotation",
        "lat_pulldown": "lat-pulldown",
        "lateral_raises": "lateral-raises",
        "lying_leg_curl": "lying-leg-curl",
        "overhead_press": "overhead-press",
        "overhead_tricep_extension": "overhead-tricep-extension",
        "plyo_pushup": "plyo-push-up",
        "pogo_hops": "pogo-hops",
        "romanian_deadlift": "romanian-deadlift",
        "skierg_intervals": "skierg-intervals",
        "snatch_grip_high_pull": "snatch-grip-high-pull",
        "sprints": "sprints",
        "standing_calf_raises": "standing-calf-raises",
        "step_out_squat": "step-out-squat",
        "trap_bar_squat_to_box_jump": "trap-bar-squat-to-box-jump",
        "tricep_pushdown": "tricep-pushdown",
        "weighted_pullup": "weighted-pull-up",
        "zercher_squat": "zercher-squat",
    ]

    /// The old app's words for muscles (its library's `muscle_groups`), to this app's: written out from every word
    /// its definitions use. Words with no muscle here (ankles, abductors, full body, cardio, coordination) are left
    /// out. A default (issue 234): the old words are looser than this app's muscles.
    static let muscleWords: [String: [Muscle]] = [
        "quads": [.quads], "glutes": [.glutes], "hamstrings": [.hamstrings], "calves": [.calves],
        "adductors": [.adductors], "hip_flexors": [.hipFlexors], "hips": [.hipFlexors],
        "lats": [.lats], "upper_back": [.upperBack], "traps": [.upperBack], "lower_back": [.lowerBack],
        "back": [.lats, .upperBack], "chest": [.chest], "upper_chest": [.chest],
        "shoulders": [.frontDelts, .sideDelts], "rear_delts": [.rearDelts], "lateral_delts": [.sideDelts],
        "triceps": [.triceps], "biceps": [.biceps], "grip": [.forearms], "core": [.core],
        "legs": [.quads, .glutes, .hamstrings],
    ]

    /// The muscles an old library row's `muscle_groups` names, its words matched in lowercase with `_` for a
    /// space ("Upper Back" is `upper_back`). Text that is not a list of words names none.
    static func muscles(_ json: String) -> Set<Muscle> {
        // try?: a list the old app could not have written names no muscle, and the exercise still comes over.
        let words = (try? JSONDecoder().decode([String].self, from: Data(json.utf8))) ?? []
        return Set(words.flatMap { muscleWords[$0.lowercased().replacingOccurrences(of: " ", with: "_")] ?? [] })
    }

    /// A day of a program's week template (`sessions.day_template_id`), by its name.
    static let weekdays: [String: Weekday] = [
        "monday": .monday, "tuesday": .tuesday, "wednesday": .wednesday, "thursday": .thursday, "friday": .friday,
        "saturday": .saturday, "sunday": .sunday,
    ]

    /// The program an old program row is a run of: by its bundled id, else by its name.
    static func program(bundledID: String?, name: String) -> Program.ID? {
        bundledID.flatMap { programs[$0] } ?? programNames[name]
    }
}
