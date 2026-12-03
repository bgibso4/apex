import XCTest

/// Start's ask (exercise-decisions e4a), wired in the real app: a fresh database has no est. 1RM, so Start on Pillars
/// Hypertrophy asks for its first main lift; ✓ keeps it and the next lift's sheet comes; ✕ starts nothing; Start
/// again asks from the first lift still missing. Its six lifts in full would take the journey past its 20 s, and
/// the last ✓'s begin is the same step as each ask's next (`ProgramStartAsksTests` on the Mac), so it stops there.
/// Every other journey that starts a program launches with `-Maxes` and is asked nothing. The real app on a real
/// database file, which the launch empties.
@MainActor
final class StartAsksJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testStartAsksLiftByLiftAndAClosedAskStartsNothing() {
        let app = launchApp(["-FreshData"])
        XCTAssertTrue(app.staticTexts["No Active Program"].appears(within: 10), failure(in: app, "Home did not appear"))
        app.buttons["Choose a program"].tap()
        XCTAssertTrue(app.navigationBars["Programs"].appears(within: 5), failure(in: app, "Programs did not open"))
        app.buttons["program.pillars-hypertrophy"].tap()
        app.buttons["Start program"].tap()

        let backSquat = app.staticTexts["Back Squat has no est. 1RM yet"]
        XCTAssertTrue(backSquat.appears(within: 5), failure(in: app, "Start did not ask for Back Squat"))
        // The field takes focus as the sheet appears, a moment after its heading: typed only once it has.
        let pounds = app.textFields["setMax.pounds"]
        XCTAssertTrue(
            pounds.satisfies("hasKeyboardFocus == true", within: 5), failure(in: app, "The ask's field has no focus"))
        app.typeText("200")
        app.buttons["Done"].firstMatch.tap()
        let incline = app.staticTexts["Incline Bench Press has no est. 1RM yet"]
        XCTAssertTrue(incline.appears(within: 5), failure(in: app, "✓ did not bring Incline Bench Press's ask"))

        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(incline.disappears(within: 5), failure(in: app, "✕ did not close the ask"))
        app.buttons["Start program"].tap()
        XCTAssertTrue(
            incline.appears(within: 5), failure(in: app, "Start again did not ask from the first lift still missing"))
    }
}
