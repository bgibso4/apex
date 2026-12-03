import XCTest

/// Calendar: with today's workout finished, Home's This week card opens Calendar, whose day card (today's, done)
/// opens its Session detail and back; its month flips on and back with a swipe begun on a date, the page staying
/// Calendar; its History button opens History on the run.
@MainActor
final class CalendarJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testCalendarOpensTheDayAndFlipsTheMonth() {
        let app = launchWithTodaysWorkoutFinished()
        app.tabBars.buttons["Home"].tap()
        app.buttons["home.thisWeek"].tap()
        let calendarsHistory = app.buttons["calendar.history"]
        XCTAssertTrue(calendarsHistory.appears(within: 5), failure(in: app, "This week did not open Calendar"))
        openTodaysDoneCard(in: app)
        swipeFromADate(in: app)
        calendarsHistory.tap()
        let group = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Pillars Hypertrophy · '"))
            .firstMatch
        XCTAssertTrue(group.appears(within: 5), failure(in: app, "Calendar's History did not open History on the run"))
    }

    /// Today's card is the workout just finished: it opens its Session detail, and back is Calendar again.
    private func openTodaysDoneCard(in app: XCUIApplication) {
        app.buttons["calendar.card.0"].tap()
        let more = app.buttons["session.more"]
        XCTAssertTrue(more.appears(within: 5), failure(in: app, "Today's done card did not open Session detail"))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(
            app.buttons["calendar.history"].appears(within: 5), failure(in: app, "Back did not return to Calendar"))
    }

    /// A swipe begun on a date (each date is a button inside the swiping card) flips the month both ways: the first
    /// workout is today's, so ‹ is dim on today's month and moves once the month has flipped on. A swipe to the right
    /// is the month's, not the page's back swipe (Ben, 2026-12-03, on the phone: "when I go to slide back, it tries
    /// to just slide back to the home screen"). The six-week program always ends in a later month. Today bringing
    /// today's month back is the model's, on the Mac (`flippingTheMonthKeepsThePickAndTodayBringsItBack`).
    private func swipeFromADate(in app: XCUIApplication) {
        let previous = app.buttons["Previous month"]
        XCTAssertFalse(previous.isEnabled, failure(in: app, "‹ moves on the month of the first workout"))
        swipe(by: -Self.swipeLength, in: app)
        XCTAssertTrue(
            previous.satisfies("isEnabled == true", within: 5),
            failure(in: app, "A swipe begun on a date did not flip the month on"))
        swipe(by: Self.swipeLength, in: app)
        XCTAssertTrue(
            previous.satisfies("isEnabled == false", within: 5),
            failure(in: app, "A swipe to the right did not flip the month back"))
        XCTAssertTrue(app.buttons["calendar.history"].exists, failure(in: app, "A swipe to the right left Calendar"))
    }

    /// Drags by `width` points from the screen's middle on the eleventh date's row. That date is in the grid's second
    /// or third row, a full week whatever weekday the month starts on, so the middle of the row is a date and a drag
    /// of `swipeLength` either way stays on the card: one query and one frame, where reading every date's frame to
    /// pick the rightmost took about 2 s.
    private func swipe(by width: CGFloat, in app: XCUIApplication) {
        let row = app.buttons.matching(identifier: "calendar.day").element(boundBy: 10).frame.midY
        let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: app.frame.midX, dy: row))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: width, dy: 0)))
    }

    private static let swipeLength: CGFloat = 100
}
