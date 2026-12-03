import XCTest

/// The Run tab: on a fresh database it has no run yet. Log a run keeps 3.4 mi in 32:00 on the treadmill, which
/// Recent runs lists; its row opens the run's detail, whose ••• Edit run makes it 5 mi. Killed and launched again,
/// the run is kept as edited, and the detail's ••• deletes it through the system's dialog, back to no run. A row is
/// found by what it says, "Treadmill · 3.4 mi", never by the day (the test runs on the simulator's today).
@MainActor
final class RunJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testARunIsLoggedEditedSurvivesAKillAndIsDeleted() {
        var app = launchApp(["-FreshData"])
        openRun(in: app)
        XCTAssertTrue(app.staticTexts["No runs yet"].exists, failure(in: app, "A fresh Run tab has a run"))

        app.buttons["Log a run"].tap()
        type("3.4", into: "Distance", in: app)
        type("3200", into: "Time", in: app)
        app.buttons["sheet.done"].tap()
        let logged = app.staticTexts["Treadmill · 3.4 mi"]
        XCTAssertTrue(logged.appears(within: 5), failure(in: app, "The run logged is not in Recent runs"))

        // The row's detail, ••• Edit run: the Log sheet again, filled with the run, where the distance is retyped.
        openMenu(of: logged, in: app)
        app.buttons["Edit run"].tap()
        XCTAssertTrue(
            app.staticTexts["Edit run"].appears(within: 5), failure(in: app, "Edit run did not open the run's sheet"))
        type(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3) + "5", into: "Distance", in: app)
        app.buttons["sheet.done"].tap()
        let edited = app.staticTexts["Treadmill · 5 mi"]
        XCTAssertTrue(edited.appears(within: 5), failure(in: app, "The run edited does not say 5 mi"))

        // Killed and launched again, with no flag: the run was written to the file as edited.
        app.terminate()
        app = launchApp()
        openRun(in: app)
        XCTAssertTrue(edited.exists, failure(in: app, "The run edited is not kept after the app was killed"))

        openMenu(of: edited, in: app)
        app.buttons["Delete run"].tap()
        let confirm = app.buttons["Delete Run"]
        XCTAssertTrue(confirm.appears(within: 5), failure(in: app, "Delete run did not ask"))
        confirm.tap()
        XCTAssertTrue(
            app.staticTexts["No runs yet"].appears(within: 5), failure(in: app, "The run deleted is still the last run")
        )
        XCTAssertFalse(edited.exists, failure(in: app, "The run deleted is still in Recent runs"))
    }

    /// The Run tab, at rest with its Log a run.
    private func openRun(in app: XCUIApplication) {
        app.tabBars.buttons["Run"].tap()
        XCTAssertTrue(app.buttons["Log a run"].appears(within: 5), failure(in: app, "The Run tab did not open"))
    }

    /// Taps a number's cell on the Log sheet, which brings up its keys, and types `text`.
    private func type(_ text: String, into cell: String, in app: XCUIApplication) {
        app.staticTexts[cell].tap()
        app.typeText(text)
    }

    /// Opens the row's detail sheet and its •••.
    private func openMenu(of row: XCUIElement, in app: XCUIApplication) {
        row.tap()
        let more = app.buttons["More"]
        XCTAssertTrue(more.appears(within: 5), failure(in: app, "The row did not open the run's detail"))
        more.tap()
    }
}
