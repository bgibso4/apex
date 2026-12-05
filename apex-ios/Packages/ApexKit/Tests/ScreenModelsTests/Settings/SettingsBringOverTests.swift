import Core
import Foundation
import ScreenModels
import Store
import Testing
import Training

/// Backup's Bring over old records shows only while APEX holds no record (Ben's pick 8, 2026-12-04; plan
/// import-in-the-real-app, PR 2): the same rule as the import's refusal (`holdsRecords`), on the real store.
struct SettingsBringOverTests {
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    private func home(_ storage: any AppStorage) throws -> HomeModel {
        let today = try #require(Day(iso: "2026-08-20"))
        return HomeModel(programs: ProgramsModel(programs: Program.samples, storage: storage) { today })
    }

    private func settings(on home: HomeModel) throws -> SettingsModel {
        home.openSettings()
        guard case .settings(let settings) = home.path.last else { throw NotOpened() }
        return settings
    }

    private struct NotOpened: Error {}

    private func logARun() throws {
        try store.saveRun(LoggedRun(day: try #require(Day(iso: "2026-08-18")), meters: 5_000, seconds: 1_800))
    }

    @Test func anEmptyAPEXOffersTheOldRecords() throws {
        #expect(try settings(on: home(store)).offersBringOver)
    }

    /// A setting is not a record: the units chosen before the import keep the row.
    @Test func aSettingAloneStillOffersThem() throws {
        try store.setWeightUnit(.kilograms)

        #expect(try settings(on: home(store)).offersBringOver)
    }

    @Test func oneRecordHidesTheRow() throws {
        try logARun()

        #expect(try !settings(on: home(store)).offersBringOver)
    }

    /// Settings open while the first record is written: the bell's read takes the row away.
    @Test func theRowGoesAtTheWriteThatGivesAPEXItsFirstRecord() throws {
        let home = try home(store)
        let settings = try settings(on: home)

        try logARun()
        home.refresh()

        #expect(!settings.offersBringOver)
    }

    /// The import's own write rings the bell, which takes the row away before the report is ready: the report is
    /// pushed on Home's path, over Settings, and not tied to the row, so it shows all the same (plan
    /// import-in-the-real-app, PR 3).
    @Test func theReportShowsThoughTheImportsOwnWriteTookTheRowAway() throws {
        let bell = StorageBell()
        let store = try Store(.inMemory, bell: bell)
        let storage = FailingStorage(store)
        let carried = CarryOverReport(
            read: ["sessions": 1], written: CarryOver.Counts(loggedRuns: 1), leftOut: [:], daysThatDisagree: 0)
        storage.oldFile = { store in
            try store.saveRun(LoggedRun(day: try #require(Day(iso: "2026-08-18")), meters: 5_000, seconds: 1_800))
            return carried
        }
        let app = AppModel(home: try home(storage), bell: bell)
        let settings = try settings(on: app.home)
        #expect(settings.offersBringOver)

        settings.bringOver.bringOver(from: URL(filePath: "/old/apex.db"))

        #expect(!settings.offersBringOver)
        #expect(app.home.path == [.settings(settings), .bringOverReport(BringOverReport(carried))])
    }

    /// A read that fails hides the row: the store refuses a database holding a record anyway.
    @Test func aFailedReadHidesTheRow() throws {
        #expect(try !settings(on: home(FailingStorage(store, failsReads: true))).offersBringOver)
    }
}
