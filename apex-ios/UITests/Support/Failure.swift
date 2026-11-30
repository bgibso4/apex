import XCTest

extension XCTestCase {
    /// What went wrong, and whether the app is showing that it could not read its data: a store that does not work
    /// must never pass for an empty one.
    @MainActor
    func failure(in app: XCUIApplication, _ message: String) -> String {
        app.staticTexts["Could not read your data"].exists ? "\(message): the app could not read its data" : message
    }
}
