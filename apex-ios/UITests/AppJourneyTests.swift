import XCTest

/// The wiring from the app's entry point to its tabs, through the Workout tab's card to Programs, a program's
/// Progression and a lift's sheet, then Home's gear to Settings, whose Weight is stored: the real app on a real database file, with no designed state. The device lab's
/// way in is `LabDoorJourneyTests`', where today's done card is under the wordmark. The file is the UI tests' own,
/// emptied at launch: the simulator keeps it from run to run, another journey starts a program in it, and this one
/// expects none.
@MainActor
final class AppJourneyTests: XCTestCase {
    /// How far inside the close button's edge the journey taps it.
    private let closeEdgeInset: CGFloat = 5

    override func setUp() {
        continueAfterFailure = false
    }

    func testTheAppLaunchesToHomeAndTheTabsSwitch() {
        let app = launchApp(["-FreshData"])
        let homeCard = app.staticTexts["No Active Program"]
        // What the app shows in the place of data it could not read, at launch or on a screen. Seeing it fails the
        // journey: a store that does not work must never pass for an empty one.
        let storageFailed = app.staticTexts["Could not read your data"]
        XCTAssertTrue(
            homeCard.appears(within: 10),
            storageFailed.exists ? "The app could not open its database" : "Home did not appear")

        let tabs = app.tabBars.buttons
        for title in ["Progress", "Run"] {
            tabs[title].tap()
            XCTAssertTrue(tabs[title].satisfies("isSelected == true", within: 5), "\(title) is not selected")
            XCTAssertTrue(homeCard.disappears(within: 5), "Home's card is still there under \(title)")
        }

        // The Workout tab with no program is Home's card under its own title, and its Choose a program is the
        // way to Programs, which is pushed over Home: the app goes there. Programs reads the run from the database
        // on disk and lists the built-in programs. Which of them is active is the model's to prove, on the Mac.
        tabs["Workout"].tap()
        XCTAssertTrue(
            app.scrollViews.staticTexts["Workout"].appears(within: 5),
            failure(in: app, "The Workout tab did not appear"))
        XCTAssertFalse(storageFailed.exists, "The Workout tab could not read the store")
        app.buttons["Choose a program"].tap()
        let programs = app.navigationBars["Programs"]
        XCTAssertTrue(programs.appears(within: 5), "Programs did not open from the Workout tab")
        XCTAssertTrue(tabs["Home"].satisfies("isSelected == true", within: 5), "Programs is not over Home")
        XCTAssertFalse(storageFailed.exists, "Programs could not read the store")
        XCTAssertTrue(
            app.staticTexts["Pillars Hypertrophy"].appears(within: 5), "The built-in programs are not listed")

        // A program's preview, its Progression and a lift's sheet. The database holds no est. 1RM, so the lift reads
        // in percentages: the read of the est. 1RMs is wired, and found none.
        app.buttons["program.pillars-hypertrophy"].tap()
        let preview = app.navigationBars["Pillars Hypertrophy"]
        XCTAssertTrue(preview.appears(within: 5), "The preview did not open")
        app.buttons["Progression"].tap()
        let backSquat = app.buttons["lift.back-squat"]
        XCTAssertTrue(backSquat.appears(within: 5), "Progression does not list the main lifts")
        XCTAssertFalse(storageFailed.exists, "Progression could not read the store")
        XCTAssertTrue(
            backSquat.satisfies("label CONTAINS '4×8 · 79 → 84%'", within: 5),
            "Back Squat does not read in percentages: \(backSquat.label)")
        backSquat.tap()
        let sheetLine = app.staticTexts["In Pillars Hypertrophy · no est. 1RM yet"]
        XCTAssertTrue(sheetLine.appears(within: 5), "The lift's sheet did not open")
        // Closed by a tap near the edge of its close button's circle, not on the glyph in its middle: the whole
        // circle is the tap target.
        let close = app.buttons["Close"].frame
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: close.minX + closeEdgeInset, dy: close.midY))
            .tap()
        XCTAssertTrue(sheetLine.disappears(within: 5), "The lift's sheet did not close")
        preview.buttons.firstMatch.tap()

        programs.buttons.firstMatch.tap()
        XCTAssertTrue(homeCard.appears(within: 5), "Back did not return to Home")

        changeWeightInSettings(app)
    }

    /// Home's gear opens Settings on the database's units (lb: the file is emptied at launch); kg is picked, and once
    /// Settings has been left and opened again it is still kg: the pick was written to the file and read back.
    private func changeWeightInSettings(_ app: XCUIApplication) {
        let weight = { (unit: String) in app.descendants(matching: .any)["settings.weight.\(unit)"] }
        app.buttons["Settings"].tap()
        XCTAssertTrue(weight("lb").appears(within: 5), failure(in: app, "Home's gear did not open Settings in lb"))
        app.buttons["kg"].tap()
        XCTAssertTrue(weight("kg").appears(within: 5), failure(in: app, "Weight did not change to kg"))
        app.navigationBars["Settings"].buttons.firstMatch.tap()
        XCTAssertTrue(
            app.staticTexts["No Active Program"].appears(within: 5), failure(in: app, "Back did not return to Home"))
        app.buttons["Settings"].tap()
        XCTAssertTrue(weight("kg").appears(within: 5), failure(in: app, "Settings did not read kg back"))
    }
}
