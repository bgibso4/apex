import Core
import Foundation
import OSLog
import Observation
import Training

/// The Run tab's model: one read of the logged runs and the units, and the page made of them (plan
/// 2026-12-03-run-tab). It reads when the tab is shown, and again when storage changed since.
@Observable public final class RunModel {
    /// The page, or the failure of the read it comes from: never an empty page. Nil until the tab is first shown:
    /// launching the app does not pay for the read.
    public private(set) var page: Loaded<RunPage>?

    private let storage: any RunLogStorage & UnitsStorage
    private let today: () -> Day
    private var isStale = true
    private static let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(storage: any RunLogStorage & UnitsStorage, today: @escaping () -> Day) {
        self.storage = storage
        self.today = today
    }

    /// The tab is shown: read if it never was, and again if storage changed since.
    public func appear() {
        guard isStale else { return }
        isStale = false
        page = .reading("Run", logger: Self.logger) { [storage, today] in
            RunPage(try storage.loggedRuns(), today: today(), measures: Measures(try storage.units()))
        }
    }

    /// Storage changed (the bell), or the day may have: read again when next shown.
    public func storageChanged() { isStale = true }
}
