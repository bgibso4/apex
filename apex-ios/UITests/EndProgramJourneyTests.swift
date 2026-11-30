import XCTest

/// Ending a program: from the overview's menu through the system's dialog to Home, which says no program is active
/// and which one ended; still so after the app is killed. The real app on a real database file, which the first
/// launch empties: the journey writes, and the simulator keeps the file from run to run. What the dialog says in
/// which week, and what an end that fails does, are the models' to prove, on the Mac.
@MainActor
final class EndProgramJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAProgramIsEndedHomeSaysSoAndItStaysEndedAfterAKill() {
        var app = launchApp(["-FreshData"])
        let noProgram = app.staticTexts["No Active Program"]
        // "Pillars ended Nov 29": the day is the day the test runs.
        var ended = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Pillars ended '"))
        XCTAssertTrue(noProgram.appears(within: 10), failure(in: app, "Home did not appear"))
        XCTAssertEqual(ended.count, 0, "Home names an ended program in a database that holds none")

        // Ending needs a program the app is on: Pillars, started today.
        app.buttons["Choose a program"].tap()
        app.buttons["program.pillars"].tap()
        app.buttons["Start program"].tap()
        XCTAssertTrue(app.buttons["home.program"].appears(within: 5), failure(in: app, "Pillars did not start"))

        // The overview's menu, then the system's dialog, which says where the run is before anything is written.
        app.buttons["home.program"].tap()
        let overview = app.navigationBars["Pillars"]
        XCTAssertTrue(overview.appears(within: 5), failure(in: app, "The overview did not open"))
        app.buttons["More"].tap()
        app.buttons["End program"].tap()
        XCTAssertTrue(
            app.staticTexts["You’re in week 1 of 11. Your workouts stay in History."].appears(within: 5),
            "End program did not ask first")
        app.buttons["End Program"].tap()

        // The overview is left for Home, which reads from the database that no program is active and which ended.
        XCTAssertTrue(noProgram.appears(within: 5), failure(in: app, "Home does not say the program ended"))
        XCTAssertTrue(overview.disappears(within: 5), "The ended program's overview is still up")
        XCTAssertEqual(ended.count, 1, "Home does not name the program that ended")
        XCTAssertFalse(app.buttons["home.program"].exists, "Home still shows the program's card")

        // Killed and launched again, with no flag: the end was written to the file, not kept in memory.
        app.terminate()
        app = launchApp()
        ended = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Pillars ended '"))
        XCTAssertTrue(
            app.staticTexts["No Active Program"].appears(within: 10),
            failure(in: app, "The program was active again after the app was killed"))
        XCTAssertEqual(ended.count, 1, "Home no longer names the program that ended")
    }

    /// What went wrong, and whether the app is showing that it could not read its data: a store that does not work
    /// must never pass for an empty one.
    private func failure(in app: XCUIApplication, _ message: String) -> String {
        app.staticTexts["Could not read your data"].exists ? "\(message): the app could not read its data" : message
    }
}
