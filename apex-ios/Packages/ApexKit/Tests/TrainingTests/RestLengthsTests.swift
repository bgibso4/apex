import Testing
import Training

/// How long a rest is: by kind of exercise, as part of the program (Ben, 2026-12-01, 11).
struct RestLengthsTests {
    @Test func hisProgramsRestByKindWithHisNumbers() {
        for program in Program.builtIn {
            #expect(
                program.rests == RestLengths(mainLift: 180, accessory: 120, afterRound: 60, other: 60), "\(program.id)"
            )
        }
    }

    @Test func aRestIsTheKindsLength() {
        let rests = RestLengths(mainLift: 180, accessory: 120, afterRound: 60, other: 45)
        #expect(rests.seconds(after: .mainLift) == 180)
        #expect(rests.seconds(after: .accessory) == 120)
        #expect(rests.seconds(after: .round) == 60)
        #expect(rests.seconds(after: .other) == 45)
    }
}
