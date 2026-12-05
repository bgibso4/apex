import XCTest

/// All exercises (plan 2026-12-02-all-exercises): Progress's card pushes the list; its + opens New exercise, whose ✓
/// keeps an exercise the search then finds, never logged; the same name again asks in the system's alert, whose
/// Open closes the form and pushes the exercise's Exercise detail; its ••• Archive, confirmed in the dialog, says so
/// under the small title, and back on the list it has gone to the Archived screen. Add link is its own journey
/// (`AddLinkJourneyTests`). Unarchive is held by Mac tests (`AllExercisesModelTests`,
/// `ExerciseDetailArchiveTests`), not walked here.
@MainActor
final class ExercisesJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAnExerciseIsAddedFoundAndAskedAboutTwice() {
        let app = launchApp(["-FreshData"])
        app.tabBars.buttons["Progress"].tap()
        let card = app.buttons["progress.allExercises"]
        XCTAssertTrue(card.appears(within: 10), failure(in: app, "Progress has no All exercises card"))
        card.tap()
        let search = app.textFields["exercises.search"]
        XCTAssertTrue(search.appears(within: 5), failure(in: app, "The card did not push All exercises"))

        add("Zq Press", in: app)
        XCTAssertTrue(
            app.buttons["sheet.done"].disappears(within: 5), failure(in: app, "✓ did not keep the exercise and close"))
        search.tap()
        search.typeText("Zq")
        XCTAssertTrue(
            app.staticTexts["Zq Press"].appears(within: 5), failure(in: app, "The added exercise is not listed"))
        XCTAssertTrue(app.staticTexts["Not logged yet"].exists, failure(in: app, "It does not say Not logged yet"))

        add("Zq Press", in: app)
        let alert = app.alerts["Zq Press already exists"]
        XCTAssertTrue(alert.appears(within: 5), failure(in: app, "The same name did not ask"))
        alert.buttons["Open Zq Press"].tap()
        XCTAssertTrue(search.disappears(within: 5), failure(in: app, "Open did not push its Exercise detail"))

        app.buttons["exercise.more"].tap()
        app.buttons["Archive"].tap()
        // The question names the exercise in its message; its button reads "Archive" (decisions page, card 28).
        let asked = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Zq Press leaves'")).firstMatch
        XCTAssertTrue(asked.appears(within: 5), failure(in: app, "Archive did not ask"))
        app.buttons["Archive"].firstMatch.tap()
        let archived = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Archived '")).firstMatch
        XCTAssertTrue(archived.appears(within: 5), failure(in: app, "The page does not say it is archived"))
        app.navigationBars.buttons.firstMatch.tap()
        let archivedRow = app.buttons["exercises.archived"]
        XCTAssertTrue(archivedRow.appears(within: 5), failure(in: app, "All exercises has no Archived row"))
        archivedRow.tap()
        XCTAssertTrue(
            app.staticTexts["Zq Press"].appears(within: 5), failure(in: app, "The Archived screen does not list it"))
        XCTAssertFalse(app.staticTexts["Could not read your data"].exists, failure(in: app, "A read failed"))
    }

    /// Opens New exercise with the floating +, types `name` and taps ✓.
    private func add(_ name: String, in app: XCUIApplication) {
        app.buttons["exercises.new"].tap()
        let field = app.textFields["newExercise.name"]
        XCTAssertTrue(field.appears(within: 5), failure(in: app, "+ did not open New exercise"))
        if !field.hasFocus { field.tap() }
        field.typeText(name)
        app.buttons["sheet.done"].tap()
    }
}

extension XCUIElement {
    fileprivate var hasFocus: Bool { (value(forKey: "hasKeyboardFocus") as? Bool) == true }
}
