import Testing
import Training

/// History's filter needs every exercise tagged with the muscles it trains, and every session with its kind
/// (history-decisions, "Filter contents": "Body part needs each exercise tagged with the muscles it trains").
struct BodyPartTests {
    private let programs = Program.builtIn

    @Test func theBodyPartsAreTheDemosInItsOrder() {
        #expect(BodyPart.allCases.map(\.name) == ["Chest", "Back", "Shoulders", "Arms", "Legs", "Core"])
    }

    /// The summary's Body part balance names the muscles under each group (summary-decisions 3b, locked), in the
    /// locked list's order; Chest and Core are each their own one muscle. Adductors, Hip flexors and Forearms are
    /// what Ben's programs train that the list leaves out (plan 2026-12-02-program-summary, NEEDS BEN 20).
    /// The catalogue's four join (the catalogue page, 2026-12-22, "Properties": "Obliques (under Core) · Rotator
    /// cuff (under Shoulders) · Shins (under Legs) · Neck (under Back, pick 3)"), each last in its group.
    @Test func eachGroupHasItsMuscles() {
        let muscles = Dictionary(uniqueKeysWithValues: BodyPart.allCases.map { ($0, $0.muscles.map(\.name)) })
        #expect(muscles[.legs] == ["Quads", "Glutes", "Hamstrings", "Calves", "Adductors", "Hip flexors", "Shins"])
        #expect(muscles[.back] == ["Lats", "Upper back", "Lower back", "Neck"])
        #expect(muscles[.chest] == ["Chest"])
        #expect(muscles[.shoulders] == ["Front delts", "Rear delts", "Side delts", "Rotator cuff"])
        #expect(muscles[.arms] == ["Triceps", "Biceps", "Forearms"])
        #expect(muscles[.core] == ["Core", "Obliques"])
    }

    /// An exercise's body parts are its muscles' groups: one fact, written once.
    @Test func anExercisesPartsAreItsMusclesGroups() {
        let exercise = Exercise(id: "x", name: "X", trains: [.quads, .glutes, .core])
        #expect(exercise.bodyParts == [.legs, .core])
    }

    @Test func theSessionKindsAreNamed() {
        #expect(SessionKind.allCases.map(\.name) == ["Upper", "Lower", "Full body", "Run"])
    }

    /// Every exercise of every built-in program has its muscles, but the run (cardio, which no muscle names): what
    /// History's Body part filter and the summary's Body part balance count.
    @Test func everyBuiltInExerciseHasItsMuscles() {
        let exercises = programs.flatMap { $0.sessions.flatMap(\.exercises).map(\.exercise) }
        let untagged = Set(exercises.filter(\.muscles.isEmpty).map(\.id))
        #expect(untagged == ["easy-run"])
    }

    /// Ben, 2026-12-03 (decisions page, card 18, "Add all"): the movers each was missing. Front delts to Bench,
    /// Dips and Plyo Push-up; Triceps to both inclines; Biceps to Lat Pulldown and the rows; legs (the hip's
    /// extensors, Glutes and Hamstrings) to the high pulls.
    @Test func theMissingMoversAreAdded() {
        let added: [(Exercise, Muscle)] = [
            (.benchPress, .frontDelts), (.dips, .frontDelts), (.plyoPushUp, .frontDelts),
            (.inclineBenchPress, .triceps), (.inclineDBPress, .triceps),
            (.latPulldown, .biceps), (.barbellRow, .biceps), (.hammerRow, .biceps), (.landmineExplosiveRow, .biceps),
            (.dbHangHighPull, .glutes), (.dbHangHighPull, .hamstrings),
            (.snatchGripHighPull, .glutes), (.snatchGripHighPull, .hamstrings),
        ]
        for (exercise, muscle) in added {
            #expect(exercise.muscles.contains(muscle), "\(exercise.name) · \(muscle.name)")
        }
        #expect(Exercise.benchPress.bodyParts.contains(.shoulders))
        #expect(Exercise.latPulldown.bodyParts.contains(.arms))
        #expect(Exercise.dbHangHighPull.bodyParts.contains(.legs))
    }

    /// Ben, 2026-12-03 (decisions page, card 19, "No, leave both out"): the built-in mobility and conditioning work
    /// counts toward no body part. Its muscles stay, for History's filter and Exercise detail. An exercise Ben adds
    /// always counts.
    @Test func mobilityAndConditioningAreOutOfBalance() {
        let out: [Exercise] = [.hipMobilityFlow, .hipIRLiftOff, .skiErgIntervals, .sprints]
        #expect(out.allSatisfy { !$0.countsTowardBalance && !$0.muscles.isEmpty })
        #expect(Exercise.backSquat.countsTowardBalance)
        #expect(Exercise(id: "B6F1C0DE-0000-4000-8000-000000000001", name: "Sled Push").countsTowardBalance)
    }

    @Test func everyBuiltInSessionHasAKind() {
        for program in programs {
            for session in program.sessions {
                #expect(session.kind != nil, "\(program.name) · \(session.name)")
            }
        }
    }

    @Test func bensSessionsAreOfTheirKinds() throws {
        let pillars = try #require(programs.first { $0.id == "pillars" })
        let kinds = Dictionary(uniqueKeysWithValues: pillars.sessions.map { ($0.name, $0.kind) })
        #expect(kinds["Athletic Power & Conditioning"] == .fullBody)
        #expect(kinds["Upper Strength · Heavy Pull"] == .upper)
        #expect(kinds["Run + Hips"] == .run)
        #expect(kinds["Upper Power · Push/Explosive"] == .upper)
        #expect(kinds["Lower Strength & Development"] == .lower)
        #expect(kinds["Athletic Lower & Agility"] == .lower)
    }
}
