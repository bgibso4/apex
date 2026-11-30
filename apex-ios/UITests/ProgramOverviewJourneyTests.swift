import XCTest

/// The active program's overview: from Home's card to its weeks, its Progression and a lift's sheet, and through
/// its menu to Programs and back. The real app on a real database file, which the launch empties: the journey
/// starts a program, and the simulator keeps the file from run to run. What each screen says on which day is the
/// models' to prove, on the Mac: the run here starts on the day the test runs.
@MainActor
final class ProgramOverviewJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testTheOverviewOpensFromHomeShowsTheRunAndLeadsToPrograms() {
        let app = launchApp(["-FreshData"])
        XCTAssertTrue(app.staticTexts["No Active Program"].appears(within: 10), failure(in: app, "Home did not appear"))

        // An overview needs a program the app is on: Pillars, started today.
        app.buttons["Choose a program"].tap()
        app.buttons["program.pillars"].tap()
        app.buttons["Start program"].tap()
        XCTAssertTrue(app.buttons["home.program"].appears(within: 5), failure(in: app, "Pillars did not start"))

        // Home's card opens the overview, which reads the run from the database: its first week, in its first
        // block, with the week's sessions listed under This week.
        app.buttons["home.program"].tap()
        let overview = app.navigationBars["Pillars"]
        XCTAssertTrue(overview.appears(within: 5), failure(in: app, "The overview did not open from Home's card"))
        XCTAssertTrue(app.staticTexts["of 11 · Hypertrophy"].exists, "The top card does not say where the run is")
        XCTAssertTrue(app.staticTexts["This week"].exists, "This week is not listed")
        let session = app.staticTexts.matching(identifier: "Athletic Lower & Agility")
        XCTAssertEqual(session.count, 1, "This week does not list the week's sessions once")

        // A week opens in place to its sessions.
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Week 2'")).firstMatch.tap()
        XCTAssertTrue(
            session.element(boundBy: 1).appears(within: 5), "Week 2 did not open to its sessions")

        // Progression, in the week the run is in. The database holds no est. 1RM, so the lift reads in
        // percentages; its sheet says it is planned in this program.
        app.buttons["Progression"].tap()
        let backSquat = app.buttons["lift.back-squat"]
        XCTAssertTrue(backSquat.appears(within: 5), "Progression does not list the main lifts")
        XCTAssertTrue(
            backSquat.satisfies("label CONTAINS 'This week 4×8 · 75%'", within: 5),
            "Back Squat does not say this week's work: \(backSquat.label)")
        backSquat.tap()
        let sheetLine = app.staticTexts["Planned in Pillars · no est. 1RM yet"]
        XCTAssertTrue(sheetLine.appears(within: 5), "The lift's sheet did not open")
        app.buttons["Close"].tap()
        XCTAssertTrue(sheetLine.disappears(within: 5), "The lift's sheet did not close")

        // The menu's way to Programs while a program is active, and the active program's card there: it goes
        // back to the overview under Programs.
        app.buttons["More"].tap()
        app.buttons["Browse programs"].tap()
        let programs = app.navigationBars["Programs"]
        XCTAssertTrue(programs.appears(within: 5), "Browse programs did not open Programs")
        app.buttons["program.pillars"].tap()
        XCTAssertTrue(programs.disappears(within: 5), "The active program's card did not leave Programs")
        XCTAssertTrue(overview.exists, "The active program's card did not go back to the overview")
    }

    /// What went wrong, and whether the app is showing that it could not read its data: a store that does not work
    /// must never pass for an empty one.
    private func failure(in app: XCUIApplication, _ message: String) -> String {
        app.staticTexts["Could not read your data"].exists ? "\(message): the app could not read its data" : message
    }
}
