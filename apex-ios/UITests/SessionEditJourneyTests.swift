import XCTest

/// Edit session's controls take a tap on the whole of what they draw (issue 378; Ben on the phone, 2026-12-05:
/// "The add set button is not fully clickable"). From the designed state `session.edit`, its database in memory:
/// the first card's Add set is its 40-point bar, and taps near its two ends each add a set; a set's bin, tapped
/// near its end, takes one away. What Add set and the bin do is the draft's, proved on the Mac.
@MainActor
final class SessionEditJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAddSetAndTheBinTakeATapNearTheirEnds() {
        let app = launchApp(["-State", "session.edit"])
        let add = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'session.addSet.'")).firstMatch
        XCTAssertTrue(add.appears(within: 10), failure(in: app, "Edit session did not open"))
        // The first card's Add set opens under the tab bar: up into the middle, with room for the sets it adds.
        for _ in 0..<4 where add.frame.midY > app.windows.firstMatch.frame.midY {
            app.swipeUp(velocity: .slow)
        }
        // Its element is the bar Ben sees, 40 high as drawn (session-decisions, turn 9a), so a tap near its end is on
        // the bar. On the label's touch area alone, the element was this size too and the tap took nothing.
        XCTAssertEqual(add.frame.height, 40, accuracy: 1, failure(in: app, "Add set is not the size of its bar"))

        // The first card's sets, each by its own bin (not its swipe's, which is hidden until swiped).
        let exercise = add.identifier.dropFirst("session.addSet.".count)
        let bins = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "session.removeSet.\(exercise)."))
        let sets = bins.count
        add.tap(near: .leading)
        XCTAssertTrue(count(of: bins, is: sets + 1), failure(in: app, "A tap near Add set's left end added nothing"))
        add.tap(near: .trailing)
        XCTAssertTrue(count(of: bins, is: sets + 2), failure(in: app, "A tap near Add set's right end added nothing"))

        // The bin is its 40-point square, and takes a tap near its end.
        let bin = bins.element(boundBy: 0)
        XCTAssertEqual(bin.frame.width, 40, accuracy: 1, failure(in: app, "The bin is not the size of its square"))
        bin.tap(near: .leading)
        XCTAssertTrue(count(of: bins, is: sets + 1), failure(in: app, "A tap near the bin's end took nothing away"))
    }

    /// True once the query finds `expected` elements, within 5 seconds.
    private func count(of query: XCUIElementQuery, is expected: Int) -> Bool {
        query.element(boundBy: expected - 1).appears(within: 5)
            && query.element(boundBy: expected).disappears(within: 5)
    }
}
