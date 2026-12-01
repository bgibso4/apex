import XCTest

/// History: a program started, today's session started and finished from the Workout tab, then Home's This week
/// card opens History, which lists it under its run; a search that matches nothing says so, and clearing it brings
/// the row back. Nothing depends on the weekday: a program started today has a session today (its first), and
/// the row is found by what it says of its sets, never by a session's name.
@MainActor
final class HistoryJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAFinishedWorkoutIsListedAndFound() {
        let app = launchApp(["-FreshData"])
        XCTAssertTrue(app.staticTexts["No Active Program"].appears(within: 10), failure(in: app, "Home did not appear"))
        app.buttons["Choose a program"].tap()
        XCTAssertTrue(app.navigationBars["Programs"].appears(within: 5), failure(in: app, "Programs did not open"))
        app.buttons["program.pillars-hypertrophy"].tap()
        app.buttons["Start program"].tap()
        XCTAssertTrue(app.staticTexts["Week 1 of 6"].appears(within: 5), failure(in: app, "The program did not start"))

        finishTodaysWorkout(in: app)

        app.tabBars.buttons["Home"].tap()
        app.buttons["home.thisWeek"].tap()
        let group = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Pillars Hypertrophy · '"))
            .firstMatch
        XCTAssertTrue(group.appears(within: 5), failure(in: app, "History did not open on the run"))
        let row = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '0 of '")).firstMatch
        XCTAssertTrue(row.exists, failure(in: app, "The finished workout is not listed"))
        XCTAssertTrue(app.staticTexts["1 session"].exists, failure(in: app, "The run's count is not 1 session"))

        let search = app.textFields["history.search"]
        search.tap()
        search.typeText("zzz")
        XCTAssertTrue(
            app.staticTexts["Nothing matches this filter."].appears(within: 5),
            failure(in: app, "A search that matches nothing did not say so"))
        search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3))
        XCTAssertTrue(row.appears(within: 5), failure(in: app, "Clearing the search did not bring the row back"))
    }

    /// Starts today's session on the Workout tab and finishes it through the menu and the dialog, onto Done.
    private func finishTodaysWorkout(in app: XCUIApplication) {
        app.tabBars.buttons["Workout"].tap()
        app.buttons["Start Workout"].tap()
        XCTAssertTrue(app.buttons["live.end"].appears(within: 5), failure(in: app, "The workout did not start"))
        app.buttons["More"].tap()
        app.buttons["Finish workout"].tap()
        let finish = app.buttons["Finish Workout"]
        XCTAssertTrue(finish.appears(within: 5), failure(in: app, "Finish workout did not ask"))
        finish.tap()
        let complete = app.buttons["Done"]
        XCTAssertTrue(complete.appears(within: 5), failure(in: app, "Finish did not land on Workout complete"))
        complete.tap()
    }
}
