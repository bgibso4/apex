import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Edit run and Delete run, from a run's detail sheet (run-decisions turns 12 to 21; plan 2026-12-03-run-tab, PR 2),
/// through the Run tab's model, on Thursday 2026-08-20 as the demo is.
@MainActor struct RunEditTests {
    private let store: Store
    private let today: Day

    init() throws {
        store = try Store(.inMemory)
        today = try #require(Day(iso: "2026-08-20"))
    }

    private func model(_ storage: (any AppStorage)? = nil) -> RunModel {
        let model = ProgramsModel(
            programs: Program.samples,
            storage: storage ?? store,
            today: { [today] in today },
            now: { .now },
            zone: { .gmt }
        )
        .runLog()
        model.appear()
        return model
    }

    private func samples() throws {
        for run in LoggedRun.samples(endingOn: today) { try store.saveRun(run) }
    }

    private func page(_ model: RunModel) throws -> RunPage {
        guard case .loaded(let page)? = model.page else {
            Issue.record("No page: \(String(describing: model.page))")
            throw CancellationError()
        }
        return page
    }

    // MARK: - Edit run

    @Test func editRunOpensOnTheRunAsKeptAndSavesOnlyAChange() throws {
        try samples()
        let model = model()
        model.open(try #require(try page(model).recent.first?.id))
        model.edit()
        let form = try #require(model.logging)

        #expect(model.detail == nil)
        #expect(form.title == "Edit run")
        #expect(form.day == today.adding(days: -2))
        #expect(form.distance == "3.4")
        #expect(form.time == "3200")
        #expect(form.timeShown == "32:00")
        #expect(form.painDuring == 2)
        #expect(form.painAfter == 3)
        #expect(form.rpe == 7)
        #expect(form.note == "Felt good. New shoes.")
        #expect(!form.canSave)

        form.time = "3100"
        #expect(form.canSave)
        form.save()

        let runs = try store.loggedRuns()
        #expect(runs.count == 12)
        #expect(runs.first?.seconds == 1_860)
        #expect(runs.first?.id == LoggedRun.samples(endingOn: today).first?.id)
        #expect(model.saves == 1)
    }

    @Test func aDistanceLeftAsItWasKeepsItsMetersExactly() throws {
        let run = LoggedRun(day: today, meters: 5_471.77, seconds: 1_920)
        try store.saveRun(run)
        let model = model()
        model.open(run.id)
        model.edit()
        let form = try #require(model.logging)
        form.rpe = 8
        form.save()

        #expect(try store.loggedRuns().first?.meters == 5_471.77)
    }

    @Test func aRunOfAnHourAndMoreIsEditedAsItsDigits() throws {
        let run = LoggedRun(day: today, meters: 16_000, seconds: 3_930)
        try store.saveRun(run)
        let model = model()
        model.open(run.id)
        model.edit()
        let form = try #require(model.logging)

        #expect(form.time == "10530")
        #expect(form.timeShown == "1:05:30")
        #expect(!form.canSave)
    }

    @Test func aRunDatedAfterTodayIsEditedOnToday() throws {
        let run = LoggedRun(day: today.adding(days: 1), meters: 5_000, seconds: 1_500)
        try store.saveRun(run)
        let model = model()
        model.open(run.id)
        model.edit()

        #expect(model.logging?.day == today)
    }

    // MARK: - Delete run

    @Test func deleteRunAsksThenRemovesTheRun() throws {
        try samples()
        let model = model()
        let first = try #require(try page(model).recent.first?.id)
        model.open(first)
        model.askToDelete()
        #expect(model.isAskingToDelete)

        model.delete()

        #expect(model.detail == nil)
        #expect(try store.loggedRuns().count == 11)
        #expect(try page(model).lastRun?.date == "Sat, Aug 15")
    }

    @Test func aFailedDeleteIsSaidAndTheRunStays() throws {
        try samples()
        let model = model(FailingStorage(store, failsWrites: true))
        model.open(try #require(try page(model).recent.first?.id))
        model.askToDelete()
        model.delete()

        #expect(model.failure != nil)
        #expect(model.detail != nil)
        #expect(try store.loggedRuns().count == 12)
    }
}
