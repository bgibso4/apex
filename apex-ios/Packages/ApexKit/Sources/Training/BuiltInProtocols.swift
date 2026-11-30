/// The warm-up protocols of Ben's programs, as his definitions state them: the name, about how long each takes,
/// and what it is made of. His programs state no post-workout protocol.
extension TrainingProtocol {
    static let jumpRope = TrainingProtocol("Jump Rope", minutes: 3)
    static let fullAnkle = TrainingProtocol("Full Ankle Protocol", minutes: 10, detail: "8 exercises")
    static let shortAnkle = TrainingProtocol("Abbreviated Ankle Protocol", minutes: 5, detail: "5 exercises")
    static let dynamicWarmUp = TrainingProtocol("Dynamic Warmup", minutes: 5, detail: "Pick 3 to 5")
    static let agilityDrills = TrainingProtocol("Agility Drills", minutes: 7, detail: "Pick 3 to 4")
    static let ankleAndMobility = TrainingProtocol("Full Ankle + Mobility", minutes: 18, detail: "14 exercises")
}
