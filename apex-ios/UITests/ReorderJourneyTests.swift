import XCTest

/// ••• › Reorder (Ben, 2026-12-22: "the exercise re-order is not working. Nothing is happening", and "re-order on the
/// screen instead of in that new sheet"): on the live demo's workout, the Exercises part turns into its rows in place,
/// no sheet; Hammer Curl, the last slot, dragged by its handle at once (no hold first: the old rows lifted only after a
/// still press of half a second, and a drag started at once did nothing) above Barbell Row, the first not finished;
/// ✓; and the cards then show Hammer Curl's above Barbell Row's. Every row and card is found by its identifier.
@MainActor
final class ReorderJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testARowDraggedByItsHandleAtOnceIsKept() {
        let app = launchApp(["-State", "live.exercises"])
        XCTAssertTrue(app.buttons["live.end"].appears(within: 10), failure(in: app, "The workout did not open"))
        app.buttons["More"].tap()
        app.buttons["Reorder"].tap()

        let curl = app.descendants(matching: .any)["reorder.handle.hammer-curl"]
        let row = app.descendants(matching: .any)["reorder.handle.barbell-row"]
        XCTAssertTrue(curl.appears(within: 5), failure(in: app, "Reorder did not open"))
        XCTAssertFalse(app.buttons["sheet.done"].exists, failure(in: app, "Reorder opened a sheet"))
        curl.press(forDuration: 0.05, thenDragTo: row)
        app.buttons["live.reorder.keep"].tap()

        let curlCard = app.descendants(matching: .any)["live.exercise.hammer-curl"]
        let rowCard = app.descendants(matching: .any)["live.exercise.barbell-row"]
        XCTAssertTrue(curlCard.appears(within: 5), failure(in: app, "✓ did not bring the cards back"))
        XCTAssertLessThan(curlCard.frame.minY, rowCard.frame.minY, failure(in: app, "The order was not kept"))
    }
}
