import Core
import Testing
import Training

/// Swap's Suggested (APEX README, "Workout session, Swap"; plan 1 in seg5v, decision 1's default): what may stand
/// in for the planned exercise, at most four, ordered by the reason picked.
struct SwapSuggestionsTests {
    private let today: Day
    /// The back and the arms, as the row trains them.
    private let pull: Set<Muscle> = [.lats, .biceps]

    init() throws {
        today = try #require(Day(iso: "2026-08-20"))
    }

    private func exercise(
        _ id: String, _ muscles: Set<Muscle>, _ equipment: Equipment?, timing: Exercise.Timing? = nil
    ) -> Exercise {
        Exercise(
            id: id,
            name: id,
            countedBy: timing.map { .time(clock: $0) } ?? .reps,
            trains: muscles,
            equipment: equipment
        )
    }

    private func candidate(_ exercise: Exercise, daysAgo: Int? = nil, archived: Bool = false)
        -> SwapSuggestions.Candidate
    {
        .init(exercise: exercise, lastDay: daysAgo.map { today.adding(days: -$0) }, isArchived: archived)
    }

    private var row: Exercise { exercise("barbell-row", [.lats, .upperBack, .biceps], .barbell) }

    private func suggested(
        _ candidates: [SwapSuggestions.Candidate], held: Set<Exercise.ID> = [], reason: SwapReason? = nil
    ) -> [Exercise.ID] {
        SwapSuggestions.suggested(for: row, among: candidates, excluding: held, because: reason).map(\.id)
    }

    @Test func sameMusclesAndLiftTypeOnly() {
        let ids = suggested(
            [
                candidate(row),
                candidate(exercise("dumbbell-row", [.lats, .upperBack, .biceps], .dumbbell)),
                candidate(exercise("pulldown", [.lats, .biceps], .cable)),
                // Shares the arms only: a curl does not stand in for a row, nor a press.
                candidate(exercise("curl", [.biceps], .dumbbell)),
                candidate(exercise("bench", [.chest, .triceps, .frontDelts], .barbell)),
                // The back alone, or the back and shoulders: not the same muscles.
                candidate(exercise("straight-arm-pulldown", [.lats], .cable)),
                // The back and the arms, but a muscle the row does not train.
                candidate(exercise("skierg", [.lats, .triceps], .machine)),
                candidate(exercise("face-pulls", [.rearDelts, .upperBack], .cable)),
                // The same muscles, but a timed set does not stand in for sets of reps.
                candidate(exercise("hang", [.lats, .biceps], .bodyweight, timing: .hold)),
                candidate(exercise("archived-row", pull, .machine), archived: true),
                candidate(exercise("held-row", pull, .cable)),
            ], held: ["held-row"])
        #expect(ids == ["dumbbell-row", "pulldown"])
    }

    @Test func atMostFour() {
        let rows = (1...6).map { (day: Int) in candidate(exercise("row-\(day)", pull, .cable), daysAgo: day) }
        #expect(suggested(rows) == ["row-1", "row-2", "row-3", "row-4"])
    }

    @Test func withNoReasonTheMostRecentLeads() {
        let candidates = [
            candidate(exercise("never-b", pull, .cable)),
            candidate(exercise("never-a", pull, .cable)),
            candidate(exercise("month", pull, .machine), daysAgo: 30),
            candidate(exercise("week", pull, .bodyweight), daysAgo: 7),
        ]
        #expect(suggested(candidates) == ["week", "month", "never-a", "never-b"])
        #expect(suggested(candidates, reason: .preferAnother) == ["week", "month", "never-a", "never-b"])
    }

    @Test func machineBusyPutsMachinesLast() {
        let candidates = [
            candidate(exercise("machine", pull, .machine), daysAgo: 1),
            candidate(exercise("cable", pull, .cable), daysAgo: 2),
            candidate(exercise("bodyweight", pull, .bodyweight)),
        ]
        #expect(suggested(candidates) == ["machine", "cable", "bodyweight"])
        #expect(suggested(candidates, reason: .machineBusy) == ["cable", "bodyweight", "machine"])
    }

    @Test func machineBusyChoosesTheFourBeforeItCuts() {
        let machines = (1...4).map { (day: Int) in candidate(exercise("machine-\(day)", pull, .machine), daysAgo: day) }
        let ids = suggested(machines + [candidate(exercise("free", pull, .dumbbell))], reason: .machineBusy)
        #expect(ids == ["free", "machine-1", "machine-2", "machine-3"])
    }

    /// The demo's ranks (`REASONS`): No equipment and It hurts put Inverted Row first and keep the rest's order.
    @Test func noEquipmentPutsBodyweightFirst() {
        #expect(suggested(threeDone, reason: .noEquipment) == ["bodyweight", "barbell", "machine", "dumbbell"])
    }

    @Test func itHurtsPutsBodyweightFirst() {
        #expect(suggested(threeDone, reason: .itHurts) == ["bodyweight", "barbell", "machine", "dumbbell"])
    }

    /// Three done, newest first, and a bodyweight one never done.
    private var threeDone: [SwapSuggestions.Candidate] {
        [
            candidate(exercise("barbell", pull, .barbell), daysAgo: 1),
            candidate(exercise("machine", pull, .machine), daysAgo: 2),
            candidate(exercise("dumbbell", pull, .dumbbell), daysAgo: 3),
            candidate(exercise("bodyweight", pull, .bodyweight)),
        ]
    }

    @Test func whyItFitsNamesTheEquipment() {
        let why = { (equipment: Equipment?) in
            SwapSuggestions.whyItFits(self.exercise("x", [.lats], equipment))
        }
        #expect(why(.dumbbell) == "Same muscles · dumbbells")
        #expect(why(.machine) == "Same muscles · machine")
        #expect(why(.barbell) == "Same muscles · barbell")
        #expect(why(.cable) == "Same muscles · cable")
        #expect(why(.kettlebell) == "Same muscles · kettlebell")
        #expect(why(.bodyweight) == "Same muscles · nothing needed")
        #expect(why(.smithMachine) == "Same muscles · smith machine")
        #expect(why(.ezBar) == "Same muscles · EZ bar")
        #expect(why(.cardioMachine) == "Same muscles · cardio machine")
        #expect(why(.other) == "Same muscles")
        #expect(why(nil) == "Same muscles")
    }
}
