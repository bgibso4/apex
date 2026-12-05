import UIKit
import XCTest

/// Resources' Add link, on Back Squat's Exercise detail (`exercise.main`, its database in memory): split from
/// `ExercisesJourneyTests` when the two flows together took 20.9 s on a calm Mac (2026-12-05). What a link keeps and
/// its preview are the models' to prove, on the Mac (`ExerciseResourcesTests`, `ExerciseLinkPreviewTests`).
@MainActor
final class AddLinkJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// Issue 357 (Ben's phone, 2026-12-04): Resources' Add link. Paste puts in a link copied as text and one copied
    /// as a web address, each into a sheet just opened (issue 365). Once the keys, their bar and the field have come
    /// to rest, the field is where it was under the sheet's header before the keys came: the sheet grew for the
    /// keyboard's bar and nothing scrolled (without room for the bar, the field was scrolled up under the header to
    /// keep 24 pt above it). A long link stays on one line, a guard: the field has never wrapped. Closed again,
    /// keeping nothing.
    func testAddLinkPastesEachLinkAndKeepsItsPlaceWithTheKeysUp() {
        let app = launchApp(["-State", "exercise.main"])
        XCTAssertTrue(
            app.buttons["Add link"].appears(within: 10), failure(in: app, "Exercise detail has no Add link"))
        // The simulator's pasteboard outlives the run: left holding a link, it would light Paste in the pictures.
        addTeardownBlock { UIPasteboard.general.items = [] }
        // Paste (issue 357, "the paste button doesnt work"): a link copied as text (an app's Copy link), then one
        // copied as a web address alone (Safari's Copy Link), each goes into the field. Each is pasted into an empty
        // field in a sheet just opened, never over an address: once the field holds one and the preview row shows,
        // Apple's Paste ignores about 1 tap in 5 (issue 365, a known fault Ben chose to merge with, 2026-12-05). A
        // first Paste into an empty field was ignored 0 times in 44, so it proves the paste without meeting the
        // fault. Never a re-tap, never a wait: neither proves anything about the fault.
        var field = openAddLink(in: app)
        UIPasteboard.general.string = "youtu.be/abc"
        paste(into: field, shows: "youtu.be/abc", in: app)
        app.buttons["Close"].tap()
        XCTAssertTrue(field.disappears(within: 5), failure(in: app, "Close did not close Add link"))
        field = openAddLink(in: app)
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

    /// Taps Resources' Add link and waits for its sheet to come to rest with the address field empty.
    private func openAddLink(in app: XCUIApplication) -> XCUIElement {
        app.buttons["Add link"].tap()
        let field = app.textFields["linkSheet.address"]
        XCTAssertTrue(field.appears(within: 5), failure(in: app, "Add link did not open its sheet"))
        XCTAssertTrue(field.rests(within: 5), failure(in: app, "The sheet did not come to rest"))
        return field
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
}
