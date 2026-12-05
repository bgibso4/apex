import XCTest

/// A workout without a program (plan 2026-12-04-workout-without-a-program, PR B): on a fresh database with no
/// program, Home's "Log a workout without a program" opens the Workout tab on an empty workout; its card's Add
/// exercise opens the picker, where one Add places the exercise found by the search; its one set gets its reps in
/// the set editor and is ticked; Finish workout lands on Workout complete, and History lists it in its own group.
@MainActor
final class WithoutProgramJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAWorkoutWithoutAProgramIsLoggedAndListed() {
        let app = launchApp(["-FreshData"])
        let line = app.buttons["Log a workout without a program"]
        XCTAssertTrue(line.appears(within: 10), failure(in: app, "Home has no way to log without a program"))
        line.tap()
        let addExercise = app.buttons["Add exercise"]
        XCTAssertTrue(addExercise.appears(within: 5), failure(in: app, "The empty workout did not open"))
        XCTAssertTrue(app.staticTexts["No exercises yet"].exists, failure(in: app, "The empty card is not shown"))

        addPlyoPushUp(in: app)
        logItsSet(in: app)

        app.buttons["live.end"].tap()
        let complete = app.buttons["Done"]
        XCTAssertTrue(complete.appears(within: 5), failure(in: app, "Finish did not land on Workout complete"))
        complete.tap()

        app.buttons["History"].tap()
        XCTAssertTrue(
            app.staticTexts["Without a program"].appears(within: 5),
            failure(in: app, "History has no group for the workout without a program"))
        XCTAssertTrue(app.staticTexts["Workout"].exists, failure(in: app, "History does not list the workout"))
    }

    /// The card's Add exercise, the search, the row, and the one Add the empty workout shows.
    private func addPlyoPushUp(in app: XCUIApplication) {
        app.buttons["Add exercise"].tap()
        let search = app.textFields["picker.search"]
        XCTAssertTrue(search.appears(within: 5), failure(in: app, "Add exercise did not open the picker"))
        search.tap()
        search.typeText("Plyo")
        let row = app.buttons["picker.row.plyo-push-up"]
        XCTAssertTrue(row.appears(within: 5), failure(in: app, "The search did not find Plyo Push-up"))
        row.tap()
        let add = app.buttons["picker.add"]
        XCTAssertTrue(add.appears(within: 5), failure(in: app, "The empty workout's picker has no single Add"))
        XCTAssertFalse(app.buttons["picker.next"].exists, failure(in: app, "Do it next shows in an empty workout"))
        add.tap()
        XCTAssertTrue(
            app.buttons["live.numbers.plyo-push-up.1"].appears(within: 5),
            failure(in: app, "The exercise did not come in with its set"))
    }

    /// Set 1's reps typed in the set editor, kept with ✓, then the set ticked.
    private func logItsSet(in app: XCUIApplication) {
        app.buttons["live.numbers.plyo-push-up.1"].tap()
        let check = app.buttons["sheet.done"]
        XCTAssertTrue(check.appears(within: 5), failure(in: app, "The set editor did not open"))
        app.buttons["123"].tap()
        app.typeText("8")
        check.tap()
        XCTAssertTrue(check.disappears(within: 5), failure(in: app, "✓ did not close the editor"))
        app.buttons["live.set.plyo-push-up.1"].tap()
        XCTAssertTrue(
            app.buttons["live.end"].satisfies("label == 'Finish workout'", within: 5),
            failure(in: app, "The set was not logged"))
    }
}
