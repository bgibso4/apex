import XCTest

/// Starting a program: from Home with none, through Programs and a preview, to Home with the program; still there
/// after the app is killed; and a second program, reached through the overview's menu, asking before it ends the
/// first. The Workout tab's strip on the run is `WorkoutStripJourneyTests`' (split from this one, issue 235). The real
/// app on a real database file, which the first launch empties: the journey writes, and the simulator keeps the file
/// from run to run.
@MainActor
final class StartProgramJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAProgramIsStartedSurvivesAKillAndAnotherAsksFirst() {
        var app = launchApp(["-FreshData"])
        XCTAssertTrue(app.staticTexts["No Active Program"].appears(within: 10), failure(in: app, "Home did not appear"))

        // Programs, then a program's preview, then Start. No program is active, so only the est. 1RMs are asked.
        app.buttons["Choose a program"].tap()
        open("program.pillars-hypertrophy", titled: "Pillars Hypertrophy", in: app)
        XCTAssertTrue(app.staticTexts["Week 1"].appears(within: 5), "The preview does not list its weeks")
        startProgram(in: app, until: app.staticTexts["Week 1 of 6"])
        XCTAssertTrue(
            app.staticTexts["Week 1 of 6"].appears(within: 5),
            failure(in: app, "Home does not show the program started"))
        XCTAssertFalse(app.staticTexts["No Active Program"].exists, "Home still says no program is active")
        // Home's own cards for the run, read from the file: the line under the wordmark, Today (a workout or a
        // rest day, by the day the test runs) and This week.
        XCTAssertTrue(
            app.staticTexts["Pillars Hypertrophy · Week 1 of 6"].exists,
            failure(in: app, "Home's line does not say where the run is"))
        XCTAssertTrue(app.descendants(matching: .any)["home.today"].exists, "Home has no Today card")
        XCTAssertTrue(app.staticTexts["This week"].exists, "Home has no This week card")

        // Killed and launched again, with no flag: the run was written to the file, not kept in memory.
        app.terminate()
        app = launchApp()
        XCTAssertTrue(
            app.staticTexts["Week 1 of 6"].appears(within: 10),
            failure(in: app, "The program was not active after the app was killed"))
        XCTAssertTrue(app.descendants(matching: .any)["home.today"].exists, "Home lost its Today card")

        // A second program, reached as it is while one is active: Home's card opens the overview, and its menu
        // Programs. Its Start asks first, and going ahead ends the first.
        app.buttons["home.program"].tap()
        XCTAssertTrue(
            app.navigationBars["Pillars Hypertrophy"].appears(within: 5), failure(in: app, "The overview did not open"))
        app.buttons["More"].tap()
        app.buttons["Browse programs"].tap()
        open("program.pillars", titled: "Pillars", in: app)
        app.buttons["Start program"].tap()
        let alert = app.alerts["End Pillars Hypertrophy and start Pillars?"]
        XCTAssertTrue(alert.appears(within: 5), "Start did not ask before ending the active program")
        alert.buttons["Start Pillars"].tap()
        answerStartAsks(in: app, until: app.staticTexts["Week 1 of 11"])
        XCTAssertTrue(
            app.staticTexts["Week 1 of 11"].appears(within: 5),
            failure(in: app, "Home does not show the second program"))
    }

    /// Taps a program's card in Programs and waits for its preview.
    private func open(_ card: String, titled title: String, in app: XCUIApplication) {
        XCTAssertTrue(app.navigationBars["Programs"].appears(within: 5), failure(in: app, "Programs did not open"))
        app.buttons[card].tap()
        XCTAssertTrue(app.navigationBars[title].appears(within: 5), "The preview of \(title) did not open")
    }
}
