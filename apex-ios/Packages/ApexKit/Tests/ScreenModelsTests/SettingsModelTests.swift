import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Settings (settings-decisions 1a, 2b, 3a; README "Settings", "Units"): pushed from Home's gear; Weight and Distance
/// are written and read back, a write that fails is said; the rows that wait are the screen's alone.
struct SettingsModelTests {
    private let store: Store

    init() throws {
        store = try Store(.inMemory)
    }

    private func home(_ storage: any AppStorage) throws -> HomeModel {
        let today = try #require(Day(iso: "2026-08-20"))
        return HomeModel(programs: ProgramsModel(programs: Program.samples, storage: storage) { today })
    }

    private func settings(_ storage: (any AppStorage)? = nil) throws -> SettingsModel {
        let home = try home(storage ?? store)
        home.openSettings()
        guard case .settings(let settings) = home.path.last else { throw NotOpened() }
        return settings
    }

    private struct NotOpened: Error {}

    @Test func theGearPushesSettings() throws {
        let home = try home(store)

        home.openSettings()

        #expect(home.path.count == 1)
        guard case .settings = home.path.last else {
            Issue.record("expected Settings on the path, got \(home.path)")
            return
        }
    }

    @Test func itOpensOnTheStoredUnits() throws {
        try store.setDistanceUnit(.kilometers)

        #expect(try settings().units == .loaded(Units(weight: .pounds, distance: .kilometers)))
    }

    @Test func aPickIsStoredAndShown() throws {
        let model = try settings()

        model.setWeight(.kilograms)
        model.setDistance(.kilometers)

        #expect(try store.units() == Units(weight: .kilograms, distance: .kilometers))
        #expect(model.units == .loaded(Units(weight: .kilograms, distance: .kilometers)))
        #expect(model.failure == nil)
    }

    @Test func aReadThatFailsIsShownNotTheStandardUnits() throws {
        let storage = FailingStorage(store)
        storage.failsUnitsRead = true

        guard case .failed = try settings(storage).units else {
            Issue.record("expected the read to fail")
            return
        }
    }

    @Test func aWriteThatFailsIsSaidAndTheControlStaysAsStored() throws {
        let storage = FailingStorage(store, failsWrites: true)
        let model = try settings(storage)

        model.setWeight(.kilograms)

        #expect(model.failure != nil)
        #expect(model.units == .loaded(.standard))
        #expect(try store.units() == .standard)
    }

    /// A storage that fails every write shows that a tap on the unit already shown writes nothing.
    @Test func aTapOnTheUnitShownWritesNothing() throws {
        let model = try settings(FailingStorage(store, failsWrites: true))

        model.setWeight(.pounds)
        model.setDistance(.miles)

        #expect(model.failure == nil)
    }

    @Test func theVersionIsTheAppsAsHomeWasGivenIt() throws {
        let home = try home(store)
        home.version = "0.1.0 (1)"

        home.openSettings()

        guard case .settings(let settings) = home.path.last else { throw NotOpened() }
        #expect(settings.version == "0.1.0 (1)")
    }

    /// A unit picked in Settings rings the bell: Session detail, still on the path behind it, reads again when
    /// next shown and its weights follow.
    @Test func sessionDetailFollowsAPickOnItsNextAppearance() throws {
        let fixture = try LiveFixture()
        let id = try fixture.finishedSession()
        let app = try fixture.app()
        app.home.path.append(.sessionDetail(fixture.sessionDetail(id)))
        guard case .sessionDetail(let detail) = app.home.path.last else { throw NotOpened() }
        detail.appear()
        app.home.openSettings()
        guard case .settings(let settings) = app.home.path.last else { throw NotOpened() }

        settings.setWeight(.kilograms)
        app.home.path.removeLast()
        detail.appear()

        let page = try LiveFixture.page(of: detail)
        #expect(page.exercises.first { $0.id == "weighted-pull-up" }?.loadUnit == "kg")
    }
}
