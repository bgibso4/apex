import XCTest

extension XCTestCase {
    /// The app from a fresh database with Pillars Hypertrophy started today, the journeys' Thursday (`JourneyDay`),
    /// and today's session (its first) started on the Workout tab and finished through the menu and the skip sheet:
    /// nothing was logged, so every exercise is listed there. It returns on the Workout tab, past Workout complete.
    @MainActor
    func launchWithTodaysWorkoutFinished() -> XCUIApplication {
        // Pillars Hypertrophy, running from today (`-Running`): today's session is its first.
        let app = launchApp(["-FreshData", "-Maxes", "-Running", "pillars-hypertrophy"])
        XCTAssertTrue(app.staticTexts["Week 1 of 6"].appears(within: 10), failure(in: app, "The program did not start"))

        app.tabBars.buttons["Workout"].tap()
        app.buttons["Start Workout"].tap()
        XCTAssertTrue(app.buttons["live.end"].appears(within: 5), failure(in: app, "The workout did not start"))
        app.buttons["More"].tap()
        app.buttons["Finish workout"].tap()
        let finish = app.buttons["skip.finish"]
        XCTAssertTrue(finish.appears(within: 5), failure(in: app, "Finish workout did not open the skip sheet"))
        finish.tap()
        let complete = app.buttons["Done"]
        XCTAssertTrue(complete.appears(within: 5), failure(in: app, "Finish did not land on Workout complete"))
        complete.tap()
        return app
    }
}
