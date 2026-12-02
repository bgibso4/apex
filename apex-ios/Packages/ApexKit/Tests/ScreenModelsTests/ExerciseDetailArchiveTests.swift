import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Exercise detail's ••• Archive and Unarchive (design/export/app/exercise.dc.html, the menu; plan
/// 2026-12-02-exercise-detail, PR 4): Archive asks first, then archives it today and stays on the page, which says
/// "Archived Aug 20" under its small title; Unarchive brings it back at once, asking nothing. Seen on Thursday
/// 2026-08-20.
struct ExerciseDetailArchiveTests: ProgressTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
    }

    private func squat() throws -> Exercise {
        try #require(try Program.sample("pillars").mainLifts.first { $0.lift.id == "back-squat" }?.lift)
    }

    private func detail(_ storage: (any AppStorage)? = nil) throws -> ExerciseDetailModel {
        home(storage).programs.exerciseDetail(of: try squat())
    }

    @Test func anExerciseNotArchivedSaysNothingAndOffersArchive() throws {
        let model = try detail()

        #expect(model.archivedLine == nil)
        #expect(!model.isArchived)
    }

    @Test func archiveAsksFirstAndArchivesNothingUntilConfirmed() throws {
        let model = try detail()

        model.askToArchive()

        #expect(model.isAskingToArchive)
        #expect(try fixture.store.exercises().archived.isEmpty)
    }

    @Test func confirmedItIsArchivedTodayAndThePageSaysSo() throws {
        let model = try detail()
        model.askToArchive()

        model.archive()

        #expect(try fixture.store.exercises().archived == ["back-squat": day("2026-08-20")])
        #expect(model.isArchived)
        #expect(model.archivedLine == "Archived Aug 20")
        #expect(!model.isAskingToArchive)
    }

    @Test func anExerciseArchivedBeforeSaysItsDay() throws {
        try fixture.store.archive("back-squat", on: day("2026-07-02"))

        #expect(try detail().archivedLine == "Archived Jul 2")
    }

    @Test func unarchiveBringsItBackAtOnce() throws {
        try fixture.store.archive("back-squat", on: day("2026-07-02"))
        let model = try detail()

        model.unarchive()

        #expect(try fixture.store.exercises().archived.isEmpty)
        #expect(model.archivedLine == nil)
    }

    @Test func archivedElsewhereItIsReadAgainWhenShown() throws {
        let model = try detail()
        try fixture.store.archive("back-squat", on: day("2026-08-19"))

        model.storageChanged()
        model.appear()

        #expect(model.archivedLine == "Archived Aug 19")
    }

    @Test func aWriteThatFailsIsSaidAndNotPassedOffAsDone() throws {
        let model = try detail(FailingStorage(fixture.store, failsWrites: true))

        model.archive()

        #expect(model.writeFailure != nil)
        #expect(model.archivedLine == nil)
    }

    @Test func aReadOfTheArchiveThatFailsIsShownAsAFailure() throws {
        guard case .failed = try detail(FailingStorage(fixture.store, failsReads: true)).page else {
            Issue.record("A failed read was passed off as a page")
            return
        }
    }
}
