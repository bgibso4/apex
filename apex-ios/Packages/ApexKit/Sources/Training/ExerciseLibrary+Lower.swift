extension ExerciseLibrary {
    /// Quads, in the list's order.
    static let quads: [Exercise] = [
        .backSquat,
        .zercherSquat,
        .bulgarianSplitSquat,
        .closeStanceSmithSquat,
        .cossackSquat,
        .bodyweightCossackSquat,
        .boxJump,
        .oneFootLateralBoxJump,
        .stepOutSquat,
        .trapBarSquatToBoxJump,
        Exercise(
            id: "leg-extension",
            name: "Leg Extension",
            weight: .whole,
            trains: [.quads],
            equipment: .machine
        ),
        Exercise(
            id: "jump-lunge",
            name: "Jump Lunge",
            trains: [.quads, .glutes],
            equipment: .bodyweight
        ),
        Exercise(
            id: "split-squat-kettlebell",
            name: "Split Squat (Kettlebell)",
            weight: .whole,
            trains: [.quads, .glutes],
            equipment: .kettlebell
        ),
        Exercise(
            id: "single-leg-step-down-squat",
            name: "Single-Leg Step-Down Squat",
            trains: [.quads, .glutes],
            equipment: .bodyweight
        ),
        Exercise(
            id: "single-leg-explosive-jump",
            name: "Single-Leg Explosive Jump",
            trains: [.quads, .glutes],
            equipment: .bodyweight
        ),
        Exercise(
            id: "leg-press",
            name: "Leg Press",
            weight: .whole,
            trains: [.quads, .glutes],
            equipment: .machine
        ),
        Exercise(
            id: "lunge-barbell",
            name: "Lunge (Barbell)",
            weight: .whole,
            trains: [.quads, .glutes],
            equipment: .barbell
        ),
        Exercise(
            id: "lunge-kettlebell",
            name: "Lunge (Kettlebell)",
            weight: .whole,
            trains: [.quads, .glutes],
            equipment: .kettlebell
        ),
        Exercise(
            id: "hack-squat",
            name: "Hack Squat",
            weight: .whole,
            trains: [.quads, .glutes],
            equipment: .machine
        ),
        Exercise(
            id: "reverse-hack-squat",
            name: "Reverse Hack Squat",
            weight: .whole,
            trains: [.quads, .glutes],
            equipment: .machine
        ),
        Exercise(
            id: "sled-push",
            name: "Sled Push",
            countedBy: .distance,
            weight: .whole,
            trains: [.quads, .glutes, .calves],
            equipment: .sled
        ),
        Exercise(
            id: "side-to-side-jumps",
            name: "Side-to-Side Jumps",
            trains: [.quads, .calves],
            equipment: .bodyweight
        ),
        Exercise(
            id: "front-squat",
            name: "Front Squat",
            weight: .whole,
            trains: [.quads, .glutes, .core],
            equipment: .barbell
        ),
        Exercise(
            id: "goblet-squat",
            name: "Goblet Squat",
            weight: .whole,
            trains: [.quads, .glutes],
            equipment: .kettlebell
        ),
        Exercise(
            id: "walking-lunge-dumbbell",
            name: "Walking Lunge (Dumbbell)",
            weight: .whole,
            trains: [.quads, .glutes],
            equipment: .dumbbell
        ),
        Exercise(
            id: "reverse-lunge-dumbbell",
            name: "Reverse Lunge (Dumbbell)",
            weight: .whole,
            trains: [.quads, .glutes],
            equipment: .dumbbell
        ),
        Exercise(
            id: "step-up-dumbbell",
            name: "Step-up (Dumbbell)",
            weight: .whole,
            trains: [.quads, .glutes],
            equipment: .dumbbell
        ),
        Exercise(
            id: "wall-sit",
            name: "Wall Sit",
            countedBy: .time(clock: .hold),
            trains: [.quads],
            equipment: .bodyweight
        ),
    ]

    /// Hamstrings, Glutes & Hips, in the list's order.
    static let hamstringsGlutesAndHips: [Exercise] = [
        .romanianDeadlift,
        .hipThrust,
        .lyingLegCurl,
        .hipAbduction,
        .hipAdduction,
        .hipFlexorCurl,
        Exercise(
            id: "glute-medius-raise",
            name: "Glute Medius Raise",
            weight: .whole,
            trains: [.glutes],
            equipment: .other
        ),
        Exercise(
            id: "nordic-hamstring-curl",
            name: "Nordic Hamstring Curl",
            trains: [.hamstrings],
            equipment: .bodyweight
        ),
        Exercise(
            id: "single-leg-standing-leg-curl",
            name: "Single-Leg Standing Leg Curl",
            weight: .whole,
            trains: [.hamstrings],
            equipment: .machine
        ),
        Exercise(
            id: "glute-kickback-cable",
            name: "Glute Kickback (Cable)",
            weight: .whole,
            trains: [.glutes],
            equipment: .cable
        ),
        Exercise(
            id: "seated-leg-curl",
            name: "Seated Leg Curl",
            weight: .whole,
            trains: [.hamstrings],
            equipment: .machine
        ),
        Exercise(
            id: "single-leg-romanian-deadlift-dumbbell",
            name: "Single-Leg Romanian Deadlift (Dumbbell)",
            weight: .whole,
            trains: [.hamstrings, .glutes],
            equipment: .dumbbell
        ),
        Exercise(
            id: "good-morning",
            name: "Good Morning",
            weight: .whole,
            trains: [.hamstrings, .lowerBack, .glutes],
            equipment: .barbell
        ),
        Exercise(
            id: "back-extension",
            name: "Back Extension",
            trains: [.lowerBack, .glutes, .hamstrings],
            equipment: .bodyweight
        ),
        Exercise(
            id: "glute-bridge",
            name: "Glute Bridge",
            trains: [.glutes],
            equipment: .bodyweight
        ),
        Exercise(
            id: "sumo-deadlift",
            name: "Sumo Deadlift",
            weight: .whole,
            trains: [.glutes, .hamstrings, .adductors, .quads],
            equipment: .barbell
        ),
    ]

    /// Calves, in the list's order.
    static let calves: [Exercise] = [
        .standingCalfRaises,
        .pogoHops,
        Exercise(
            id: "seated-calf-raise",
            name: "Seated Calf Raise",
            weight: .whole,
            trains: [.calves],
            equipment: .machine
        ),
        Exercise(
            id: "single-leg-calf-raise-dumbbell",
            name: "Single-Leg Calf Raise (Dumbbell)",
            weight: .whole,
            trains: [.calves],
            equipment: .dumbbell
        ),
        Exercise(
            id: "tibialis-raise",
            name: "Tibialis Raise",
            trains: [.shins],
            equipment: .other
        ),
    ]
}
