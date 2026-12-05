import XCTest

/// ••• › Edit sets (plan 2026-12-03-edit-sets; Ben, 2026-12-03: "Yeah D for edit sets"): a workout started on a
/// program running from today (`-Running`), the open card given two sets and one taken away, ✓, the app killed and found again with
/// the card's sets as kept. Nothing depends on the weekday: a program started today has a session today (its
/// first), and the card is found by its identifiers, whatever its exercise.
@MainActor
final class EditSetsJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testEditedSetsSurviveAKill() {
        // Pillars Hypertrophy, running from today (`-Running`): today's session is its first. Walking Start
        // program here took the journey to 21.4 s of its 20; that walk is Start's own journeys'.
        var app = launchApp(["-FreshData", "-Maxes", "-Running", "pillars-hypertrophy"])
        XCTAssertTrue(app.staticTexts["Week 1 of 6"].appears(within: 10), failure(in: app, "The program did not start"))
        app.tabBars.buttons["Workout"].tap()
        app.buttons["Start Workout"].tap()
        XCTAssertTrue(app.buttons["live.end"].appears(within: 5), failure(in: app, "The workout did not start"))

        // The open card: the first exercise, its sets as the plan has them.
        let (exercise, planned) = openCard(in: app)

        app.buttons["More"].tap()
        app.buttons["Edit sets"].tap()
        let add = app.buttons["live.addSet.\(exercise)"]
        XCTAssertTrue(add.appears(within: 5), failure(in: app, "Edit sets did not open"))
        // Near each end, not at the centre: the whole bar takes a tap (issue 378).
        XCTAssertEqual(add.frame.height, 40, accuracy: 1, failure(in: app, "Add set is not the size of its bar"))
        add.tap(near: .leading)
        add.tap(near: .trailing)
        app.buttons["live.removeSet.\(exercise).1"].tap(near: .leading)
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
