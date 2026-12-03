import XCTest

/// Start's ask (exercise-decisions e4a): a fresh database has no est. 1RM, so Start asks for each of the program's
/// main lifts, one sheet after another, and the program begins on the last ✓. Every other journey that starts a
/// program launches with `-Maxes` and is asked nothing. The real app on a real database file, which the launch
/// empties.
@MainActor
final class StartAsksJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testStartAsksForEachMainLiftThenStartsTheProgram() {
        let app = launchApp(["-FreshData"])
        XCTAssertTrue(app.staticTexts["No Active Program"].appears(within: 10), failure(in: app, "Home did not appear"))
        app.buttons["Choose a program"].tap()
        XCTAssertTrue(app.navigationBars["Programs"].appears(within: 5), failure(in: app, "Programs did not open"))
        app.buttons["program.pillars-hypertrophy"].tap()
        app.buttons["Start program"].tap()

        // Pillars Hypertrophy's four main lifts, each its own sheet: type, ✓, and the next one comes.
        let heading = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", " has no est. 1RM yet"))
            .firstMatch
        var asked: [String] = []
        for _ in 0..<4 {
            XCTAssertTrue(
                heading.satisfies("exists == true AND label != '\(asked.last ?? "")'", within: 5),
                failure(in: app, "Start did not ask for the next lift after \(asked)"))
            asked.append(heading.label)
            app.typeText("200")
            app.buttons["Done"].firstMatch.tap()
        }
        XCTAssertTrue(
            app.staticTexts["Week 1 of 6"].appears(within: 5),
            failure(in: app, "The program did not start after the last lift: \(asked)"))
    }
}
