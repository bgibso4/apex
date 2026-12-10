import Foundation
import Testing

@testable import Training

/// Rows the old app wrote in its own words: a finisher as its whole line, a note with the spaces typed around it.
extension CarryOverTests {
    /// Pillars' Monday, whose finisher is "5-8 min: KB Swings, Row, or Assault Bike".
    private static func monday(ticking name: String) -> OldRecords {
        OldRecords(
            programs: [Self.run()],
            sessions: [
                Self.session(
                    day: "monday",
                    date: "2026-08-10",
                    started: "2026-08-10T22:30:00.000Z",
                    completed: "2026-08-10T23:40:00.000Z")
            ],
            sets: [Self.set(1, exercise: "barbell_row", loggedAt: "2026-08-10T22:40:00.000Z")],
            protocols: [OldRecords.ProtocolRow(sessionID: "s1", type: "conditioning", name: name, completed: true)])
    }

    @Test func aFinisherTickedAsItsWholeLineComesOverAsTheFinisher() throws {
        let carried = CarryOver(Self.monday(ticking: "5-8 min: KB Swings, Row, or Assault Bike"), zone: Self.zone)

        let workout = try #require(carried.runs.first?.workouts.first)
        #expect(workout.ticked == [ProtocolTick(.postWorkout, "KB Swings, Row, or Assault Bike")])
        #expect(carried.report.leftOut.isEmpty)
    }

    @Test func aFinisherTickedByItsNameAloneStillComesOver() throws {
        let carried = CarryOver(Self.monday(ticking: "KB Swings, Row, or Assault Bike"), zone: Self.zone)

        let workout = try #require(carried.runs.first?.workouts.first)
        #expect(workout.ticked == [ProtocolTick(.postWorkout, "KB Swings, Row, or Assault Bike")])
    }

    @Test func anotherSessionsFinisherOrAnotherTimeIsLeftOut() {
        for line in ["5-8 min: Jump Rope, Assault Bike, or Row", "10 min: KB Swings, Row, or Assault Bike"] {
            let carried = CarryOver(Self.monday(ticking: line), zone: Self.zone)

            #expect(carried.runs.first?.workouts.first?.ticked == [], "\(line)")
            #expect(carried.report.leftOut == [.protocolNotInSession: 1], "\(line)")
        }
    }

    @Test func notesComeOverTrimmed() throws {
        var session = Self.session()
        session.notes = "  Felt strong \n"
        let old = OldRecords(
            programs: [Self.run()],
            sessions: [session],
            sets: [Self.set(1)],
            exerciseNotes: [OldRecords.ExerciseNote(sessionID: "s1", exerciseID: "back_squat", text: "Belt  \n")])

        let workout = try #require(CarryOver(old, zone: Self.zone).runs.first?.workouts.first)

        #expect(workout.notes == WorkoutNotes([nil: "Felt strong", "back-squat": "Belt"]))
    }
}
