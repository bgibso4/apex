import Testing
import Training

/// The steps of Ben's warm-ups, as his definitions write them (`apex-rn/src/data/*.json`, the three files agree).
/// The whole of each list was compared with those files by script when it was written; these pin its shape.
struct BuiltInProtocolsTests {
    /// Every protocol a session of his programs names, by name: warm-ups and post-workout alike.
    private let protocols: [String: TrainingProtocol] = Dictionary(
        Program.builtIn.flatMap(\.sessions).flatMap { $0.warmUp + $0.postWorkout }.map { ($0.name, $0) },
        uniquingKeysWith: { first, _ in first }
    )

    private func named(_ name: String) throws -> TrainingProtocol {
        try #require(protocols[name])
    }

    /// Each warm-up holds as many steps as his definition lists.
    @Test(arguments: [
        ("Jump Rope", 1), ("Full Ankle Protocol", 8), ("Abbreviated Ankle Protocol", 5), ("Dynamic Warmup", 10),
        ("Agility Drills", 7), ("Full Ankle + Mobility", 14),
    ])
    func aWarmUpHoldsItsDefinitionsSteps(name: String, count: Int) throws {
        #expect(try named(name).steps.count == count)
    }

    /// A row that says "N exercises" lists N steps: the line can never drift from its list.
    @Test func aCountedDetailAgreesWithItsSteps() {
        let counted = protocols.values.filter { $0.detail?.hasSuffix(" exercises") == true }

        #expect(counted.count == 3)
        for training in counted {
            #expect(training.detail == "\(training.steps.count) exercises", "\(training.name)")
        }
    }

    /// A finisher is one thing to do, so it has no steps to open.
    @Test func aFinisherHasNoSteps() throws {
        #expect(try named("KB Swings, Row, or Assault Bike").steps.isEmpty)
        #expect(try named("Row").steps.isEmpty)
    }

    /// The movement and the dose in his own words, first and last.
    @Test func theFullAnkleProtocolStartsAndEndsAsHisDefinitionDoes() throws {
        let steps = try named("Full Ankle Protocol").steps

        #expect(steps.first == TrainingProtocol.Step("Plantar Fascia Roll", dose: "30 sec/foot"))
        #expect(steps.last == TrainingProtocol.Step("Barefoot Cossack Squat", dose: "1×5/side"))
    }
}
