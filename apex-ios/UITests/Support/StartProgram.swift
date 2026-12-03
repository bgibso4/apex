import XCTest

extension XCTestCase {
    /// Taps a preview's Start program and answers Start's ask for each main lift with no est. 1RM, as a fresh
    /// database has none (exercise-decisions e4a), until `started` is there.
    @MainActor
    func startProgram(in app: XCUIApplication, until started: XCUIElement) {
        app.buttons["Start program"].tap()
        answerStartAsks(in: app, until: started)
    }

    /// Types 200 lb in each of Start's asks and ticks it, one lift after another, until `started` is there or 30 s
    /// have passed (the caller's own wait then says what is missing). A lift is answered once: an ask that stays
    /// (a write that failed) is left to that wait.
    @MainActor
    func answerStartAsks(in app: XCUIApplication, until started: XCUIElement) {
        let heading = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", " has no est. 1RM yet"))
            .firstMatch
        var answered: Set<String> = []
        let deadline = Date.now.addingTimeInterval(30)
        while !started.exists, Date.now < deadline {
            if heading.exists, case let lift = heading.label, !answered.contains(lift) {
                answered.insert(lift)
                app.typeText("200")
                app.buttons["Done"].firstMatch.tap()
            } else {
                // The next sheet, or Home, is a moment away: a short rest, as no single element is waited for.
                RunLoop.current.run(until: Date.now.addingTimeInterval(askPause))
            }
        }
    }
}

/// How long the ask's loop rests between two looks: the next ask's sheet and Home are both in its sight, so it is
/// shorter than the waits' one second (`Wait.swift`), which watches one element.
private let askPause: TimeInterval = 0.2
