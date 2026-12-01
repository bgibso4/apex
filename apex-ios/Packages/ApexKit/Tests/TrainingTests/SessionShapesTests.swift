import Testing
import Training

/// The three shapes of set his programs have that are not "3 × 8", as Ben answered them on 2026-12-01
/// (`docs/specs/2026-11-30-live-workout-decisions.md`, 6), and how a session is known.
struct SessionShapesTests {
    private let programs = Program.builtIn

    private func exercises(_ id: String) -> [SessionExercise] {
        programs.flatMap { $0.sessions.flatMap(\.exercises) }.filter { $0.exercise.id == id }
    }

    /// 6a: three reps at the bar's weight, "then 1 box jump" in the target line. His definition says one rep (one
    /// combination): this is the one place the app's copy of his programs differs from it, on purpose.
    @Test func theCombinationIsThreeRepsThenAJump() throws {
        let combinations = exercises("trap-bar-squat-to-box-jump")
        #expect(combinations.count == 3)
        for combination in combinations {
            #expect(combination.note == "then 1 box jump")
            guard case .weeks(let weeks, _) = combination.plan else { throw Unexpected() }
            #expect(weeks.allSatisfy { $0.amount == .reps(3) })
        }
    }

    /// 6b: a round of the circuit is a tick and no number, his choice of exercises in the target line.
    @Test func theCircuitIsRounds() throws {
        let circuits = exercises("core-circuit")
        #expect(circuits.count == 8)
        for circuit in circuits {
            #expect(circuit.note == "2-3 exercises")
            guard case .weeks(let weeks, _) = circuit.plan else { throw Unexpected() }
            #expect(weeks.allSatisfy { $0 == SetWork(sets: 3, .round) })
        }
    }

    /// 6c and issue 152: the Copenhagen Plank is one timed set of a minute, "switch sides at 0:30" in its target
    /// line, never marked per side. His definitions say 30 s a side: the second written exception.
    @Test func thePlankIsAMinuteSwitchingSidesHalfway() throws {
        let planks = exercises("copenhagen-plank")
        #expect(planks.count == 2)
        for plank in planks {
            #expect(plank.note == "switch sides at 0:30")
            #expect(!plank.perSide)
            guard case .weeks(let weeks, _) = plank.plan else { throw Unexpected() }
            #expect(weeks.allSatisfy { $0.amount == .seconds(60) })
        }
    }

    /// 6c: the exercises his definitions mark "per side" are marked, and no other but the Copenhagen Plank.
    @Test func perSideIsMarkedWhereHisDefinitionsSaySo() {
        let marked = Set(programs.flatMap { $0.sessions.flatMap(\.exercises) }.filter(\.perSide).map(\.exercise.id))
        #expect(
            marked == [
                "bulgarian-split-squat", "hammer-row", "cossack-squat", "cossack-squat-bw", "step-out-squat",
                "90-90-hip-ir-lift-off", "landmine-rotation", "one-foot-lateral-box-jump",
            ])
    }

    /// A workout is stored with its session's id: no two sessions of a program share one.
    @Test func everySessionOfAProgramHasItsOwnID() {
        for program in programs {
            let ids = program.sessions.map(\.id)
            #expect(Set(ids).count == ids.count, "\(program.id)")
            #expect(ids.allSatisfy { !$0.isEmpty && $0.allSatisfy { $0.isLowercase || $0.isNumber || $0 == "-" } })
        }
        #expect(programs[0].sessions[0].id == "athletic-power-conditioning")
    }

    private struct Unexpected: Error {}
}
