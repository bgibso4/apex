import XCTest

/// The Program review: open over the app after the run's last session, tapped through its six frames (the right half
/// goes on, the left half back), the Personal records opened in place with "and N more", then View program summary,
/// its Replay the story opening the story again with ✕ back on the summary, and its Back to Home. It starts on the
/// review's first frame (`review.program`, the sample Pillars done to its last session): Done opening the review is
/// the models' to prove, on the Mac (`ProgramReviewWiringTests`), as is every number the frames show.
@MainActor
final class ProgramReviewJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    // The eyebrows are drawn upper case, as their labels read.
    func testTheReviewIsTappedThroughAndLeftForTheSummaryReplayedThenHome() {
        let app = launchApp(["-State", "review.program"])
        let showedUp = app.staticTexts["YOU SHOWED UP"]
        XCTAssertTrue(app.buttons["View program summary"].appears(within: 10), failure(in: app, "No review"))

        // On, then back, then on through every frame. Taps go above the frames' content, under the header.
        next(in: app)
        XCTAssertTrue(showedUp.appears(within: 5), failure(in: app, "A tap on the right did not go on"))
        previous(in: app)
        XCTAssertTrue(showedUp.disappears(within: 5), failure(in: app, "A tap on the left did not go back"))
        next(in: app)
        next(in: app)
        XCTAssertTrue(app.staticTexts["STRONGER"].appears(within: 5), failure(in: app, "No Stronger"))
        next(in: app)
        XCTAssertTrue(app.staticTexts["PERSONAL RECORDS"].appears(within: 5), failure(in: app, "No Personal records"))

        // "and N more" opens the rest in place: the frame stays, the link folds away.
        let more = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'and '")).firstMatch
        XCTAssertTrue(more.appears(within: 5), failure(in: app, "No \"and N more\""))
        more.tap()
        XCTAssertTrue(more.disappears(within: 5), failure(in: app, "\"and N more\" did not fold away"))
        XCTAssertTrue(app.staticTexts["PERSONAL RECORDS"].exists, "\"and N more\" left the frame")

        next(in: app)
        XCTAssertTrue(app.staticTexts["THE EXTRA WORK"].appears(within: 5), failure(in: app, "No extra work"))
        next(in: app)
        XCTAssertTrue(app.staticTexts["THAT WAS PILLARS"].appears(within: 5), failure(in: app, "No last frame"))

        // View program summary: the run's summary over Home, whose Back lands on Home.
        app.buttons["View program summary"].tap()
        let summary = app.descendants(matching: .any)["summary.top"]
        XCTAssertTrue(summary.appears(within: 5), failure(in: app, "The summary did not open"))
        XCTAssertFalse(app.buttons["View program summary"].exists, "The review is still up over the summary")
        // The summary is pushed as the review closes and Home comes forward. The bar takes the summary's title once
        // it has, and its Back is the summary's (the Workout tab's bar, where the state opened, stays in the tree).
        // The review's layer, fading over it, takes no touch from the start (`leavingLayer`): before, it took this
        // Back while it was still leaving, on a busy Mac (2026-12-04).
        let summaryBar = app.navigationBars["Pillars"]
        XCTAssertTrue(summaryBar.appears(within: 5), failure(in: app, "The summary's push did not end"))

        // Replay the story: the story again over the summary, with no View program summary; ✕ back on the summary.
        app.buttons["Replay the story"].tap()
        let complete = app.staticTexts["PROGRAM COMPLETE"]
        XCTAssertTrue(complete.appears(within: 5), failure(in: app, "Replay did not open the story"))
        XCTAssertFalse(app.buttons["View program summary"].exists, "A replay has View program summary")
        // The story takes no touch until it has come in (`arrivingLayer`, issue 352): ✕ waits for that.
        let arriving = app.descendants(matching: .any)["layer.arriving"]
        XCTAssertTrue(arriving.disappears(within: 5), failure(in: app, "The replay never finished coming in"))
        app.buttons["Close"].tap()
        XCTAssertTrue(complete.disappears(within: 5), failure(in: app, "✕ did not close the replay"))
        XCTAssertTrue(summary.exists, "✕ of the replay left the summary")
        summaryBar.buttons["BackButton"].tap()
        XCTAssertTrue(summary.disappears(within: 5), failure(in: app, "Back did not leave the summary"))
        XCTAssertTrue(app.tabBars.buttons["Home"].isSelected, "Back did not land on Home")
    }

    private func next(in app: XCUIApplication) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: Self.tapHeight)).tap()
    }

    private func previous(in app: XCUIApplication) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: Self.tapHeight)).tap()
    }

    /// Under the header (it ends 113 pt down the demo's 844) and above every frame's content, which is centred.
    private static let tapHeight = 0.2
}
