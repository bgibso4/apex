/// The exercises of the programs that come with the app: 46 of the library's 171 (`ExerciseLibrary`), each named here
/// so the programs can hold it. An exercise two programs share is one exercise: what is kept of it (a main lift's est.
/// 1RM) is kept once, by its id. An id is the name it first had, in lowercase with hyphens, and never changes: the 16
/// the approved list renamed (decisions/2026-12-22-exercise-list, `proposedName`: DB Curls is Bicep Curl (Dumbbell))
/// keep theirs. How each is counted and its weight are that list's (`tracking`): a whole load when his definitions
/// plan one (a percentage, or a starting weight), and Hammer Row and Standing Calf Raise, machines whose definitions
/// state no starting weight; added to the body for the Dip and the Weighted Pull-up. What each trains is the muscles it
/// moves as a primary mover, written by hand (summary-decisions 3b, and the movers Ben added on 2026-12-03: decisions
/// page, card 18), and Landmine Rotation's obliques (the catalogue page, 2026-12-22); its body parts, as the History
/// Demo tags its own (`PARTS`), are their groups. What it is done with is written by hand too (plan
/// 2026-12-02-all-exercises, rule 6), with the catalogue's words (the catalogue page, "Seven of the app's 46 change
/// too"). The run trains none.
extension Exercise {
    // The main lifts.
    package static let backSquat = Exercise(
        id: "back-squat",
        name: "Back Squat",
        weight: .whole,
        trains: [.quads, .glutes],
        equipment: .barbell
    )
    package static let benchPress = Exercise(
        id: "bench-press",
        name: "Bench Press",
        weight: .whole,
        trains: [.chest, .triceps, .frontDelts],
        equipment: .barbell
    )
    package static let inclineBenchPress = Exercise(
        id: "incline-bench-press",
        name: "Incline Bench Press",
        weight: .whole,
        trains: [.chest, .frontDelts, .triceps],
        equipment: .barbell
    )
    package static let barbellRow = Exercise(
        id: "barbell-row",
        name: "Barbell Row",
        weight: .whole,
        trains: [.lats, .upperBack, .biceps],
        equipment: .barbell
    )
    package static let overheadPress = Exercise(
        id: "overhead-press",
        name: "Overhead Press",
        weight: .whole,
        trains: [.frontDelts, .triceps],
        equipment: .barbell
    )
    package static let zercherSquat = Exercise(
        id: "zercher-squat",
        name: "Zercher Squat",
        weight: .whole,
        trains: [.quads, .glutes, .core],
        equipment: .barbell
    )
    package static let romanianDeadlift = Exercise(
        id: "romanian-deadlift",
        name: "Romanian Deadlift",
        weight: .whole,
        trains: [.hamstrings, .glutes, .lowerBack],
        equipment: .barbell
    )

    // Everything else, by name.
    package static let hipIRLiftOff = Exercise(
        id: "90-90-hip-ir-lift-off",
        name: "90/90 Hip Internal Rotation Lift-off",
        trains: [.glutes],
        equipment: .bodyweight
    )
    package static let boxJump = Exercise(
        id: "box-jump",
        name: "Box Jump",
        trains: [.quads, .glutes],
        equipment: .bodyweight
    )
    package static let bulgarianSplitSquat = Exercise(
        id: "bulgarian-split-squat",
        name: "Bulgarian Split Squat",
        weight: .whole,
        trains: [.quads, .glutes],
        equipment: .dumbbell
    )
    package static let closeStanceSmithSquat = Exercise(
        id: "close-stance-smith-squat",
        name: "Close-Stance Squat (Smith Machine)",
        weight: .whole,
        trains: [.quads],
        equipment: .smithMachine
    )
    package static let copenhagenPlank = Exercise(
        id: "copenhagen-plank",
        name: "Copenhagen Plank",
        countedBy: .time(clock: .hold),
        trains: [.core, .adductors],
        equipment: .bodyweight
    )
    package static let coreCircuit = Exercise(
        id: "core-circuit",
        name: "Core Circuit",
        countedBy: .round,
        trains: [.core],
        equipment: .other
    )
    package static let cossackSquat = Exercise(
        id: "cossack-squat",
        name: "Cossack Squat (Kettlebell)",
        weight: .whole,
        trains: [.quads, .glutes, .adductors],
        equipment: .kettlebell
    )
    package static let bodyweightCossackSquat = Exercise(
        id: "cossack-squat-bw",
        name: "Cossack Squat (Bodyweight)",
        trains: [.quads, .glutes, .adductors],
        equipment: .bodyweight
    )
    package static let dbCurls = Exercise(
        id: "db-curls",
        name: "Bicep Curl (Dumbbell)",
        weight: .whole,
        trains: [.biceps],
        equipment: .dumbbell
    )
    package static let dbHangHighPull = Exercise(
        id: "db-hang-high-pull",
        name: "Hang High Pull (Dumbbell)",
        weight: .whole,
        trains: [.upperBack, .sideDelts, .glutes, .hamstrings],
        equipment: .dumbbell
    )
    package static let dips = Exercise(
        id: "dips",
        name: "Dip",
        weight: .added,
        trains: [.chest, .triceps, .frontDelts],
        equipment: .bodyweight
    )
    package static let easyRun = Exercise(
        id: "easy-run", name: "Easy Run", countedBy: .time(clock: nil), equipment: .other)
    package static let facePulls = Exercise(
        id: "face-pulls",
        name: "Face Pull",
        weight: .whole,
        trains: [.rearDelts, .upperBack],
        equipment: .cable
    )
    package static let farmersCarry = Exercise(
        id: "farmers-carry",
        name: "Farmer's Carry",
        countedBy: .distance,
        weight: .whole,
        trains: [.core, .forearms],
        equipment: .dumbbell
    )
    package static let hammerRow = Exercise(
        id: "hammer-row",
        name: "Hammer Row",
        weight: .whole,
        trains: [.lats, .upperBack, .biceps],
        equipment: .machine
    )
    package static let hipAbduction = Exercise(
        id: "hip-abduction",
        name: "Hip Abduction (Machine)",
        weight: .whole,
        trains: [.glutes],
        equipment: .machine
    )
    package static let hipAdduction = Exercise(
        id: "hip-adduction",
        name: "Hip Adduction (Machine)",
        weight: .whole,
        trains: [.adductors],
        equipment: .machine
    )
    package static let hipFlexorCurl = Exercise(
        id: "hip-flexor-curl",
        name: "Hip Flexor Curl",
        weight: .whole,
        trains: [.hipFlexors],
        equipment: .other
    )
    package static let hipMobilityFlow = Exercise(
        id: "hip-mobility-flow",
        name: "Hip Mobility Flow",
        countedBy: .time(clock: .work),
        trains: [.glutes, .hipFlexors],
        equipment: .bodyweight
    )
    package static let hipThrust = Exercise(
        id: "hip-thrust",
        name: "Hip Thrust",
        weight: .whole,
        trains: [.glutes],
        equipment: .barbell
    )
    package static let inclineDBPress = Exercise(
        id: "incline-db-press",
        name: "Incline Bench Press (Dumbbell)",
        weight: .whole,
        trains: [.chest, .frontDelts, .triceps],
        equipment: .dumbbell
    )
    package static let heavyKBSwings = Exercise(
        id: "kb-swings-heavy",
        name: "Kettlebell Swing (Heavy)",
        weight: .whole,
        trains: [.glutes, .hamstrings, .lowerBack],
        equipment: .kettlebell
    )
    package static let landmineExplosiveRow = Exercise(
        id: "landmine-explosive-row",
        name: "Landmine Explosive Row",
        weight: .whole,
        trains: [.lats, .upperBack, .biceps],
        equipment: .landmine
    )
    package static let landmineRotation = Exercise(
        id: "landmine-rotation",
        name: "Landmine Rotation",
        trains: [.core, .obliques],
        equipment: .landmine
    )
    package static let latPulldown = Exercise(
        id: "lat-pulldown",
        name: "Lat Pulldown (Cable)",
        weight: .whole,
        trains: [.lats, .biceps],
        equipment: .cable
    )
    package static let lateralRaises = Exercise(
        id: "lateral-raises",
        name: "Lateral Raise (Dumbbell)",
        weight: .whole,
        trains: [.sideDelts],
        equipment: .dumbbell
    )
    package static let lyingLegCurl = Exercise(
        id: "lying-leg-curl",
        name: "Lying Leg Curl",
        weight: .whole,
        trains: [.hamstrings],
        equipment: .machine
    )
    package static let oneFootLateralBoxJump = Exercise(
        id: "one-foot-lateral-box-jump",
        name: "One-Foot Lateral Box Jump",
        trains: [.quads, .glutes],
        equipment: .bodyweight
    )
    package static let overheadTricepExtension = Exercise(
        id: "overhead-tricep-extension",
        name: "Overhead Tricep Extension (Cable)",
        weight: .whole,
        trains: [.triceps],
        equipment: .cable
    )
    package static let plyoPushUp = Exercise(
        id: "plyo-push-up",
        name: "Plyo Push-up",
        trains: [.chest, .triceps, .frontDelts],
        equipment: .bodyweight
    )
    package static let pogoHops = Exercise(
        id: "pogo-hops",
        name: "Pogo Hops",
        trains: [.calves],
        equipment: .bodyweight
    )
    package static let skiErgIntervals = Exercise(
        id: "skierg-intervals",
        name: "SkiErg Intervals",
        countedBy: .distance,
        trains: [.lats, .triceps],
        equipment: .cardioMachine
    )
    package static let snatchGripHighPull = Exercise(
        id: "snatch-grip-high-pull",
        name: "Snatch-Grip High Pull",
        weight: .whole,
        trains: [.upperBack, .sideDelts, .glutes, .hamstrings],
        equipment: .barbell
    )
    package static let sprints = Exercise(
        id: "sprints",
        name: "Sprints",
        countedBy: .distance,
        trains: [.hamstrings, .glutes],
        equipment: .bodyweight
    )
    package static let standingCalfRaises = Exercise(
        id: "standing-calf-raises",
        name: "Standing Calf Raise",
        weight: .whole,
        trains: [.calves],
        equipment: .machine
    )
    package static let stepOutSquat = Exercise(
        id: "step-out-squat",
        name: "Step-Out Squat",
        trains: [.quads, .glutes],
        equipment: .bodyweight
    )
    package static let trapBarSquatToBoxJump = Exercise(
        id: "trap-bar-squat-to-box-jump",
        name: "Trap Bar Squat to Box Jump",
        weight: .whole,
        trains: [.quads, .glutes],
        equipment: .trapBar
    )
    package static let tricepPushdown = Exercise(
        id: "tricep-pushdown",
        name: "Tricep Pushdown",
        weight: .whole,
        trains: [.triceps],
        equipment: .cable
    )
    package static let weightedPullUp = Exercise(
        id: "weighted-pull-up",
        name: "Weighted Pull-up",
        weight: .added,
        trains: [.lats, .biceps],
        equipment: .bodyweight
    )
}
