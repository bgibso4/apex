/// The exercises of the programs that come with the app, named as Ben's programs name them. An exercise two
/// programs share is one exercise: what is kept of it (a main lift's est. 1RM) is kept once, by its id. An id is
/// the name in lowercase with hyphens, and stays as it is when a name changes. An exercise takes a weight when his
/// definitions plan one (a percentage, or a starting weight), and Hammer Row and Standing Calf Raises, machines
/// whose definitions state no starting weight. What each trains is the muscles it moves as a primary mover,
/// written by hand (summary-decisions 3b, and the movers Ben added on 2026-12-03: decisions page, card 18); its
/// body parts, as the History Demo tags its own (`PARTS`), are their groups. What it is done with is written by
/// hand too (plan 2026-12-02-all-exercises, rule 6; Dips are Other, as they take weight: card 29). The run trains
/// none.
extension Exercise {
    // The main lifts.
    package static let backSquat = Exercise(
        id: "back-squat",
        name: "Back Squat",
        takesWeight: true,
        trains: [.quads, .glutes],
        equipment: .barbell
    )
    package static let benchPress = Exercise(
        id: "bench-press",
        name: "Bench Press",
        takesWeight: true,
        trains: [.chest, .triceps, .frontDelts],
        equipment: .barbell
    )
    package static let inclineBenchPress = Exercise(
        id: "incline-bench-press",
        name: "Incline Bench Press",
        takesWeight: true,
        trains: [.chest, .frontDelts, .triceps],
        equipment: .barbell
    )
    package static let barbellRow = Exercise(
        id: "barbell-row",
        name: "Barbell Row",
        takesWeight: true,
        trains: [.lats, .upperBack, .biceps],
        equipment: .barbell
    )
    package static let overheadPress = Exercise(
        id: "overhead-press",
        name: "Overhead Press",
        takesWeight: true,
        trains: [.frontDelts, .triceps],
        equipment: .barbell
    )
    package static let zercherSquat = Exercise(
        id: "zercher-squat",
        name: "Zercher Squat",
        takesWeight: true,
        trains: [.quads, .glutes, .core],
        equipment: .barbell
    )
    package static let romanianDeadlift = Exercise(
        id: "romanian-deadlift",
        name: "Romanian Deadlift",
        takesWeight: true,
        trains: [.hamstrings, .glutes, .lowerBack],
        equipment: .barbell
    )

    // Everything else, by name.
    package static let hipIRLiftOff = Exercise(
        id: "90-90-hip-ir-lift-off",
        name: "90/90 Hip IR Lift-off",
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
        takesWeight: true,
        trains: [.quads, .glutes],
        equipment: .dumbbell
    )
    package static let closeStanceSmithSquat = Exercise(
        id: "close-stance-smith-squat",
        name: "Close-Stance Smith Squat",
        takesWeight: true,
        trains: [.quads],
        equipment: .machine
    )
    package static let copenhagenPlank = Exercise(
        id: "copenhagen-plank",
        name: "Copenhagen Plank",
        timing: .hold,
        trains: [.core, .adductors],
        equipment: .bodyweight
    )
    package static let coreCircuit = Exercise(
        id: "core-circuit",
        name: "Core Circuit",
        trains: [.core],
        equipment: .other
    )
    package static let cossackSquat = Exercise(
        id: "cossack-squat",
        name: "Cossack Squat",
        takesWeight: true,
        trains: [.quads, .glutes, .adductors],
        equipment: .kettlebell
    )
    package static let bodyweightCossackSquat = Exercise(
        id: "cossack-squat-bw",
        name: "Cossack Squat (BW)",
        trains: [.quads, .glutes, .adductors],
        equipment: .bodyweight
    )
    package static let dbCurls = Exercise(
        id: "db-curls",
        name: "DB Curls",
        takesWeight: true,
        trains: [.biceps],
        equipment: .dumbbell
    )
    package static let dbHangHighPull = Exercise(
        id: "db-hang-high-pull",
        name: "DB Hang High Pull",
        takesWeight: true,
        trains: [.upperBack, .sideDelts, .glutes, .hamstrings],
        equipment: .dumbbell
    )
    package static let dips = Exercise(
        id: "dips",
        name: "Dips",
        takesWeight: true,
        load: .added,
        trains: [.chest, .triceps, .frontDelts],
        equipment: .other
    )
    package static let easyRun = Exercise(id: "easy-run", name: "Easy Run", equipment: .other)
    package static let facePulls = Exercise(
        id: "face-pulls",
        name: "Face Pulls",
        takesWeight: true,
        trains: [.rearDelts, .upperBack],
        equipment: .cable
    )
    package static let farmersCarry = Exercise(
        id: "farmers-carry",
        name: "Farmer's Carry",
        takesWeight: true,
        trains: [.core, .forearms],
        equipment: .dumbbell
    )
    package static let hammerRow = Exercise(
        id: "hammer-row",
        name: "Hammer Row",
        takesWeight: true,
        trains: [.lats, .upperBack, .biceps],
        equipment: .machine
    )
    package static let hipAbduction = Exercise(
        id: "hip-abduction",
        name: "Hip Abduction",
        takesWeight: true,
        trains: [.glutes],
        equipment: .machine
    )
    package static let hipAdduction = Exercise(
        id: "hip-adduction",
        name: "Hip Adduction",
        takesWeight: true,
        trains: [.adductors],
        equipment: .machine
    )
    package static let hipFlexorCurl = Exercise(
        id: "hip-flexor-curl",
        name: "Hip Flexor Curl",
        takesWeight: true,
        trains: [.hipFlexors],
        equipment: .other
    )
    package static let hipMobilityFlow = Exercise(
        id: "hip-mobility-flow",
        name: "Hip Mobility Flow",
        timing: .work,
        trains: [.glutes, .hipFlexors],
        equipment: .bodyweight
    )
    package static let hipThrust = Exercise(
        id: "hip-thrust",
        name: "Hip Thrust",
        takesWeight: true,
        trains: [.glutes],
        equipment: .barbell
    )
    package static let inclineDBPress = Exercise(
        id: "incline-db-press",
        name: "Incline DB Press",
        takesWeight: true,
        trains: [.chest, .frontDelts, .triceps],
        equipment: .dumbbell
    )
    package static let heavyKBSwings = Exercise(
        id: "kb-swings-heavy",
        name: "KB Swings (Heavy)",
        takesWeight: true,
        trains: [.glutes, .hamstrings, .lowerBack],
        equipment: .kettlebell
    )
    package static let landmineExplosiveRow = Exercise(
        id: "landmine-explosive-row",
        name: "Landmine Explosive Row",
        takesWeight: true,
        trains: [.lats, .upperBack, .biceps],
        equipment: .other
    )
    package static let landmineRotation = Exercise(
        id: "landmine-rotation",
        name: "Landmine Rotation",
        trains: [.core],
        equipment: .other
    )
    package static let latPulldown = Exercise(
        id: "lat-pulldown",
        name: "Lat Pulldown",
        takesWeight: true,
        trains: [.lats, .biceps],
        equipment: .cable
    )
    package static let lateralRaises = Exercise(
        id: "lateral-raises",
        name: "Lateral Raises",
        takesWeight: true,
        trains: [.sideDelts],
        equipment: .dumbbell
    )
    package static let lyingLegCurl = Exercise(
        id: "lying-leg-curl",
        name: "Lying Leg Curl",
        takesWeight: true,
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
        name: "Overhead Tricep Extension",
        takesWeight: true,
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
        trains: [.lats, .triceps],
        equipment: .machine
    )
    package static let snatchGripHighPull = Exercise(
        id: "snatch-grip-high-pull",
        name: "Snatch-Grip High Pull",
        takesWeight: true,
        trains: [.upperBack, .sideDelts, .glutes, .hamstrings],
        equipment: .barbell
    )
    package static let sprints = Exercise(
        id: "sprints",
        name: "Sprints",
        trains: [.hamstrings, .glutes],
        equipment: .bodyweight
    )
    package static let standingCalfRaises = Exercise(
        id: "standing-calf-raises",
        name: "Standing Calf Raises",
        takesWeight: true,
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
        takesWeight: true,
        trains: [.quads, .glutes],
        equipment: .other
    )
    package static let tricepPushdown = Exercise(
        id: "tricep-pushdown",
        name: "Tricep Pushdown",
        takesWeight: true,
        trains: [.triceps],
        equipment: .cable
    )
    package static let weightedPullUp = Exercise(
        id: "weighted-pull-up",
        name: "Weighted Pull-up",
        takesWeight: true,
        load: .added,
        trains: [.lats, .biceps],
        equipment: .other
    )
}
