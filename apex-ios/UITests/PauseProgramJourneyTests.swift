import XCTest

/// Pausing a program and coming back to it, in two flows (one journey until it took 19.5 s on a calm Mac,
/// 2026-12-03). The pause survives a kill: Pillars started on a real database file, which the first launch empties,
/// paused from the overview's menu through the system's dialog, the app killed and launched again with no flag,
/// Home saying so on its own paused card, then Resume program there. And the overview's own way there and back,
/// from the overview of a running program (`overview.weeks`, its database in memory): the dialog asks first, the
/// paused card, Resume program in the menu and no second pause. Where a pause moves a run's days, and what a write
/// that fails does, are the models' to prove, on the Mac. So is the third way back, Resume program on the
/// overview's card: all three end in one write (`ProgramOverviewPauseTests`, `HomeResumeTests`). Nothing depends
/// on the weekday: a pause starts on the day it is, and the designed state is drawn on the mocks' fixed day.
@MainActor
final class PauseProgramJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAPausedProgramStaysPausedAfterAKillAndResumesOnHome() {
        var app = launchApp(["-FreshData", "-Maxes"])
        XCTAssertTrue(app.staticTexts["No Active Program"].appears(within: 10), failure(in: app, "Home did not appear"))

        // Pausing needs a program the app is on: Pillars, started today.
        app.buttons["Choose a program"].tap()
        app.buttons["program.pillars"].tap()
        app.buttons["Start program"].tap()
        XCTAssertTrue(app.buttons["home.program"].appears(within: 5), failure(in: app, "Pillars did not start"))

        // Paused from the overview's menu, through the dialog; the paused card says it was written.
        app.buttons["home.program"].tap()
        XCTAssertTrue(app.navigationBars["Pillars"].appears(within: 5), failure(in: app, "The overview did not open"))
        pause(in: app)

        // Killed and launched again, with no flag: the pause was written to the file, not kept in memory. Home
        // says so in Today's place: the paused card, since today, and the line under the wordmark.
        app.terminate()
        app = launchApp()
        let resume = app.buttons["Resume program"]
        XCTAssertTrue(
            resume.appears(within: 10),
            failure(in: app, "Home does not show the program paused after the app was killed"))
        XCTAssertEqual(since(in: app).count, 1, "Home's card does not say since when")
        XCTAssertTrue(app.staticTexts["Pillars · Week 1 of 11 · Paused"].exists, "Home's line does not say Paused")

        // Resume program, on Home's card: Today is back in its place, and the line names the block again.
        resume.tap()
        XCTAssertTrue(resume.disappears(within: 5), failure(in: app, "Home's Resume program did nothing"))
        XCTAssertTrue(
            app.staticTexts["Pillars · Week 1 of 11 · Hypertrophy"].appears(within: 5),
            failure(in: app, "Home does not show the program resumed"))
        XCTAssertTrue(app.buttons["home.program"].exists, "Home lost the program")
    }

    func testTheOverviewPausesAndResumesFromItsMenu() {
        let app = launchApp(["-State", "overview.weeks"])
        XCTAssertTrue(app.buttons["More"].appears(within: 10), failure(in: app, "The overview did not open"))
        pause(in: app)

        // The overview stays, and opens with the paused card: since today, and the week's sessions undated.
        XCTAssertTrue(app.staticTexts["Paused"].exists, "The card does not say Paused")
        XCTAssertEqual(since(in: app).count, 1, "The card does not say since when")
        XCTAssertTrue(app.staticTexts["Dated when you resume"].exists, "The week's sessions still look dated")

        // The menu now offers the way back, and no second pause. Resume program there: the card goes and the week
        // has its days again.
        app.buttons["More"].tap()
        XCTAssertTrue(app.buttons["End program"].appears(within: 5), "The menu did not open")
        XCTAssertEqual(menuItem("Resume program", in: app).count, 1, "The menu does not offer Resume program")
        XCTAssertFalse(app.buttons["Pause program"].exists, "The menu offers to pause a paused program")
        menuItem("Resume program", in: app).firstMatch.tap()
        XCTAssertTrue(app.buttons["overview.resume"].disappears(within: 5), "The paused card is still up")
        XCTAssertTrue(app.staticTexts["Dated when you resume"].disappears(within: 5), "The week is still undated")
    }

    /// The overview's menu, then the system's dialog: nothing is paused until its button is tapped. The menu's item
    /// and the dialog's button differ by a capital.
    private func pause(in app: XCUIApplication) {
        app.buttons["More"].tap()
        app.buttons["Pause program"].tap()
        XCTAssertTrue(app.buttons["Pause Program"].appears(within: 5), "Pause program did not ask first")
        XCTAssertFalse(app.buttons["overview.resume"].exists, "The run was paused before the dialog was answered")
        app.buttons["Pause Program"].tap()
        XCTAssertTrue(
            app.buttons["overview.resume"].appears(within: 5), failure(in: app, "The paused card is not there"))
    }

    /// "Since Mon, Nov 30": the day is the day the test runs.
    private func since(in app: XCUIApplication) -> XCUIElementQuery {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Since '"))
    }

    /// The menu's item of that name. The paused card's button has the same words, and an identifier of its own.
    private func menuItem(_ name: String, in app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != 'overview.resume'", name))
    }
}
