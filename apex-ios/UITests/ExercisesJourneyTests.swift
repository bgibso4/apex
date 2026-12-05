import UIKit
import XCTest

/// All exercises (plan 2026-12-02-all-exercises): Progress's card pushes the list; its + opens New exercise, whose ✓
/// keeps an exercise the search then finds, never logged; the same name again asks in the system's alert, whose
/// Open closes the form and pushes the exercise's Exercise detail, where Add link pastes and its field keeps its
/// place as the keys come up (issue 357); its ••• Archive, confirmed in the dialog, says so under the small title,
/// and back on the list it has gone to the Archived screen. Unarchive is held by Mac tests (`AllExercisesModelTests`,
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
        typeInAddLink(in: app)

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

    /// Issue 357 (Ben's phone, 2026-12-04): Resources' Add link. Paste puts in a link copied as text and one copied
    /// as a web address. Once the keys, their bar and the field have come to rest, the field is where it was under
    /// the sheet's header before the keys came: the sheet grew for the keyboard's bar and nothing scrolled (without
    /// room for the bar, the field was scrolled up under the header to keep 24 pt above it). A long link stays on one
    /// line, a guard: the field has never wrapped. Closed again, keeping nothing.
    private func typeInAddLink(in app: XCUIApplication) {
        // The simulator's pasteboard outlives the run: left holding a link, it would light Paste in the pictures.
        addTeardownBlock { UIPasteboard.general.items = [] }
        app.buttons["Add link"].tap()
        let field = app.textFields["linkSheet.address"]
        XCTAssertTrue(field.appears(within: 5), failure(in: app, "Add link did not open its sheet"))
        XCTAssertTrue(field.rests(within: 5), failure(in: app, "The sheet did not come to rest"))
        // Paste (issue 357, "the paste button doesnt work"): a link copied as text (an app's Copy link), then one
        // copied as a web address alone (Safari's Copy Link), each goes into the field.
        UIPasteboard.general.string = "youtu.be/abc"
        paste(into: field, shows: "youtu.be/abc", in: app)
        UIPasteboard.general.url = URL(string: "https://www.strongerbyscience.com/squat")
        paste(into: field, shows: "https://www.strongerbyscience.com/squat", in: app)
        let header = app.buttons["sheet.done"]
        let atRest = field.frame.minY - header.frame.maxY
        field.tap()
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.appears(within: 5), failure(in: app, "The field did not bring up its keys"))
        XCTAssertTrue(keyboard.rests(within: 5), failure(in: app, "The keys did not come to rest"))
        XCTAssertTrue(field.rests(within: 5), failure(in: app, "The field did not come to rest"))
        let typing = field.frame.minY - header.frame.maxY
        let moved = "With the keys up the field moved under the header: \(atRest) pt below it, then \(typing)"
        XCTAssertEqual(typing, atRest, accuracy: 0.5, failure(in: app, moved))
        // One line always: a link longer than the field (the address pasted above already is) scrolls sideways
        // inside it and never wraps, typed on as well.
        let oneLine = field.frame.height
        field.typeText("/x")
        XCTAssertEqual(
            field.frame.height, oneLine, accuracy: 0.5, failure(in: app, "A long link wrapped onto a second line"))
        app.buttons["Close"].tap()
        XCTAssertTrue(field.disappears(within: 5), failure(in: app, "Close did not close Add link"))
    }

    /// Taps Add link's Paste and waits for the field to show `text`.
    private func paste(into field: XCUIElement, shows text: String, in app: XCUIApplication) {
        let paste = app.buttons["Paste"]
        XCTAssertTrue(paste.satisfies("isEnabled == true", within: 5), failure(in: app, "Paste is greyed for \(text)"))
        paste.tap()
        XCTAssertTrue(
            field.satisfies("value == '\(text)'", within: 5), failure(in: app, "Paste did not put \(text) in the field")
        )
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
