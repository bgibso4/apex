extension ExerciseLibrary {
    /// Shoulders, in the list's order.
    static let shoulders: [Exercise] = [
        .overheadPress,
        .lateralRaises,
        .facePulls,
        Exercise(
            id: "rear-delt-fly-dumbbell",
            name: "Rear Delt Fly (Dumbbell)",
            weight: .whole,
            trains: [.rearDelts],
            equipment: .dumbbell
        ),
        Exercise(
            id: "shoulder-press-dumbbell",
            name: "Shoulder Press (Dumbbell)",
            weight: .whole,
            trains: [.frontDelts, .triceps],
            equipment: .dumbbell
        ),
        Exercise(
            id: "arnold-press",
            name: "Arnold Press",
            weight: .whole,
            trains: [.frontDelts, .sideDelts, .triceps],
            equipment: .dumbbell
        ),
        Exercise(
            id: "shoulder-press-hammer-strength",
            name: "Shoulder Press (Hammer Strength)",
            weight: .whole,
            trains: [.frontDelts, .triceps],
            equipment: .machine
        ),
        Exercise(
            id: "reverse-cable-crossover",
            name: "Reverse Cable Crossover",
            weight: .whole,
            trains: [.rearDelts],
            equipment: .cable
        ),
        Exercise(
            id: "lateral-raise-cable",
            name: "Lateral Raise (Cable)",
            weight: .whole,
            trains: [.sideDelts],
            equipment: .cable
        ),
        Exercise(
            id: "single-arm-reverse-cable-crossover",
            name: "Single-Arm Reverse Cable Crossover",
            weight: .whole,
            trains: [.rearDelts],
            equipment: .cable
        ),
        Exercise(
            id: "external-rotation-dumbbell",
            name: "External Rotation (Dumbbell)",
            weight: .whole,
            trains: [.rotatorCuff],
            equipment: .dumbbell
        ),
        Exercise(
            id: "rotator-cuff-luke",
            name: "Rotator Cuff (Luke)",
            weight: .whole,
            trains: [.rotatorCuff],
            equipment: .other
        ),
        Exercise(
            id: "push-press",
            name: "Push Press",
            weight: .whole,
            trains: [.frontDelts, .triceps],
            equipment: .barbell
        ),
        Exercise(
            id: "landmine-press",
            name: "Landmine Press",
            weight: .whole,
            trains: [.frontDelts, .chest, .triceps],
            equipment: .landmine
        ),
        Exercise(
            id: "rear-delt-fly-machine",
            name: "Rear Delt Fly (Machine)",
            weight: .whole,
            trains: [.rearDelts],
            equipment: .machine
        ),
    ]

    /// Arms, in the list's order.
    static let arms: [Exercise] = [
        .dbCurls,
        .tricepPushdown,
        .overheadTricepExtension,
        Exercise(
            id: "incline-bicep-curl-dumbbell",
            name: "Incline Bicep Curl (Dumbbell)",
            weight: .whole,
            trains: [.biceps],
            equipment: .dumbbell
        ),
        Exercise(
            id: "bicep-curl-barbell",
            name: "Bicep Curl (Barbell)",
            weight: .whole,
            trains: [.biceps],
            equipment: .barbell
        ),
        Exercise(
            id: "close-grip-push-up",
            name: "Close-Grip Push-up",
            trains: [.triceps, .chest],
            equipment: .bodyweight
        ),
        Exercise(
            id: "preacher-curl",
            name: "Preacher Curl",
            weight: .whole,
            trains: [.biceps],
            equipment: .ezBar
        ),
        Exercise(
            id: "bicep-curl-cable",
            name: "Bicep Curl (Cable)",
            weight: .whole,
            trains: [.biceps],
            equipment: .cable
        ),
        Exercise(
            id: "wrist-curl-dumbbell",
            name: "Wrist Curl (Dumbbell)",
            weight: .whole,
            trains: [.forearms],
            equipment: .dumbbell
        ),
        Exercise(
            id: "skull-crusher-ez-bar",
            name: "Skull Crusher (EZ Bar)",
            weight: .whole,
            trains: [.triceps],
            equipment: .ezBar
        ),
        Exercise(
            id: "seated-dip-machine",
            name: "Seated Dip (Machine)",
            weight: .whole,
            trains: [.triceps, .chest],
            equipment: .machine
        ),
        Exercise(
            id: "hammer-curl",
            name: "Hammer Curl",
            weight: .whole,
            trains: [.biceps, .forearms],
            equipment: .dumbbell
        ),
        Exercise(
            id: "fixed-elbow-curl",
            name: "Fixed-Elbow Curl",
            weight: .whole,
            trains: [.biceps],
            equipment: .other
        ),
        Exercise(
            id: "single-arm-tricep-extension-cable",
            name: "Single-Arm Tricep Extension (Cable)",
            weight: .whole,
            trains: [.triceps],
            equipment: .cable
        ),
        Exercise(
            id: "overhead-tricep-extension-dumbbell",
            name: "Overhead Tricep Extension (Dumbbell)",
            weight: .whole,
            trains: [.triceps],
            equipment: .dumbbell
        ),
        Exercise(
            id: "reverse-curl",
            name: "Reverse Curl",
            weight: .whole,
            trains: [.forearms, .biceps],
            equipment: .barbell
        ),
        Exercise(
            id: "dead-hang",
            name: "Dead Hang",
            countedBy: .time(clock: .hold),
            trains: [.forearms],
            equipment: .bodyweight
        ),
    ]
}
