/// The protocols of Ben's programs, as his definitions state them. A warm-up: the name, about how long it takes,
/// and what it is made of. Post-workout: his conditioning finisher (Ben, 2026-11-30, issue 138: "The finisher
/// should be the post-workout protocol").
extension TrainingProtocol {
    /// A session's conditioning finisher, from its line as his definition writes it. What comes before the first
    /// ": " is how long, the row's right ("5-8 min"); what follows is what to do, its name ("KB Swings, Row, or
    /// Assault Bike"). A line with no time is the name alone ("Row"). Nothing is estimated.
    static func finisher(_ line: String) -> TrainingProtocol {
        guard let colon = line.firstRange(of: ": ") else { return TrainingProtocol(line) }
        return TrainingProtocol(String(line[colon.upperBound...]), detail: String(line[..<colon.lowerBound]))
    }

    static let finisherSwings = finisher("5-8 min: KB Swings, Row, or Assault Bike")
    static let finisherRope = finisher("5-8 min: Jump Rope, Assault Bike, or Row")
    static let finisherBike = finisher("5-8 min: Assault Bike, Row, or Speed Rope")
    static let finisherRow = finisher("Row")

    // The warm-ups' steps: each step's `name` and `prescription` in his definitions (`apex-rn/src/data/*.json`, the
    // three files agree), compared by script when written. Its `notes` and `progression` are not kept: the design
    // draws neither (APEX README, "Warm-up and Post-workout tabs": number, movement, dose).
    static let jumpRope = TrainingProtocol(
        "Jump Rope",
        minutes: 3,
        steps: [
            Step("Jump Rope", dose: "3 min continuous")
        ])
    static let fullAnkle = TrainingProtocol(
        "Full Ankle Protocol",
        minutes: 10,
        detail: "8 exercises",
        steps: [
            Step("Plantar Fascia Roll", dose: "30 sec/foot"),
            Step("Calf SMR", dose: "30 sec/side"),
            Step("Banded Ankle Mobilization", dose: "2×10 reps/side"),
            Step("Short Foot Exercise (Doming)", dose: "3×8 sec holds"),
            Step("Toe Yoga", dose: "2×8 reps"),
            Step("Single-Leg Balance", dose: "2×20 sec/side"),
            Step("Wall Ankle Mobilization (K2W)", dose: "2×10 reps/side"),
            Step("Barefoot Cossack Squat", dose: "1×5/side"),
        ])
    static let shortAnkle = TrainingProtocol(
        "Abbreviated Ankle Protocol",
        minutes: 5,
        detail: "5 exercises",
        steps: [
            Step("Plantar Fascia Roll", dose: "30 sec/foot"),
            Step("Short Foot Exercise (Standing)", dose: "2×8 sec holds"),
            Step("Toe Yoga", dose: "1×8 reps"),
            Step("Wall Ankle Mobilization (3-way)", dose: "8 reps each direction/side"),
            Step("Single-Leg Balance (Eyes Closed)", dose: "2×15 sec/side"),
        ])
    static let dynamicWarmUp = TrainingProtocol(
        "Dynamic Warmup",
        minutes: 5,
        detail: "Pick 3 to 5",
        steps: [
            Step("Leg Swings (Front-to-Back)", dose: "10/side"),
            Step("Leg Swings (Lateral)", dose: "10/side"),
            Step("Banded Hip Activation (Monster Walks)", dose: "10/direction"),
            Step("Banded Hip Activation (Clamshells)", dose: "10/side"),
            Step("Walking Lunges with Rotation", dose: "5/side"),
            Step("Band Pull-Aparts", dose: "15-20 reps"),
            Step("Band Dislocates", dose: "10 reps"),
            Step("Banded External Rotations", dose: "10/side"),
            Step("Scapular Push-ups", dose: "10 reps"),
            Step("Arm Circles", dose: "10 forward + 10 backward"),
        ])
    static let agilityDrills = TrainingProtocol(
        "Agility Drills",
        minutes: 7,
        detail: "Pick 3 to 4",
        steps: [
            Step("Lateral Shuffles", dose: "5-10 yards, 4-6 reps"),
            Step("Carioca / Grapevine", dose: "10 yards, 3-4 reps/direction"),
            Step("Quick Feet in Place", dose: "3×10-15 sec"),
            Step("Skater Bounds", dose: "3×8/side"),
            Step("Single-Leg Lateral Hops", dose: "3×8/side"),
            Step("180-Degree Squat Jumps", dose: "3×6"),
            Step("Lateral Box Step-Overs", dose: "3×10"),
        ])
    static let ankleAndMobility = TrainingProtocol(
        "Full Ankle + Mobility",
        minutes: 18,
        detail: "14 exercises",
        steps: [
            Step("Plantar Fascia Roll", dose: "30 sec/foot"),
            Step("Calf SMR", dose: "30 sec/side"),
            Step("Banded Ankle Mobilization", dose: "2×10 reps/side"),
            Step("Short Foot Exercise", dose: "3×8 sec holds"),
            Step("Toe Yoga", dose: "2×8 reps"),
            Step("Single-Leg Balance", dose: "2×20 sec/side"),
            Step("Wall Ankle Mobilization", dose: "2×10 reps/side"),
            Step("Barefoot Cossack Squat", dose: "1×5/side"),
            Step("Hip 90/90 Switches", dose: "8/side + extra LEFT IR"),
            Step("Leg Swings (Front-to-Back)", dose: "10/side"),
            Step("Leg Swings (Lateral)", dose: "10/side"),
            Step("Walking Lunges with Rotation", dose: "5/side"),
            Step("Glute Bridges", dose: "2×10"),
            Step("Bodyweight Squats", dose: "10 reps"),
        ])
}
