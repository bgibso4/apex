import XCTest

/// Home's check-in about a run (plan 2026-12-03-run-check-in): a fresh database with a run two days back and no Pain
/// after (`-RunTwoDaysAgo`), Home asks about it, Rate opens the sheet, a tap on the scale picks, Save closes it and
/// the card goes; killed and opened again, Home asks nothing. Nothing depends on the weekday: the run is dated from
/// the day the journey runs, and every control is found by its identifier or its fixed word.
@MainActor
final class CheckInJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testARunsCheckInIsAnsweredAndStaysAnswered() {
        var app = launchApp(["-FreshData", "-RunTwoDaysAgo"])
        let card = app.buttons["home.checkIn"]
        XCTAssertTrue(card.appears(within: 10), failure(in: app, "Home did not ask about the run"))
        card.tap()

        let scale = app.descendants(matching: .any)["checkIn.scale"]
        XCTAssertTrue(scale.appears(within: 5), failure(in: app, "Rate did not open the check-in"))
        scale.tap()
        app.buttons["Save"].tap()
        XCTAssertTrue(scale.disappears(within: 5), failure(in: app, "Save did not close the check-in"))
        XCTAssertTrue(card.disappears(within: 5), failure(in: app, "The card stayed after Save"))

        app.terminate()
        app = launchApp()
        XCTAssertTrue(
            app.staticTexts["No Active Program"].appears(within: 10), failure(in: app, "Home did not open again"))
        XCTAssertFalse(app.buttons["home.checkIn"].exists, failure(in: app, "The answered run was asked about again"))
    }
}
