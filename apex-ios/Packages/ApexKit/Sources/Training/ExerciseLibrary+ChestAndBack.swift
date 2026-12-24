extension ExerciseLibrary {
    /// Chest, in the list's order.
    static let chest: [Exercise] = [
        .benchPress,
        .inclineBenchPress,
        .inclineDBPress,
        .dips,
        .plyoPushUp,
        Exercise(
            id: "incline-bench-press-smith-machine",
            name: "Incline Bench Press (Smith Machine)",
            weight: .whole,
            trains: [.chest, .frontDelts, .triceps],
            equipment: .smithMachine
        ),
        Exercise(
            id: "cable-fly",
            name: "Cable Fly",
            weight: .whole,
            trains: [.chest],
            equipment: .cable
        ),
        Exercise(
            id: "pec-deck",
            name: "Pec Deck",
            weight: .whole,
            trains: [.chest],
            equipment: .machine
        ),
        Exercise(
            id: "incline-press-hammer-strength",
            name: "Incline Press (Hammer Strength)",
            weight: .whole,
            trains: [.chest, .frontDelts, .triceps],
            equipment: .machine
        ),
        Exercise(
            id: "push-up",
            name: "Push-up",
            trains: [.chest, .triceps, .frontDelts],
            equipment: .bodyweight
        ),
        Exercise(
            id: "bench-press-dumbbell",
            name: "Bench Press (Dumbbell)",
            weight: .whole,
            trains: [.chest, .triceps, .frontDelts],
            equipment: .dumbbell
        ),
        Exercise(
            id: "single-arm-cable-fly",
            name: "Single-Arm Cable Fly",
            weight: .whole,
            trains: [.chest],
            equipment: .cable
        ),
        Exercise(
            id: "close-grip-bench-press",
            name: "Close-Grip Bench Press",
            weight: .whole,
            trains: [.triceps, .chest],
            equipment: .barbell
        ),
        Exercise(
            id: "dumbbell-fly",
            name: "Dumbbell Fly",
            weight: .whole,
            trains: [.chest],
            equipment: .dumbbell
        ),
        Exercise(
            id: "chest-press-machine",
            name: "Chest Press (Machine)",
            weight: .whole,
            trains: [.chest, .triceps, .frontDelts],
            equipment: .machine
        ),
    ]

    /// Back, in the list's order.
    static let back: [Exercise] = [
        .barbellRow,
        .hammerRow,
        .latPulldown,
        .weightedPullUp,
        .landmineExplosiveRow,
        .heavyKBSwings,
        .snatchGripHighPull,
        .dbHangHighPull,
        Exercise(
            id: "pull-up",
            name: "Pull-up",
            trains: [.lats, .biceps],
            equipment: .bodyweight
        ),
        Exercise(
            id: "seated-cable-row",
            name: "Seated Cable Row",
            weight: .whole,
            trains: [.lats, .upperBack, .biceps],
            equipment: .cable
        ),
        Exercise(
            id: "lat-pulldown-machine",
            name: "Lat Pulldown (Machine)",
            weight: .whole,
            trains: [.lats, .biceps],
            equipment: .machine
        ),
        Exercise(
            id: "lat-pullover-cable",
            name: "Lat Pullover (Cable)",
            weight: .whole,
            trains: [.lats],
            equipment: .cable
        ),
        Exercise(
            id: "bent-over-row-smith-machine",
            name: "Bent-Over Row (Smith Machine)",
            weight: .whole,
            trains: [.lats, .upperBack, .biceps],
            equipment: .smithMachine
        ),
        Exercise(
            id: "shrug-barbell",
            name: "Shrug (Barbell)",
            weight: .whole,
            trains: [.upperBack],
            equipment: .barbell
        ),
        Exercise(
            id: "seated-row-technogym",
            name: "Seated Row (Technogym)",
            weight: .whole,
            trains: [.lats, .upperBack, .biceps],
            equipment: .machine
        ),
        Exercise(
            id: "low-row-machine",
            name: "Low Row (Machine)",
            weight: .whole,
            trains: [.lats, .upperBack, .biceps],
            equipment: .machine
        ),
        Exercise(
            id: "shrug-dumbbell",
            name: "Shrug (Dumbbell)",
            weight: .whole,
            trains: [.upperBack],
            equipment: .dumbbell
        ),
        Exercise(
            id: "single-arm-lat-pulldown-cable",
            name: "Single-Arm Lat Pulldown (Cable)",
            weight: .whole,
            trains: [.lats],
            equipment: .cable
        ),
        Exercise(
            id: "t-bar-row",
            name: "T-Bar Row",
            weight: .whole,
            trains: [.lats, .upperBack, .biceps],
            equipment: .landmine
        ),
        Exercise(
            id: "deadlift",
            name: "Deadlift",
            weight: .whole,
            trains: [.hamstrings, .glutes, .lowerBack],
            equipment: .barbell,
            liftType: .mainLift
        ),
        Exercise(
            id: "overhead-row-dumbbell",
            name: "Overhead Row (Dumbbell)",
            weight: .whole,
            trains: [.lats, .upperBack],
            equipment: .dumbbell
        ),
        Exercise(
            id: "chin-up",
            name: "Chin-up",
            trains: [.lats, .biceps],
            equipment: .bodyweight
        ),
        Exercise(
            id: "single-arm-row-dumbbell",
            name: "Single-Arm Row (Dumbbell)",
            weight: .whole,
            trains: [.lats, .upperBack, .biceps],
            equipment: .dumbbell
        ),
        Exercise(
            id: "chest-supported-row-dumbbell",
            name: "Chest-Supported Row (Dumbbell)",
            weight: .whole,
            trains: [.upperBack, .lats, .rearDelts],
            equipment: .dumbbell
        ),
        Exercise(
            id: "straight-arm-pulldown",
            name: "Straight-Arm Pulldown",
            weight: .whole,
            trains: [.lats],
            equipment: .cable
        ),
        Exercise(
            id: "inverted-row",
            name: "Inverted Row",
            trains: [.upperBack, .lats, .biceps],
            equipment: .bodyweight
        ),
        Exercise(
            id: "trap-bar-deadlift",
            name: "Trap Bar Deadlift",
            weight: .whole,
            trains: [.quads, .glutes, .hamstrings, .lowerBack],
            equipment: .trapBar
        ),
        Exercise(
            id: "power-clean",
            name: "Power Clean",
            weight: .whole,
            trains: [.hamstrings, .glutes, .upperBack],
            equipment: .barbell
        ),
    ]
}
