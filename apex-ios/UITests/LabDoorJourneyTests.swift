import XCTest

/// The device lab's way in by hand (Debug builds): press and hold Home's wordmark. Nothing else exercises it, and it
/// is the only way in on a phone away from the Mac. Held with today's workout finished, so the done card is under the
/// wordmark: its moss wash, drawn past the card's edge, once took the press and opened the workout (Ben's phone,
/// 2026-12-02).
@MainActor
final class LabDoorJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testTheWordmarkOverTheDoneCardOpensTheLab() {
        let app = launchWithTodaysWorkoutFinished()
        app.tabBars.buttons["Home"].tap()
        // The done card, which the bug needs under the wordmark.
        let done = app.descendants(matching: .any)["home.today"].staticTexts
            .matching(NSPredicate(format: "label CONTAINS[c] 'Session complete'")).firstMatch
        XCTAssertTrue(done.appears(within: 5), failure(in: app, "Today is not the done card"))
        // The large wordmark, in the page: the bar holds the small one, unseen until the page is scrolled.
        app.scrollViews.staticTexts["PEX"].press(forDuration: 1)
        XCTAssertTrue(
            app.staticTexts["Motion"].appears(within: 5), failure(in: app, "The lab did not open from the wordmark"))
    }
}
