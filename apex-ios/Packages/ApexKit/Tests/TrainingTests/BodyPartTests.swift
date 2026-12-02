import Testing
import Training

/// History's filter needs every exercise tagged with the muscles it trains, and every session with its kind
/// (history-decisions, "Filter contents": "Body part needs each exercise tagged with the muscles it trains").
struct BodyPartTests {
    private let programs = Program.builtIn

    @Test func theBodyPartsAreTheDemosInItsOrder() {
        #expect(BodyPart.allCases.map(\.name) == ["Chest", "Back", "Shoulders", "Arms", "Legs", "Core"])
    }

    @Test func theSessionKindsAreNamed() {
        #expect(SessionKind.allCases.map(\.name) == ["Upper", "Lower", "Full body", "Run"])
    }

    /// Every exercise of Ben's programs trains a body part, but the run (cardio, which no body part names).
    @Test func everyBuiltInExerciseIsTagged() {
        let exercises = programs.flatMap { $0.sessions.flatMap(\.exercises).map(\.exercise) }
        let untagged = Set(exercises.filter(\.bodyParts.isEmpty).map(\.id))
        #expect(untagged == ["easy-run"])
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
