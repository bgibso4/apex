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

    /// Every old exercise id, of his definitions (`apex-rn/src/data/*.json`) and of the old app's library
    /// (`exercise-library.ts`), to the built-in it is (the approved list, `sheetNames`, decisions
    /// 2026-12-22-exercise-list): Pec Dec is `pec-deck`, Pullups the Weighted Pull-up. Four the list does not name are
    /// taken as the nearest, as Ben approved (2026-12-23 and 12-24): Curls as the Bicep Curl (Dumbbell), Tricep Dips
    /// as the Dip, Ab Wheel as the Ab Wheel Rollout, Light Farmer's Carry as the Farmer's Carry. One is his own old
    /// exercise, not the library's: `custom_exercise`, his hip adductors (Ben, 2026-12-23). Only `agility_drills` has
    /// no home, and comes over as an added exercise (`CarryOver.added`), as any id not listed here would.
    static let exercises: [String: Exercise.ID] = [
        "ab_wheel": "ab-wheel-rollout",
        "arnold_press": "arnold-press",
        "back_squat": "back-squat",
        "barbell_row": "barbell-row",
        "bb_shrugs": "shrug-barbell",
        "bench_press": "bench-press",
        "box_jump": "box-jump",
        "box_jump_lateral": "one-foot-lateral-box-jump",
        "broad_jump": "broad-jump",
        "bulgarian_split_squat": "bulgarian-split-squat",
        "cable_ab_crunch": "cable-crunch",
        "cable_curls": "bicep-curl-cable",
        "cable_flys": "cable-fly",
        "cable_kick_backs": "glute-kickback-cable",
        "cable_row": "seated-cable-row",
        "cable_twists": "cable-twist",
        "close_grip_pushups": "close-grip-push-up",
        "close_stance_smith_squat": "close-stance-smith-squat",
        "copenhagen_plank": "copenhagen-plank",
        "core_circuit": "core-circuit",
        "cossack_squat": "cossack-squat",
        "cossack_squat_bw": "cossack-squat-bw",
        "curls": "db-curls",
        "custom_exercise": "hip-adduction",
        "db_curls": "db-curls",
        "db_hang_high_pull": "db-hang-high-pull",
        "db_row_overhead": "overhead-row-dumbbell",
        "deadlift": "deadlift",
        "decline_russian_twists": "decline-russian-twist",
        "decline_situp": "decline-sit-up",
        "dips": "dips",
        "dragonflys": "dragon-flag",
        "easy_run": "easy-run",
        "face_pulls": "face-pulls",
        "farmers_carry": "farmers-carry",
        "fixed_elbow_curl": "fixed-elbow-curl",
        "flat_bench_db": "bench-press-dumbbell",
        "forearm_curls": "wrist-curl-dumbbell",
        "front_squat": "front-squat",
        "glute_med": "glute-medius-raise",
        "hack_squat": "hack-squat",
        "hack_squat_front": "reverse-hack-squat",
        "hammer_curl": "hammer-curl",
        "hammer_incline_press": "incline-press-hammer-strength",
        "hammer_row": "hammer-row",
        "hammer_shoulder": "shoulder-press-hammer-strength",
        "hanging_leg_raise": "hanging-leg-raise",
        "hip_abduction": "hip-abduction",
        "hip_adduction": "hip-adduction",
        "hip_flexor_curl": "hip-flexor-curl",
        "hip_ir_liftoff": "90-90-hip-ir-lift-off",
        "hip_mobility_flow": "hip-mobility-flow",
        "hip_thrust": "hip-thrust",
        "incline_bench_bb": "incline-bench-press",
        "incline_curls": "incline-bicep-curl-dumbbell",
        "incline_db_press": "incline-db-press",
        "jump_lunges": "jump-lunge",
        "kb_swings_heavy": "kb-swings-heavy",
        "kt_swings": "kb-swings-heavy",
        "landmine_explosive_row": "landmine-explosive-row",
        "landmine_rotation": "landmine-rotation",
        "lat_pulldown": "lat-pulldown",
        "lat_pulldowns_machine": "lat-pulldown-machine",
        "lat_pullovers": "lat-pullover-cable",
        "lateral_cable_ex": "lateral-cable-extension",
        "lateral_flys_cable": "lateral-raise-cable",
        "lateral_raises": "lateral-raises",
        "leg_extension": "leg-extension",
        "leg_press": "leg-press",
        "light_farmers_carry": "farmers-carry",
        "low_ab_crunch": "reverse-crunch",
        "low_row": "low-row-machine",
        "lunges_bb": "lunge-barbell",
        "lunges_kt": "lunge-kettlebell",
        "lying_leg_curl": "lying-leg-curl",
        "med_ball_slams": "medicine-ball-slam",
        "neck_fixed_twists": "neck-fixed-twist",
        "nordic_curl": "nordic-hamstring-curl",
        "one_arm_cable_fly": "single-arm-cable-fly",
        "one_arm_cable_lat_pulls": "single-arm-lat-pulldown-cable",
        "one_arm_tri_ex": "single-arm-tricep-extension-cable",
        "one_handed_farmers_carry": "suitcase-carry",
        "one_leg_step_down_squat": "single-leg-step-down-squat",
        "overhead_db_tri_ex": "overhead-tricep-extension-dumbbell",
        "overhead_press": "overhead-press",
        "overhead_tricep_extension": "overhead-tricep-extension",
        "pec_dec": "pec-deck",
        "plyo_pushup": "plyo-push-up",
        "pogo_hops": "pogo-hops",
        "preacher_curl": "preacher-curl",
        "pullups": "weighted-pull-up",
        "pushups": "push-up",
        "rear_delt_flys": "rear-delt-fly-dumbbell",
        "rev_cable_x_one_arm": "single-arm-reverse-cable-crossover",
        "reverse_cable_crossover": "reverse-cable-crossover",
        "romanian_deadlift": "romanian-deadlift",
        "rotator_cuff_db": "external-rotation-dumbbell",
        "rotator_cuff_luke": "rotator-cuff-luke",
        "russian_twists_kt": "russian-twist-kettlebell",
        "seated_calf_raises": "seated-calf-raise",
        "seated_dip": "seated-dip-machine",
        "shoulder_press_db": "shoulder-press-dumbbell",
        "shrugs_db": "shrug-dumbbell",
        "side_plank": "side-plank",
        "side_to_side_jumps": "side-to-side-jumps",
        "skierg_intervals": "skierg-intervals",
        "skull_crushers": "skull-crusher-ez-bar",
        "sled_push": "sled-push",
        "smith_incline_bench": "incline-bench-press-smith-machine",
        "smith_machine_rows": "bent-over-row-smith-machine",
        "snatch_grip_high_pull": "snatch-grip-high-pull",
        "split_squats_kt": "split-squat-kettlebell",
        "sprints": "sprints",
        "standing_bicep_curls": "bicep-curl-barbell",
        "standing_calf_raises": "standing-calf-raises",
        "standing_one_leg_ham_curl": "single-leg-standing-leg-curl",
        "step_out_squat": "step-out-squat",
        "t_bar_row": "t-bar-row",
        "trap_bar_squat_to_box_jump": "trap-bar-squat-to-box-jump",
        "tricep_dips": "dips",
        "tricep_pushdown": "tricep-pushdown",
        "weighted_pullup": "weighted-pull-up",
        "weighted_side_crunch": "weighted-side-crunch",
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
