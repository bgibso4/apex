import XCTest

/// Calendar: with today's workout finished, Home's This week card opens Calendar, whose day card (today's, done)
/// opens its Session detail and back; its month flips with a swipe begun on a date and Today brings today's month
/// back; its History button opens History on the run.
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

    /// A swipe begun on a date (each date is a button inside the swiping card) flips to the next month: the first
    /// workout is today's, so ‹ is dim on today's month and moves once the month has flipped. The six-week program
    /// always ends in a later month. The date is the rightmost, so the drag has room to its left.
    private func swipeFromADate(in app: XCUIApplication) {
        let previous = app.buttons["Previous month"]
        XCTAssertFalse(previous.isEnabled, failure(in: app, "‹ moves on the month of the first workout"))
        let dates = app.buttons.matching(identifier: "calendar.day").allElementsBoundByIndex
        guard let date = dates.max(by: { $0.frame.midX < $1.frame.midX }) else {
            return XCTFail(failure(in: app, "Calendar shows no date"))
        }
        let start = date.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: -date.frame.midX + 20, dy: 0)))
        XCTAssertTrue(
            previous.satisfies("isEnabled == true", within: 5),
            failure(in: app, "A swipe begun on a date did not flip the month"))
        app.buttons["Today"].tap()
        XCTAssertTrue(
            previous.satisfies("isEnabled == false", within: 5), failure(in: app, "Today did not bring today's month"))
    }
}
