extension ExerciseLibrary {
    /// Abs & Core, in the list's order.
    static let absAndCore: [Exercise] = [
        .copenhagenPlank,
        .coreCircuit,
        .landmineRotation,
        .farmersCarry,
        Exercise(
            id: "side-plank",
            name: "Side Plank",
            countedBy: .time(clock: .hold),
            trains: [.core, .obliques],
            equipment: .bodyweight
        ),
        Exercise(
            id: "dragon-flag",
            name: "Dragon Flag",
            trains: [.core],
            equipment: .bodyweight
        ),
        Exercise(
            id: "reverse-crunch",
            name: "Reverse Crunch",
            trains: [.core],
            equipment: .bodyweight
        ),
        Exercise(
            id: "hanging-leg-raise",
            name: "Hanging Leg Raise",
            trains: [.core, .hipFlexors],
            equipment: .bodyweight
        ),
        Exercise(
            id: "cable-crunch",
            name: "Cable Crunch",
            weight: .whole,
            trains: [.core],
            equipment: .cable
        ),
        Exercise(
            id: "russian-twist-kettlebell",
            name: "Russian Twist (Kettlebell)",
            weight: .whole,
            trains: [.obliques, .core],
            equipment: .kettlebell
        ),
        Exercise(
            id: "cable-twist",
            name: "Cable Twist",
            weight: .whole,
            trains: [.obliques, .core],
            equipment: .cable
        ),
        Exercise(
            id: "decline-sit-up",
            name: "Decline Sit-up",
            trains: [.core],
            equipment: .bodyweight
        ),
        Exercise(
            id: "lateral-cable-extension",
            name: "Lateral Cable Extension",
            weight: .whole,
            trains: [.core],
            equipment: .cable
        ),
        Exercise(
            id: "medicine-ball-slam",
            name: "Medicine Ball Slam",
            weight: .whole,
            trains: [.core, .lats],
            equipment: .medicineBall
        ),
        Exercise(
            id: "weighted-side-crunch",
            name: "Weighted Side Crunch",
            weight: .whole,
            trains: [.obliques],
            equipment: .dumbbell
        ),
        Exercise(
            id: "decline-russian-twist",
            name: "Decline Russian Twist",
            trains: [.obliques, .core],
            equipment: .bodyweight
        ),
        Exercise(
            id: "suitcase-carry",
            name: "Suitcase Carry",
            countedBy: .distance,
            weight: .whole,
            trains: [.core, .forearms],
            equipment: .dumbbell
        ),
        Exercise(
            id: "neck-fixed-twist",
            name: "Neck-Fixed Twist",
            trains: [.neck],
            equipment: .bodyweight
        ),
        Exercise(
            id: "plank",
            name: "Plank",
            countedBy: .time(clock: .hold),
            trains: [.core],
            equipment: .bodyweight
        ),
        Exercise(
            id: "ab-wheel-rollout",
            name: "Ab Wheel Rollout",
            trains: [.core],
            equipment: .other
        ),
        Exercise(
            id: "pallof-press",
            name: "Pallof Press",
            weight: .whole,
            trains: [.core, .obliques],
            equipment: .cable
        ),
        Exercise(
            id: "dead-bug",
            name: "Dead Bug",
            trains: [.core],
            equipment: .bodyweight
        ),
        Exercise(
            id: "hollow-hold",
            name: "Hollow Hold",
            countedBy: .time(clock: .hold),
            trains: [.core],
            equipment: .bodyweight
        ),
        Exercise(
            id: "turkish-get-up",
            name: "Turkish Get-up",
            weight: .whole,
            trains: [.core, .frontDelts, .glutes],
            equipment: .kettlebell
        ),
    ]

    /// Conditioning & Cardio, in the list's order.
    static let conditioningAndCardio: [Exercise] = [
        .easyRun,
        .sprints,
        .skiErgIntervals,
        Exercise(
            id: "stationary-bike",
            name: "Stationary Bike",
            countedBy: .distance,
            equipment: .cardioMachine
        ),
        Exercise(
            id: "jump-rope",
            name: "Jump Rope",
            countedBy: .time(clock: .work),
            trains: [.calves],
            equipment: .other
        ),
        Exercise(
            id: "assault-bike",
            name: "Assault Bike",
            countedBy: .distance,
            equipment: .cardioMachine
        ),
        Exercise(
            id: "rowing-machine",
            name: "Rowing Machine",
            countedBy: .distance,
            trains: [.lats, .quads],
            equipment: .cardioMachine
        ),
        Exercise(
            id: "sled-pull",
            name: "Sled Pull",
            countedBy: .distance,
            weight: .whole,
            trains: [.hamstrings, .glutes, .quads],
            equipment: .sled
        ),
        Exercise(
            id: "burpee",
            name: "Burpee",
            trains: [.chest, .quads],
            equipment: .bodyweight
        ),
        Exercise(
            id: "wall-ball",
            name: "Wall Ball",
            weight: .whole,
            trains: [.quads, .glutes, .frontDelts],
            equipment: .medicineBall
        ),
        Exercise(
            id: "battle-ropes",
            name: "Battle Ropes",
            countedBy: .time(clock: .work),
            trains: [.frontDelts, .core],
            equipment: .other
        ),
        Exercise(
            id: "broad-jump",
            name: "Broad Jump",
            trains: [.quads, .glutes],
            equipment: .bodyweight
        ),
        Exercise(
            id: "stair-climber",
            name: "Stair Climber",
            countedBy: .time(clock: .work),
            trains: [.quads, .glutes],
            equipment: .cardioMachine
        ),
    ]

    /// Warm-up & Mobility, in the list's order.
    static let warmUpAndMobility: [Exercise] = [
        .hipMobilityFlow,
        .hipIRLiftOff,
        Exercise(
            id: "shoulder-mobility-drill",
            name: "Shoulder Mobility Drill",
            countedBy: .time(clock: .work),
            equipment: .band
        ),
        Exercise(
            id: "clamshell",
            name: "Clamshell",
            trains: [.glutes],
            equipment: .bodyweight
        ),
        Exercise(
            id: "band-pull-apart",
            name: "Band Pull-Apart",
            trains: [.rearDelts, .upperBack],
            equipment: .band
        ),
        Exercise(
            id: "worlds-greatest-stretch",
            name: "World's Greatest Stretch",
            trains: [.hipFlexors],
            equipment: .bodyweight
        ),
        Exercise(
            id: "couch-stretch",
            name: "Couch Stretch",
            countedBy: .time(clock: .hold),
            trains: [.hipFlexors, .quads],
            equipment: .bodyweight
        ),
        Exercise(
            id: "open-book-thoracic",
            name: "Open Book (Thoracic)",
            trains: [.upperBack],
            equipment: .bodyweight
        ),
        Exercise(
            id: "bird-dog",
            name: "Bird Dog",
            trains: [.core, .glutes],
            equipment: .bodyweight
        ),
        Exercise(
            id: "halo-kettlebell",
            name: "Halo (Kettlebell)",
            weight: .whole,
            trains: [.frontDelts, .core],
            equipment: .kettlebell
        ),
    ]
}
