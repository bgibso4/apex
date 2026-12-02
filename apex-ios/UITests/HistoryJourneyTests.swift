import XCTest

/// History: a program started, today's session started and finished from the Workout tab through the skip sheet,
/// then Home's This week card opens Calendar, whose day card (today's, done) opens its Session detail and whose
/// month flips with a swipe begun on a date; Calendar's History button opens History, which lists it under its
/// run; a search that matches nothing says so, and clearing it brings the row back; the filter sheet narrows it to
/// nothing and Reset brings it back. The row opens its Session detail, whose ••• deletes it through the system's
/// dialog, back onto an empty History. Nothing depends on the weekday: a program started today has a session today
/// (its first), and the row is found by what it says of its sets, never by a session's name.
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
        let calendarsHistory = app.buttons["calendar.history"]
        XCTAssertTrue(calendarsHistory.appears(within: 5), failure(in: app, "This week did not open Calendar"))
        openTodaysDoneCard(in: app)
        swipeFromADate(in: app)
        calendarsHistory.tap()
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

        filterByWhatItDidNotTrain(in: app)
        XCTAssertTrue(row.appears(within: 5), failure(in: app, "Reset and Show did not bring the row back"))

        deleteFromSessionDetail(row, in: app)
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

    /// Opens the row's Session detail and deletes the workout from its •••, through the system's dialog: the page
    /// leaves, and History has nothing left to list.
    private func deleteFromSessionDetail(_ row: XCUIElement, in app: XCUIApplication) {
        row.tap()
        let more = app.buttons["session.more"]
        XCTAssertTrue(more.appears(within: 5), failure(in: app, "The row did not open Session detail"))
        more.tap()
        app.buttons["Delete session"].tap()
        let confirm = app.buttons["Delete Session"]
        XCTAssertTrue(confirm.appears(within: 5), failure(in: app, "Delete session did not ask"))
        confirm.tap()
        XCTAssertTrue(
            app.staticTexts["Your finished workouts show here."].appears(within: 5),
            failure(in: app, "The deleted workout did not leave History"))
    }

    /// Opens the filter, picks a body part the workout trained none of (it logged no set), finds the list empty
    /// behind the sheet's count, resets it and closes the sheet with Show.
    private func filterByWhatItDidNotTrain(in app: XCUIApplication) {
        app.buttons["history.filter"].tap()
        let legs = app.buttons["Legs"]
        XCTAssertTrue(legs.appears(within: 5), failure(in: app, "The filter sheet did not open on Body part"))
        legs.tap()
        XCTAssertTrue(app.buttons["Show 0 sessions"].appears(within: 5), failure(in: app, "The pick did not narrow"))
        app.buttons["Reset (1)"].tap()
        let show = app.buttons["Show 1 session"]
        XCTAssertTrue(show.appears(within: 5), failure(in: app, "Reset did not take the pick back"))
        show.tap()
        XCTAssertTrue(show.disappears(within: 5), failure(in: app, "Show did not close the sheet"))
    }

    /// Starts today's session on the Workout tab and finishes it through the menu and the skip sheet (nothing was
    /// logged, so every exercise is listed there), onto Done.
    private func finishTodaysWorkout(in app: XCUIApplication) {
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
    }
}
