import Core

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

    /// Every exercise of his definitions whose name this build has (46 of 53). Without a home: `agility_drills` (a
    /// warm-up protocol here), `broad_jump`, `curls`, `light_farmers_carry`, `nordic_curl`, `sled_push` and
    /// `tricep_dips`.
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
