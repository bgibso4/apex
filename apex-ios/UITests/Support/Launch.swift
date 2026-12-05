import XCTest

extension XCTestCase {
    /// The app, launched with `-UITest` (no animations) on the journeys' day (`JourneyDay`), and then `flags`.
    @MainActor
    func launchApp(_ flags: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UITest", "-Today", JourneyDay.iso] + flags
        app.launch()
        return app
    }
}
