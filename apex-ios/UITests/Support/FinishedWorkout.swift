import XCTest

extension XCTestCase {
    /// The app from a fresh database with Pillars Hypertrophy started today and today's session (its first, so
    /// nothing depends on the weekday) started on the Workout tab and finished through the menu and the skip sheet:
    /// nothing was logged, so every exercise is listed there. It returns on the Workout tab, past Workout complete.
    @MainActor
    func launchWithTodaysWorkoutFinished() -> XCUIApplication {
        let app = launchApp(["-FreshData"])
        XCTAssertTrue(app.staticTexts["No Active Program"].appears(within: 10), failure(in: app, "Home did not appear"))
        app.buttons["Choose a program"].tap()
        XCTAssertTrue(app.navigationBars["Programs"].appears(within: 5), failure(in: app, "Programs did not open"))
        app.buttons["program.pillars-hypertrophy"].tap()
        startProgram(in: app, until: app.staticTexts["Week 1 of 6"])
        XCTAssertTrue(app.staticTexts["Week 1 of 6"].appears(within: 5), failure(in: app, "The program did not start"))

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
