import XCTest

/// ••• › Edit sets (plan 2026-12-03-edit-sets; Ben, 2026-12-03: "Yeah D for edit sets"): a workout under way
/// (`-WorkoutUnderWay`), the open card given two sets and one taken away, ✓, the app killed and found again with
/// the card's sets as kept. Nothing depends on the weekday: a program started today has a session today (its
/// first), and the card is found by its identifiers, whatever its exercise.
@MainActor
final class EditSetsJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testEditedSetsSurviveAKill() {
        // A program begun today and its workout started, as Start program and Start Workout leave them: walking
        // those is `LiveWorkoutJourneyTests`' (here they took the journey to 21.4 s of its 20).
        var app = launchApp(["-FreshData", "-Maxes", "-WorkoutUnderWay"])
        let workout = app.tabBars.buttons["Workout"]
        XCTAssertTrue(workout.appears(within: 10), failure(in: app, "The app did not open"))
        workout.tap()
        XCTAssertTrue(app.buttons["live.end"].appears(within: 5), failure(in: app, "No workout is under way"))

        // The open card: the first exercise, its sets as the plan has them.
        let (exercise, planned) = openCard(in: app)

        app.buttons["More"].tap()
        app.buttons["Edit sets"].tap()
        let add = app.buttons["live.addSet.\(exercise)"]
        XCTAssertTrue(add.appears(within: 5), failure(in: app, "Edit sets did not open"))
        add.tap()
        add.tap()
        app.buttons["live.removeSet.\(exercise).1"].tap()
        XCTAssertTrue(
            app.buttons["live.removeSet.\(exercise).\(planned + 1)"].appears(within: 5)
                && !app.buttons["live.removeSet.\(exercise).\(planned + 2)"].exists,
            failure(in: app, "Two added and one removed is not one more"))
        app.buttons["live.editSets.keep"].tap()
        XCTAssertTrue(add.disappears(within: 5), failure(in: app, "✓ did not close Edit sets"))
        XCTAssertTrue(lastSet(planned + 1, of: exercise, in: app), failure(in: app, "✓ did not keep the sets"))

        // Killed and launched again, with no flag: the card has the sets ✓ kept.
        app.terminate()
        app = launchApp()
        XCTAssertTrue(app.buttons["live.end"].appears(within: 10), failure(in: app, "The workout was not found again"))
        app.buttons["Exercises"].tap()
        XCTAssertTrue(
            lastSet(planned + 1, of: exercise, in: app), failure(in: app, "The kept sets were lost in the kill"))
    }

    /// The Exercises part and its open card: the exercise's id and how many sets it shows.
    private func openCard(in app: XCUIApplication) -> (String, Int) {
        app.buttons["Exercises"].tap()
        let first = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'live.set.'")).firstMatch
        XCTAssertTrue(first.appears(within: 5), failure(in: app, "No card is open"))
        // "live.set.<exercise>.<number>"
        let parts = first.identifier.split(separator: ".")
        let exercise = parts.dropFirst(2).dropLast().joined(separator: ".")
        return (exercise, sets(of: exercise, in: app).count)
    }

    /// Whether set `number` is the card's last: it shows, and the one after it does not.
    private func lastSet(_ number: Int, of exercise: String, in app: XCUIApplication) -> Bool {
        app.buttons["live.set.\(exercise).\(number)"].appears(within: 5)
            && !app.buttons["live.set.\(exercise).\(number + 1)"].exists
    }

    private func sets(of exercise: String, in app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "live.set.\(exercise)."))
    }
}
