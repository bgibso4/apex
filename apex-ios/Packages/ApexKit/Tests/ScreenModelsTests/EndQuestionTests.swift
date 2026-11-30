import ScreenModels
import Testing

/// What End program asks, on the overview demo's Pillars: eleven weeks from Monday 2026-08-03. The wording is the
/// design's (APEX README, Program actions).
struct EndQuestionTests {
    @Test func inARunItSaysTheWeekTheRunIsIn() throws {
        let question = EndQuestion(try .pillars())

        #expect(question.title == "End program?")
        #expect(question.message == "You’re in week 3 of 11. Your workouts stay in History.")
        #expect(question.confirm == "End Program")
    }

    /// Before the run's first day and past its last week there is no week to name.
    @Test(arguments: ["2026-08-02", "2026-10-19"])
    func outsideTheRunsWeeksItNamesNoWeek(today: String) throws {
        let question = EndQuestion(try .pillars(on: today))

        #expect(question.title == "End program?")
        #expect(question.message == "Your workouts stay in History.")
    }
}
