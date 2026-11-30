/// The exercises of the programs that come with the app, named as Ben's programs name them. An exercise two
/// programs share is one exercise: what is kept of it (a main lift's est. 1RM) is kept once, by its id. An id is
/// the name in lowercase with hyphens, and stays as it is when a name changes.
extension Exercise {
    // The main lifts.
    package static let backSquat = Exercise(id: "back-squat", name: "Back Squat")
    package static let benchPress = Exercise(id: "bench-press", name: "Bench Press")
    package static let inclineBenchPress = Exercise(id: "incline-bench-press", name: "Incline Bench Press")
    package static let barbellRow = Exercise(id: "barbell-row", name: "Barbell Row")
    package static let overheadPress = Exercise(id: "overhead-press", name: "Overhead Press")
    package static let zercherSquat = Exercise(id: "zercher-squat", name: "Zercher Squat")
    package static let romanianDeadlift = Exercise(id: "romanian-deadlift", name: "Romanian Deadlift")

    // Everything else, by name.
    package static let hipIRLiftOff = Exercise(id: "90-90-hip-ir-lift-off", name: "90/90 Hip IR Lift-off")
    package static let boxJump = Exercise(id: "box-jump", name: "Box Jump")
    package static let bulgarianSplitSquat = Exercise(id: "bulgarian-split-squat", name: "Bulgarian Split Squat")
    package static let closeStanceSmithSquat = Exercise(
        id: "close-stance-smith-squat", name: "Close-Stance Smith Squat")
    package static let copenhagenPlank = Exercise(id: "copenhagen-plank", name: "Copenhagen Plank")
    package static let coreCircuit = Exercise(id: "core-circuit", name: "Core Circuit")
    package static let cossackSquat = Exercise(id: "cossack-squat", name: "Cossack Squat")
    package static let bodyweightCossackSquat = Exercise(id: "cossack-squat-bw", name: "Cossack Squat (BW)")
    package static let dbCurls = Exercise(id: "db-curls", name: "DB Curls")
    package static let dbHangHighPull = Exercise(id: "db-hang-high-pull", name: "DB Hang High Pull")
    package static let dips = Exercise(id: "dips", name: "Dips")
    package static let easyRun = Exercise(id: "easy-run", name: "Easy Run")
    package static let facePulls = Exercise(id: "face-pulls", name: "Face Pulls")
    package static let farmersCarry = Exercise(id: "farmers-carry", name: "Farmer's Carry")
    package static let hammerRow = Exercise(id: "hammer-row", name: "Hammer Row")
    package static let hipAbduction = Exercise(id: "hip-abduction", name: "Hip Abduction")
    package static let hipAdduction = Exercise(id: "hip-adduction", name: "Hip Adduction")
    package static let hipFlexorCurl = Exercise(id: "hip-flexor-curl", name: "Hip Flexor Curl")
    package static let hipMobilityFlow = Exercise(id: "hip-mobility-flow", name: "Hip Mobility Flow")
    package static let hipThrust = Exercise(id: "hip-thrust", name: "Hip Thrust")
    package static let inclineDBPress = Exercise(id: "incline-db-press", name: "Incline DB Press")
    package static let heavyKBSwings = Exercise(id: "kb-swings-heavy", name: "KB Swings (Heavy)")
    package static let landmineExplosiveRow = Exercise(id: "landmine-explosive-row", name: "Landmine Explosive Row")
    package static let landmineRotation = Exercise(id: "landmine-rotation", name: "Landmine Rotation")
    package static let latPulldown = Exercise(id: "lat-pulldown", name: "Lat Pulldown")
    package static let lateralRaises = Exercise(id: "lateral-raises", name: "Lateral Raises")
    package static let lyingLegCurl = Exercise(id: "lying-leg-curl", name: "Lying Leg Curl")
    package static let oneFootLateralBoxJump = Exercise(
        id: "one-foot-lateral-box-jump", name: "One-Foot Lateral Box Jump")
    package static let overheadTricepExtension = Exercise(
        id: "overhead-tricep-extension", name: "Overhead Tricep Extension")
    package static let plyoPushUp = Exercise(id: "plyo-push-up", name: "Plyo Push-up")
    package static let pogoHops = Exercise(id: "pogo-hops", name: "Pogo Hops")
    package static let skiErgIntervals = Exercise(id: "skierg-intervals", name: "SkiErg Intervals")
    package static let snatchGripHighPull = Exercise(id: "snatch-grip-high-pull", name: "Snatch-Grip High Pull")
    package static let sprints = Exercise(id: "sprints", name: "Sprints")
    package static let standingCalfRaises = Exercise(id: "standing-calf-raises", name: "Standing Calf Raises")
    package static let stepOutSquat = Exercise(id: "step-out-squat", name: "Step-Out Squat")
    package static let trapBarSquatToBoxJump = Exercise(
        id: "trap-bar-squat-to-box-jump", name: "Trap Bar Squat to Box Jump")
    package static let tricepPushdown = Exercise(id: "tricep-pushdown", name: "Tricep Pushdown")
    package static let weightedPullUp = Exercise(id: "weighted-pull-up", name: "Weighted Pull-up")
}
