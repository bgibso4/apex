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

    static let jumpRope = TrainingProtocol("Jump Rope", minutes: 3)
    static let fullAnkle = TrainingProtocol("Full Ankle Protocol", minutes: 10, detail: "8 exercises")
    static let shortAnkle = TrainingProtocol("Abbreviated Ankle Protocol", minutes: 5, detail: "5 exercises")
    static let dynamicWarmUp = TrainingProtocol("Dynamic Warmup", minutes: 5, detail: "Pick 3 to 5")
    static let agilityDrills = TrainingProtocol("Agility Drills", minutes: 7, detail: "Pick 3 to 4")
    static let ankleAndMobility = TrainingProtocol("Full Ankle + Mobility", minutes: 18, detail: "14 exercises")
}
