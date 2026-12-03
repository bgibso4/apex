import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Session detail's read page in the Weight setting (README "Units"; follow-up 4 proves the formatter on this one
/// screen). Edit session stays in pounds until it takes kilograms (follow-up 7).
struct SessionDetailUnitsTests {
    @Test func inKilogramsTheReadPagesWeightsAreConverted() throws {
        let fixture = try LiveFixture()
        let id = try fixture.finishedSession()
        try fixture.store.setUnits(Units(weight: .kilograms, distance: .miles))

        let page = try LiveFixture.page(of: fixture.sessionDetail(id))

        let pullUp = try #require(page.exercises.first { $0.id == "weighted-pull-up" })
        #expect(pullUp.loadUnit == "kg")
        #expect(pullUp.rows.map(\.load) == ["20.4", "20.4", "20.4", "20.4"])
        let row = try #require(page.exercises.first { $0.id == "barbell-row" })
        #expect(row.rows.map(\.load) == ["74.8", "74.8", "74.8", "74.8"])
    }

    @Test func inKilogramsThePRsAreInKilograms() throws {
        let fixture = try LiveFixture()
        let id = try fixture.finishedSession()
        try fixture.store.setUnits(Units(weight: .kilograms, distance: .miles))

        let page = try LiveFixture.page(of: fixture.sessionDetail(id))

        // 45 lb, a 5-rep record; the row's est. 1RM of 165 × 8, to the whole kilogram.
        #expect(page.heading.records.map(\.value).first == "20.4 kg")
        #expect(page.heading.records.allSatisfy { $0.value.hasSuffix(" kg") })
    }

    @Test func inPoundsTheReadPageIsAsStored() throws {
        let fixture = try LiveFixture()
        let id = try fixture.finishedSession()

        let page = try LiveFixture.page(of: fixture.sessionDetail(id))

        let pullUp = try #require(page.exercises.first { $0.id == "weighted-pull-up" })
        #expect(pullUp.loadUnit == "lb")
        #expect(pullUp.rows.map(\.load) == ["45", "45", "45", "45"])
    }

    @Test func editSessionStaysInPoundsWhateverTheSetting() throws {
        let fixture = try LiveFixture()
        let id = try fixture.finishedSession()
        try fixture.store.setUnits(Units(weight: .kilograms, distance: .miles))

        let page = try LiveFixture.page(of: fixture.sessionDetail(id))

        let pullUp = try #require(page.editExercises.first { $0.id == "weighted-pull-up" })
        #expect(pullUp.loadUnit == "lb")
        #expect(pullUp.rows.map(\.load) == ["45", "45", "45", "45"])
    }

    @Test func aSettingTheStoreCannotReadFailsThePage() throws {
        let fixture = try LiveFixture()
        let id = try fixture.finishedSession()
        let storage = FailingStorage(fixture.store)
        storage.failsUnitsRead = true

        let model = SessionDetailModel(id: id, storage: storage, programs: Program.samples)

        guard case .failed = model.page else {
            Issue.record("expected the page to fail, got \(model.page)")
            return
        }
    }
}
