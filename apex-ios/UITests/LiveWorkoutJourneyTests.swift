import XCTest

/// The live workout: a program started, today's session started from the Workout tab, a warm-up protocol ticked,
/// the app killed and found again on the workout with the tick kept, then Finish workout through the menu and
/// the skip sheet (a reason picked in a row's menu) onto Workout complete, whose Skipped says it, Done, and the tab at rest with today done. Nothing depends on the weekday: a
/// program started today has a session today (its first), and every control is found by its identifier.
@MainActor
final class LiveWorkoutJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAWorkoutIsStartedSurvivesAKillAndIsFinished() {
        var app = launchApp(["-FreshData"])
        XCTAssertTrue(app.staticTexts["No Active Program"].appears(within: 10), failure(in: app, "Home did not appear"))
        app.buttons["Choose a program"].tap()
        XCTAssertTrue(app.navigationBars["Programs"].appears(within: 5), failure(in: app, "Programs did not open"))
        app.buttons["program.pillars-hypertrophy"].tap()
        app.buttons["Start program"].tap()
        XCTAssertTrue(app.staticTexts["Week 1 of 6"].appears(within: 5), failure(in: app, "The program did not start"))

        app.tabBars.buttons["Workout"].tap()
        app.buttons["Start Workout"].tap()
        let end = app.buttons["live.end"]
        XCTAssertTrue(end.appears(within: 5), failure(in: app, "The workout did not start"))
        let tick = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'live.protocol.'")).firstMatch
        let name = tick.identifier
        tick.tap()
        XCTAssertTrue(
            app.buttons[name].satisfies("value == 'ticked'", within: 5),
            failure(in: app, "The protocol was not ticked"))

        // Killed and launched again, with no flag: the app opens on the workout, as it was.
        app.terminate()
        app = launchApp()
        XCTAssertTrue(app.buttons["live.end"].appears(within: 10), failure(in: app, "The workout was not found again"))
        XCTAssertEqual(app.buttons[name].value as? String, "ticked", "The tick was lost")

        app.buttons["More"].tap()
        app.buttons["Finish workout"].tap()
        let finish = app.buttons["skip.finish"]
        XCTAssertTrue(finish.appears(within: 5), failure(in: app, "Finish workout did not open the skip sheet"))
        app.buttons["Add reason"].firstMatch.tap()
        let reason = app.buttons["Machine busy"]
        XCTAssertTrue(reason.appears(within: 5), failure(in: app, "The reasons' menu did not open"))
        reason.tap()
        XCTAssertTrue(
            app.buttons["Machine busy"].appears(within: 5), failure(in: app, "The pill does not say the reason"))
        finish.tap()
        let complete = app.buttons["Done"]
        XCTAssertTrue(complete.appears(within: 5), failure(in: app, "Finish did not land on Workout complete"))
        XCTAssertTrue(
            app.staticTexts["Machine busy"].exists, failure(in: app, "Workout complete's Skipped lost the reason"))
        complete.tap()
        let done = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH '· Done'")).firstMatch
        XCTAssertTrue(done.appears(within: 5), failure(in: app, "The tab does not say today is done"))
    }

    /// Ben's recording from the phone (2026-12-01): the set editor on 123, ✓ kept the numbers and closed the sheet,
    /// and the sheet came straight back on the same set, again and again. The typed field, ending its editing as
    /// the sheet left, wrote the editor back after ✓ had closed it. On the live demo: Barbell Row's set 1, 165 lb.
    func testTheEditorClosedByItsCheckStaysClosed() {
        let app = launchApp(["-State", "live.exercises"])
        let numbers = app.buttons["live.numbers.barbell-row.1"]
        XCTAssertTrue(numbers.appears(within: 10), failure(in: app, "The workout did not open"))
        numbers.tap()
        let check = app.buttons["Done"]
        XCTAssertTrue(check.appears(within: 5), failure(in: app, "The set editor did not open"))
        app.buttons["123"].tap()
        app.typeText("0")
        check.tap()

        XCTAssertTrue(check.disappears(within: 5), failure(in: app, "✓ did not close the editor"))
        XCTAssertFalse(check.appears(within: 2), failure(in: app, "The editor opened again by itself"))
    }
}
