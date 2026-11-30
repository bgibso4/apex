import XCTest

/// Pausing a program and coming back to it: from the overview's menu through the system's dialog to the paused
/// card, and Resume program on the card; paused again and still paused after the app is killed; then Resume
/// program in the menu. The real app on a real database
/// file, which the first launch empties: the journey writes, and the simulator keeps the file from run to run. Where
/// a pause moves a run's days, and what a write that fails does, are the models' to prove, on the Mac.
@MainActor
final class PauseProgramJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAProgramIsPausedStaysPausedAfterAKillAndResumes() {
        var app = launchApp(["-FreshData"])
        XCTAssertTrue(app.staticTexts["No Active Program"].appears(within: 10), failure(in: app, "Home did not appear"))

        // Pausing needs a program the app is on: Pillars, started today.
        app.buttons["Choose a program"].tap()
        app.buttons["program.pillars"].tap()
        app.buttons["Start program"].tap()
        XCTAssertTrue(app.buttons["home.program"].appears(within: 5), failure(in: app, "Pillars did not start"))

        // The overview's menu, then the system's dialog: nothing is paused until its button is tapped. The menu's
        // item and the dialog's button differ by a capital.
        app.buttons["home.program"].tap()
        XCTAssertTrue(app.navigationBars["Pillars"].appears(within: 5), failure(in: app, "The overview did not open"))
        app.buttons["More"].tap()
        app.buttons["Pause program"].tap()
        XCTAssertTrue(app.buttons["Pause Program"].appears(within: 5), "Pause program did not ask first")
        XCTAssertFalse(app.buttons["overview.resume"].exists, "The run was paused before the dialog was answered")
        app.buttons["Pause Program"].tap()

        // The overview stays, and opens with the paused card: since today, and the week's sessions undated.
        XCTAssertTrue(
            app.buttons["overview.resume"].appears(within: 5), failure(in: app, "The paused card is not there"))
        XCTAssertTrue(app.staticTexts["Paused"].exists, "The card does not say Paused")
        XCTAssertEqual(since(in: app).count, 1, "The card does not say since when")
        XCTAssertTrue(app.staticTexts["Dated when you resume"].exists, "The week's sessions still look dated")

        // Resume program on the card: the card goes. Then paused again, for the kill to find.
        app.buttons["overview.resume"].tap()
        XCTAssertTrue(app.buttons["overview.resume"].disappears(within: 5), "The card's Resume program did nothing")
        app.buttons["More"].tap()
        app.buttons["Pause program"].tap()
        app.buttons["Pause Program"].tap()
        XCTAssertTrue(app.buttons["overview.resume"].appears(within: 5), "The program could not be paused again")

        // Killed and launched again, with no flag: the pause was written to the file, not kept in memory. The menu
        // now offers the way back, and no second pause.
        app.terminate()
        app = launchApp()
        XCTAssertTrue(app.buttons["home.program"].appears(within: 10), failure(in: app, "Home lost the program"))
        app.buttons["home.program"].tap()
        XCTAssertTrue(
            app.buttons["overview.resume"].appears(within: 5),
            failure(in: app, "The program was no longer paused after the app was killed"))
        XCTAssertEqual(since(in: app).count, 1, "The card no longer says since when")
        app.buttons["More"].tap()
        XCTAssertTrue(app.buttons["End program"].appears(within: 5), "The menu did not open")
        XCTAssertEqual(menuItem("Resume program", in: app).count, 1, "The menu does not offer Resume program")
        XCTAssertFalse(app.buttons["Pause program"].exists, "The menu offers to pause a paused program")

        // Resume program, from the menu: the card goes and the week has its days again.
        menuItem("Resume program", in: app).firstMatch.tap()
        XCTAssertTrue(app.buttons["overview.resume"].disappears(within: 5), "The paused card is still up")
        XCTAssertTrue(app.staticTexts["Dated when you resume"].disappears(within: 5), "The week is still undated")
        XCTAssertTrue(app.navigationBars["Pillars"].exists, "The overview was left")
    }

    /// "Since Mon, Nov 30": the day is the day the test runs.
    private func since(in app: XCUIApplication) -> XCUIElementQuery {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Since '"))
    }

    /// The menu's item of that name. The paused card's button has the same words, and an identifier of its own.
    private func menuItem(_ name: String, in app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != 'overview.resume'", name))
    }
}
