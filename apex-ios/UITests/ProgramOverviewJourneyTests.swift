import XCTest

/// The active program's overview: from Home's card to its weeks and a session's preview, its Progression and a
/// lift's sheet, through its menu to Change schedule and a week that opens a day later, and to Programs and back.
/// The real app on a real database file, which the launch empties: the journey starts a program, and the
/// simulator keeps the file from run to run. What each screen says on which day is the models' to prove, on the
/// Mac: the run here starts on the day the test runs.
@MainActor
final class ProgramOverviewJourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testTheOverviewOpensFromHomeShowsTheRunAndLeadsToPrograms() {
        let app = launchApp(["-FreshData", "-Maxes"])
        XCTAssertTrue(app.staticTexts["No Active Program"].appears(within: 10), failure(in: app, "Home did not appear"))

        // An overview needs a program the app is on: Pillars, started today.
        app.buttons["Choose a program"].tap()
        app.buttons["program.pillars"].tap()
        app.buttons["Start program"].tap()
        XCTAssertTrue(app.buttons["home.program"].appears(within: 5), failure(in: app, "Pillars did not start"))

        // Home's card opens the overview, which reads the run from the database: its first week, in its first
        // block, with the week's sessions listed under This week.
        app.buttons["home.program"].tap()
        let overview = app.navigationBars["Pillars"]
        XCTAssertTrue(overview.appears(within: 5), failure(in: app, "The overview did not open from Home's card"))
        XCTAssertTrue(app.staticTexts["of 11 · Hypertrophy"].exists, "The top card does not say where the run is")
        XCTAssertTrue(app.staticTexts["This week"].exists, "This week is not listed")
        // A session's row is one button: its day and its name.
        let session = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Athletic Lower & Agility'"))
        XCTAssertEqual(session.count, 1, "This week does not list the week's sessions once")

        // A week opens in place to its sessions.
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Week 2'")).firstMatch.tap()
        XCTAssertTrue(
            session.element(boundBy: 1).appears(within: 5), "Week 2 did not open to its sessions")

        previewFridaysSession(session.element(boundBy: 1), in: app)
        XCTAssertTrue(overview.exists, "Back from the preview did not return to the overview")

        // Progression, in the week the run is in. The launch's `-Maxes` stored 200 lb for each lift, so the lift
        // reads in pounds; its sheet says it is planned in this program, from that est. 1RM.
        app.buttons["Progression"].tap()
        let backSquat = app.buttons["lift.back-squat"]
        XCTAssertTrue(backSquat.appears(within: 5), "Progression does not list the main lifts")
        XCTAssertTrue(
            backSquat.satisfies("label CONTAINS 'This week 4×8 · 150 lb'", within: 5),
            "Back Squat does not say this week's work: \(backSquat.label)")
        backSquat.tap()
        let sheetLine = app.staticTexts["Planned in Pillars · from your est. 1RM 200 lb"]
        XCTAssertTrue(sheetLine.appears(within: 5), "The lift's sheet did not open")
        app.buttons["Close"].tap()
        XCTAssertTrue(sheetLine.disappears(within: 5), "The lift's sheet did not close")

        // Change schedule, from the menu: its sheet opens on the day the run's weeks open on, which is today's.
        // Tomorrow's pill changes the line at once, and Save writes the choice: the overview reads the run again,
        // and week 2 opens a day later than seven days from today.
        app.buttons["More"].tap()
        app.buttons["Change schedule"].tap()
        let startsNow = app.staticTexts["Your week starts on \(weekday(daysFromNow: 0)) now."]
        XCTAssertTrue(startsNow.appears(within: 5), failure(in: app, "Change schedule did not open on today's day"))
        app.buttons["schedule.\(weekday(daysFromNow: 1))"].tap()
        let startsNextWeek = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Starts next week, '"))
        XCTAssertTrue(startsNextWeek.firstMatch.appears(within: 5), "Picking a day did not change the sheet")
        app.buttons["Save"].tap()
        XCTAssertTrue(startsNextWeek.firstMatch.disappears(within: 5), "Save did not close the sheet")
        app.buttons["Weeks"].tap()
        let weekTwo = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Week 2'")).firstMatch
        XCTAssertTrue(
            weekTwo.satisfies("label CONTAINS '\(monthAndDay(daysFromNow: 8))'", within: 5),
            failure(in: app, "Week 2 does not open a day later after Save: \(weekTwo.label)"))

        // The menu's way to Programs while a program is active, and the active program's card there: it goes
        // back to the overview under Programs.
        app.buttons["More"].tap()
        app.buttons["Browse programs"].tap()
        let programs = app.navigationBars["Programs"]
        XCTAssertTrue(programs.appears(within: 5), "Browse programs did not open Programs")
        app.buttons["program.pillars"].tap()
        XCTAssertTrue(programs.disappears(within: 5), "The active program's card did not leave Programs")
        XCTAssertTrue(overview.exists, "The active program's card did not go back to the overview")
    }

    /// A session's row opens its preview: the session's card, then the session laid out from the program,
    /// Friday's first exercise among its rows. Back leaves it.
    private func previewFridaysSession(_ row: XCUIElement, in app: XCUIApplication) {
        row.tap()
        let exercise = app.staticTexts["One-Foot Lateral Box Jump"]
        XCTAssertTrue(exercise.appears(within: 5), failure(in: app, "The session's preview did not open"))
        XCTAssertTrue(app.staticTexts["7 exercises"].exists, "The preview's card does not count the exercises")
        XCTAssertTrue(app.staticTexts["Warm-up"].exists, "The preview does not list the warm-up")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(exercise.disappears(within: 5), "Back did not leave the session's preview")
    }

    /// "Monday": the day of the week it is `days` from now, as the app names it.
    private func weekday(daysFromNow days: Int) -> String {
        day(days).formatted(Date.FormatStyle(locale: Locale(identifier: "en_US")).weekday(.wide))
    }

    /// "Aug 26": the day `days` from now, as the app writes a week's first day.
    private func monthAndDay(daysFromNow days: Int) -> String {
        day(days).formatted(Date.FormatStyle(locale: Locale(identifier: "en_US")).month(.abbreviated).day())
    }

    private func day(_ daysFromNow: Int) -> Date {
        Date.now.addingTimeInterval(TimeInterval(daysFromNow) * 24 * 60 * 60)
    }
}
