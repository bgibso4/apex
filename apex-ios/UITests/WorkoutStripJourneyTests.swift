import XCTest

/// The Workout tab on a run, read from the database (split from `StartProgramJourneyTests`, issue 235). A program is
/// started from a fresh database as the other journeys start one; then the tab's day card is there on today, another
/// day of the strip shows that day and puts the page back at its top, and today's brings today back. Nothing here
/// depends on the weekday: the card is found by its identifier and a day by its place in the week, which opens on
/// Sunday as the program's does.
@MainActor
final class WorkoutStripJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testTheStripPicksADayAndComesBackToToday() {
        let app = launchApp(["-FreshData"])
        XCTAssertTrue(app.staticTexts["No Active Program"].appears(within: 10), failure(in: app, "Home did not appear"))
        app.buttons["Choose a program"].tap()
        XCTAssertTrue(app.navigationBars["Programs"].appears(within: 5), failure(in: app, "Programs did not open"))
        app.buttons["program.pillars-hypertrophy"].tap()
        startProgram(in: app, until: app.staticTexts["Week 1 of 6"])
        XCTAssertTrue(app.staticTexts["Week 1 of 6"].appears(within: 5), failure(in: app, "The program did not start"))

        app.tabBars.buttons["Workout"].tap()
        XCTAssertTrue(
            app.descendants(matching: .any)["workout.day"].appears(within: 5),
            failure(in: app, "The Workout tab does not show the day's card"))
        let today = Calendar(identifier: .gregorian).component(.weekday, from: .now) - 1
        let another = today == lastDayOfTheStrip ? today - 1 : today + 1
        let todays = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Today · '")).firstMatch
        XCTAssertTrue(todays.exists, "The Workout tab did not open on today")
        let title = app.scrollViews.staticTexts["Workout"].firstMatch
        let atTop = title.frame.minY
        let card = app.descendants(matching: .any)["workout.day"].coordinate(
            withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9))
        // Slow, and held at the end, so the page stops where the finger does.
        card.press(
            forDuration: 0.1,
            thenDragTo: card.withOffset(CGVector(dx: 0, dy: -scrolledBy)),
            withVelocity: .slow,
            thenHoldForDuration: 0.1)
        XCTAssertLessThan(title.frame.minY, atTop - scrolledBy / 2, "The Workout tab did not scroll")
        app.buttons["workout.strip.\(another)"].tap()
        XCTAssertTrue(todays.disappears(within: 5), failure(in: app, "Another day of the strip was not shown"))
        XCTAssertEqual(title.frame.minY, atTop, accuracy: 1, "A pick did not put the page back at its top")
        app.buttons["workout.strip.\(today)"].tap()
        XCTAssertTrue(todays.appears(within: 5), "Today's day of the strip did not bring today back")
        app.tabBars.buttons["Home"].tap()
        XCTAssertTrue(app.staticTexts["This week"].appears(within: 5), "Home did not come back")
    }

    /// How far the Workout tab is dragged up before a pick: the strip stays clear of the bar.
    private let scrolledBy: CGFloat = 40

    /// The strip's seventh day, counted from 0.
    private let lastDayOfTheStrip = 6
}
