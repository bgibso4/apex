import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Log a run, Edit run, a run's detail sheet and Delete run (run-decisions turns 12 to 21; plan 2026-12-03-run-tab,
/// PR 2), through the Run tab's model, on Thursday 2026-08-20 as the demo is.
@MainActor struct RunLogTests {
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

    /// Log a run, open, with a distance and a time typed.
    private func typed(_ model: RunModel, _ distance: String, _ time: String) throws -> RunFormModel {
        model.openLog()
        let form = try #require(model.logging)
        form.distance = distance
        form.time = time
        return form
    }

    // MARK: - Log a run

    @Test func logARunOpensOnTodayOnTheTreadmillWithNothingTyped() throws {
        let model = model()
        model.openLog()
        let form = try #require(model.logging)

        #expect(form.title == "Log a run")
        #expect(form.day == today)
        #expect(form.dayText == "Thu, Aug 20")
        #expect(form.painLabel == "Pain")
        #expect(form.place == .treadmill)
        #expect(!form.hasIntervals)
        #expect(form.distance.isEmpty)
        #expect(form.distanceUnit == "mi")
        #expect(form.timeShown == nil)
        #expect(form.pace == nil)
        #expect(!form.canSave)
    }

    @Test func aDistanceAndATimeMakeAPaceAndLetItBeSaved() throws {
        let form = try typed(model(), "3.4", "3200")

        #expect(form.timeShown == "32:00")
        #expect(form.pace == "9:25 /mi")
        #expect(form.canSave)
    }

    @Test(arguments: [
        ("3200", "32:00"), ("10530", "1:05:30"), ("45", "0:45"), ("6000", "1:00:00"), ("960", nil), ("16000", nil),
        ("0", nil), ("", nil),
    ])
    func theTimeFillsFromTheRight(digits: String, shown: String?) throws {
        let form = try typed(model(), "3", digits)

        #expect(form.timeShown == shown)
        #expect(form.canSave == (shown != nil))
    }

    @Test(arguments: ["", "0", ".", "-1", "abc"])
    func noDistanceIsNoRun(distance: String) throws {
        #expect(try !typed(model(), distance, "3200").canSave)
    }

    @Test func aSavedRunIsKeptClosesTheSheetAndIsTheLastRun() throws {
        let model = model()
        let form = try typed(model, "3.4", "3200")
        form.place = .outside
        form.hasIntervals = true
        form.painDuring = 2
        form.rpe = 7
        form.note = "  Felt good.  "
        form.save()

        #expect(model.logging == nil)
        #expect(model.saves == 1)
        let kept = try #require(try store.loggedRuns().first)
        #expect(abs(kept.meters - 3.4 * 1_609.344) < 0.000_1)
        #expect(kept.seconds == 1_920)
        #expect(kept.day == today)
        #expect(kept.place == .outside)
        #expect(kept.hasIntervals)
        #expect(kept.painDuring == 2)
        #expect(kept.painAfter == nil)
        #expect(kept.rpe == 7)
        #expect(kept.note == "Felt good.")
        #expect(try page(model).lastRun?.line == "Outside · Intervals · Today")
    }

    @Test func aNoteOfOnlySpacesIsNoNote() throws {
        let model = model()
        let form = try typed(model, "3", "3000")
        form.note = "   "
        form.save()

        #expect(try store.loggedRuns().count == 1)
        #expect(try store.loggedRuns().first?.note == nil)
    }

    @Test func painAfterIsAskedOnlyForARunBeforeToday() throws {
        let model = model()
        let form = try typed(model, "3", "3000")
        #expect(!form.showsPainAfter)

        form.day = today.adding(days: -2)
        #expect(form.showsPainAfter)
        #expect(form.dayText == "Tue, Aug 18")
        #expect(form.painLabel == "Pain during")
        form.painAfter = 3
        form.save()

        #expect(try store.loggedRuns().first?.painAfter == 3)
    }

    @Test func aPainAfterGivenAndThenTheDayMovedToTodayIsNotKept() throws {
        let model = model()
        let form = try typed(model, "3", "3000")
        form.day = today.adding(days: -1)
        form.painAfter = 3
        form.day = today
        form.save()

        #expect(try store.loggedRuns().count == 1)
        #expect(try store.loggedRuns().first?.painAfter == nil)
    }

    @Test func noRunIsLoggedForADayToCome() throws {
        let form = try typed(model(), "3", "3000")
        form.day = today.adding(days: 3)

        #expect(form.day == today)
        #expect(form.latestDay == today)
    }

    @Test func inKilometersTheDistanceIsTypedInKilometers() throws {
        try store.setDistanceUnit(.kilometers)
        let model = model()
        let form = try typed(model, "5", "2500")

        #expect(form.distanceUnit == "km")
        #expect(form.pace == "5:00 /km")
        form.save()
        #expect(try store.loggedRuns().first?.meters == 5_000)
    }

    @Test func aFailedSaveIsSaidAndTheSheetStays() throws {
        let model = model(FailingStorage(store, failsWrites: true))
        let form = try typed(model, "3", "3000")
        form.save()

        #expect(form.failure != nil)
        #expect(model.logging != nil)
        #expect(model.saves == 0)
        #expect(try store.loggedRuns().isEmpty)
    }

    // MARK: - The detail sheet

    @Test func aRowOpensTheRunsDetail() throws {
        try samples()
        let model = model()
        let row = try #require(try page(model).recent.first)
        model.open(row.id)
        let detail = try #require(model.detail)

        #expect(detail.title == "Tue, Aug 18")
        #expect(detail.distance == "3.4")
        #expect(detail.unit == "mi")
        #expect(detail.time == "32:00")
        #expect(detail.pace == "9:25 /mi")
        #expect(detail.place == "Treadmill")
        #expect(detail.painLabel == "Pain during")
        #expect(detail.painDuring == "2")
        #expect(detail.painAfter == "3")
        #expect(detail.rpe == "7")
        #expect(detail.note == "Felt good. New shoes.")
    }

    @Test func whatWasNotGivenIsADashAndIntervalsAreSaidWithWhere() throws {
        try store.saveRun(
            LoggedRun(day: today, meters: 5_000, seconds: 1_500, place: .outside, hasIntervals: true))
        let model = model()
        model.open(try #require(try page(model).recent.first?.id))
        let detail = try #require(model.detail)

        #expect(detail.place == "Outside · Intervals")
        #expect(detail.painLabel == "Pain")
        #expect(detail.painDuring == "–")
        // Logged on its day: no Pain after row.
        #expect(detail.painAfter == nil)
        #expect(detail.rpe == "–")
        #expect(detail.note == nil)
    }

    @Test func aRunBeforeTodayWithNoPainAfterSaysADash() throws {
        let run = LoggedRun(day: today.adding(days: -1), meters: 5_000, seconds: 1_500, painDuring: 2)
        try store.saveRun(run)
        let model = model()
        model.open(run.id)

        #expect(model.detail?.painAfter == "–")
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
