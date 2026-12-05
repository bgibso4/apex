import XCTest

/// The Run tab, in two launches each under 15 s (one would pass 20). A fresh database has no run: Log a run keeps
/// 3 mi in 0:45 on the treadmill (as few keys as prove it: each tap is time), which Recent runs lists; its row opens
/// the run's detail, whose ••• Edit run makes it 5 mi. A run already kept (`-RunTwoDaysAgo`) is deleted from its
/// detail's ••• through the system's dialog, the detail opened from Runs (Show all), the path Ben took when its •••
/// did nothing on his phone (issue 377; the simulator opens it with or without that fix, so this walks his path and
/// does not prove the fix), and after a kill it is still gone. That a run kept outlives a kill is
/// the store's, proved on the Mac. A row is found by what it says, "Treadmill · 3.0 mi", never by its day.
@MainActor
final class RunJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testARunIsLoggedAndEdited() {
        let app = launchApp(["-FreshData"])
        openRun(in: app)
        XCTAssertTrue(app.staticTexts["No runs yet"].exists, failure(in: app, "A fresh Run tab has a run"))

        app.buttons["Log a run"].tap()
        type("3", into: "Distance", shows: ["3"], in: app)
        type("45", into: "Time", shows: ["0:04", "0:45"], in: app)
        app.buttons["sheet.done"].tap()
        let logged = app.staticTexts["Treadmill · 3.0 mi"]
        XCTAssertTrue(logged.appears(within: 5), failure(in: app, "The run logged is not in Recent runs"))

        // The row's detail, ••• Edit run: the Log sheet again, filled with the run, where the distance is retyped.
        openMenu(of: logged, in: app)
        app.buttons["Edit run"].tap()
        XCTAssertTrue(app.buttons["More"].disappears(within: 5), failure(in: app, "Edit run left the run's detail up"))
        XCTAssertTrue(
            app.staticTexts["Edit run"].appears(within: 5), failure(in: app, "Edit run did not open the run's sheet"))
        type("⌫5", into: "Distance", shows: ["0.0", "5"], in: app)
        app.buttons["sheet.done"].tap()
        XCTAssertTrue(
            app.staticTexts["Treadmill · 5.0 mi"].appears(within: 5),
            failure(in: app, "The run edited does not say 5.0 mi")
        )
    }

    func testARunDeletedStaysGoneAfterAKill() {
        var app = launchApp(["-FreshData", "-RunTwoDaysAgo"])
        openRun(in: app)
        let kept = app.staticTexts["Treadmill · 3.4 mi"]
        XCTAssertTrue(kept.exists, failure(in: app, "The run kept is not in Recent runs"))

        // Runs, pushed by Show all: its row opens the same detail sheet, from the page Ben opened it on.
        app.buttons["Show all 1"].tap()
        XCTAssertTrue(app.navigationBars["Runs"].appears(within: 5), failure(in: app, "Show all did not open Runs"))
        openMenu(of: kept, in: app)
        app.buttons["Delete run"].tap()
        let confirm = app.buttons["Delete Run"]
        XCTAssertTrue(confirm.appears(within: 5), failure(in: app, "Delete run did not ask"))
        confirm.tap()
        XCTAssertTrue(kept.disappears(within: 5), failure(in: app, "The run deleted is still in Runs"))

        // Killed and launched again, with no flag: the delete was written to the file.
        app.terminate()
        app = launchApp()
        openRun(in: app)
        XCTAssertTrue(
            app.staticTexts["No runs yet"].exists, failure(in: app, "The run deleted is back after the app was killed"))
        XCTAssertFalse(kept.exists, failure(in: app, "The run deleted is in Recent runs after the app was killed"))
    }

    /// The Run tab, at rest with its Log a run.
    private func openRun(in app: XCUIApplication) {
        app.tabBars.buttons["Run"].tap()
        XCTAssertTrue(app.buttons["Log a run"].appears(within: 5), failure(in: app, "The Run tab did not open"))
    }

    /// Taps a number's cell on the Log sheet, which brings up its keys, then each key in turn, as a finger does, each
    /// once the cell shows what the key before it typed: the field the keys type into is drawn clear, so a UI test
    /// sees no element with the keyboard's focus and `typeText` cannot wait for it. Keys tapped back to back were
    /// dropped (one run in nine), and so was the first key while the keyboard was still coming up (twice). "⌫" is the delete key; `shows` is what the cell says after each key.
    private func type(_ keys: String, into cell: String, shows: [String], in app: XCUIApplication) {
        app.staticTexts[cell].tap()
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.appears(within: 5), failure(in: app, "\(cell) did not bring up its keys"))
        XCTAssertTrue(
            keyboard.rests(within: 5), failure(in: app, "\(cell)'s keys did not come to rest"))
        for (key, shown) in zip(keys, shows) {
            let name = key == "⌫" ? "delete" : String(key)
            keyboard.keys.matching(NSPredicate(format: "label ==[c] %@", name)).firstMatch.tap()
            XCTAssertTrue(
                app.staticTexts[shown].appears(within: 3),
                failure(in: app, "\(cell) does not say \(shown) after the key \(name)"))
        }
    }

    /// Opens the row's detail sheet and its •••, and waits for its menu.
    private func openMenu(of row: XCUIElement, in app: XCUIApplication) {
        row.tap()
        let more = app.buttons["More"]
        XCTAssertTrue(more.appears(within: 5), failure(in: app, "The row did not open the run's detail"))
        more.tap()
        XCTAssertTrue(
            app.buttons["Edit run"].appears(within: 5), failure(in: app, "The run's ••• did not open its menu"))
    }
}
