import Foundation
import Testing

@testable import Training

/// Rows the new tables would refuse, rows that repeat, and rows of nothing: each is left out and counted, and
/// the rest still comes over (one refused row would stop the whole import).
extension CarryOverTests {
    @Test func aSetOrProgressionTheTablesCannotHoldIsLeftOut() throws {
        var heavy = Self.set(2)
        heavy.pounds = 22_500
        var negative = Self.set(3)
        negative.reps = -1
        let old = OldRecords(
            programs: [Self.run()],
            sessions: [Self.session()],
            sets: [Self.set(1), heavy, negative],
            adjustments: [
                Self.adjustment(10_000, "easy", at: "2026-08-09 23:39:00")
            ])

        let carried = CarryOver(old, zone: Self.zone)

        #expect(carried.report.leftOut == [.outsideTable: 3])
        #expect(carried.report.written.sets == 1)
        #expect(carried.report.written.answers == 0)
    }

    @Test func rowsRepeatingOneThatCameOverAndBlankNotesAreCounted() throws {
        let tick = OldRecords.ProtocolRow(sessionID: "s1", type: "warmup", name: "Jump Rope", completed: true)
        let old = OldRecords(
            programs: [Self.run()],
            sessions: [Self.session()],
            sets: [Self.set(1)],
            protocols: [tick, tick],
            exerciseNotes: [OldRecords.ExerciseNote(sessionID: "s1", exerciseID: "back_squat", text: "  ")],
            adjustments: [
                Self.adjustment(230, "easy", at: "2026-08-09 23:39:00"),
                Self.adjustment(220, "misses", at: "2026-08-09 23:40:00"),
            ])

        let carried = CarryOver(old, zone: Self.zone)

        #expect(carried.report.leftOut == [.repeated: 2, .blank: 1])
        let workout = try #require(carried.runs.first?.workouts.first)
        #expect(workout.answers["back-squat"]?.offer == Progression(direction: .stepDown, pounds: 220))
    }

    @Test func aRowOfASessionNotInTheFileIsCounted() {
        let old = OldRecords(
            programs: [Self.run()],
            sessions: [Self.session()],
            sets: [Self.set(1), Self.set(1, session: "deleted")],
            adjustments: [
                Self.adjustment(230, "easy", at: "2026-08-09 23:39:00", session: "deleted")
            ])

        #expect(CarryOver(old, zone: Self.zone).report.leftOut == [.withWhatHeldIt: 2])
    }

    @Test func onlyTheLatestRunTheOldAppCalledActiveStaysOpen() {
        let old = OldRecords(programs: [
            Self.run("earlier", on: "2026-05-03"),
            Self.run("later", on: "2026-08-02"),
        ])

        #expect(CarryOver(old, zone: Self.zone).runs.map(\.endedOn?.iso) == ["2026-05-03", nil])
    }

    /// A progression the old app recorded as accepted, of Back Squat.
    static func adjustment(
        _ pounds: Double, _ reason: String, at createdAt: String, session: String = "s1"
    ) -> OldRecords.Adjustment {
        OldRecords.Adjustment(
            sessionID: session,
            exerciseID: "back_squat",
            newPounds: pounds,
            reason: reason,
            createdAt: createdAt)
    }
}
