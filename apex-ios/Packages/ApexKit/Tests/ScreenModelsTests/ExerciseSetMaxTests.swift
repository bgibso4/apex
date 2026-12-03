import Core
import Foundation
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Set est. 1RM (exercise-decisions turn 54: e1a, e2a, e3c; plan 2026-12-03-set-est-1rm): the sheet opens on a
/// number, ✓ keeps it, and the page's Now is yours, "set by hand", until the lift is next logged. The run is the
/// sample Pillars from Monday 2026-08-03.
struct ExerciseSetMaxTests: ProgressTesting {
    let fixture: LiveFixture

    init() throws {
        fixture = try LiveFixture()
        try fixture.store.startRun(of: "pillars", on: day("2026-08-03"))
    }

    private func detail(_ storage: (any AppStorage)? = nil) throws -> ExerciseDetailModel {
        let squat = try #require(try Program.sample("pillars").mainLifts.first { $0.lift.id == "back-squat" }?.lift)
        return home(storage).programs.exerciseDetail(of: squat)
    }

    private func pageOf(_ model: ExerciseDetailModel) throws -> ExerciseDetailPage {
        guard case .loaded(let page) = model.page else { throw NoPage(page: "exercise") }
        return page
    }

    private func at(_ iso: String) throws {
        fixture.clock.now = try #require(ISO8601DateFormatter().date(from: iso))
    }

    @Test func theSheetOpensOnTheSetsNumberAndSaysHowLongYoursLasts() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        let model = try detail()
        #expect(model.canSetMax)

        model.openSetMax()

        let sheet = try #require(model.settingMax)
        #expect(sheet.liftName == "Back Squat")
        #expect(sheet.draft == "350")
        #expect(
            sheet.line
                == "From your sets it's 350 lb. Yours is used until you next log Back Squat; then your sets take over.")
    }

    @Test func savedNowIsYoursSetByHandAndTheSheetCloses() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        try at("2026-08-20T09:00:00Z")
        let model = try detail()
        model.openSetMax()
        model.settingMax?.draft = "322.5"

        model.settingMax?.save()

        #expect(model.settingMax == nil)
        #expect(try fixture.store.statedMax(of: "back-squat")?.pounds == 322.5)
        let page = try pageOf(model)
        #expect(page.now == "323" && page.nowLabel == "Now · set by hand")
        model.openSetMax()
        #expect(model.settingMax?.draft == "322.5")
    }

    /// The store dates his number by the real clock; the later workout is logged after it.
    @Test func theLiftLoggedAfterwardsTakesItsSetsBack() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        try fixture.store.setEstimatedMax(320, for: "back-squat")
        #expect(try pageOf(try detail()).nowLabel == "Now · set by hand")

        fixture.clock.now = Date.now.addingTimeInterval(60)
        try done(
            week: 2,
            session: "lower-strength-squat",
            sets: ["back-squat": [1: SetValues(pounds: 135, reps: 5)]]
        )

        let page = try pageOf(try detail())
        #expect(page.now == "350" && page.nowLabel == "Now")
    }

    /// Now set by hand is shown whole, as every est. 1RM; the sheet opened on another chip says 6M's today.
    @Test func anotherChipsSheetSaysTodaysAndHisNumberIsWhole() throws {
        try squat(week: 1, on: "2026-08-03", 300)
        try fixture.store.setEstimatedMax(322.5, for: "back-squat")
        let model = try detail()
        #expect(try pageOf(model).now == "323")
        model.pick(.program)

        model.openSetMax()

        #expect(model.settingMax?.draft == "322.5")
        #expect(model.settingMax?.line.hasPrefix("From your sets it's 350 lb.") == true)
    }

    @Test func withNoSetsTheSheetOpensEmptyAndTakesOnlyAWeight() throws {
        let model = try detail()
        model.openSetMax()
        let sheet = try #require(model.settingMax)
        #expect(sheet.draft.isEmpty && !sheet.canSave)
        #expect(sheet.line == "Yours is used until you next log Back Squat; then your sets take over.")
        for text in ["abc", "0", "10000", "."] {
            sheet.draft = text
            #expect(!sheet.canSave, "\(text)")
        }
        sheet.draft = "135"
        #expect(sheet.canSave)
    }

    @Test func aWriteThatFailsIsSaidOverTheSheetWhichStays() throws {
        let failing = FailingStorage(fixture.store)
        let model = try detail(failing)
        model.openSetMax()
        model.settingMax?.draft = "320"
        failing.failsWrites = true

        model.settingMax?.save()

        #expect(model.settingMax?.failure != nil)
        #expect(try fixture.store.statedMax(of: "back-squat") == nil)
    }

    @Test func anAccessoryHasNoEstimatedMaxToSet() throws {
        let pillars = try Program.sample("pillars")
        let mainLifts = Set(pillars.mainLifts.map(\.lift.id))
        let row = try #require(
            pillars.sessions.flatMap(\.exercises).map(\.exercise).first { !mainLifts.contains($0.id) && $0.takesWeight }
        )
        let model = home().programs.exerciseDetail(of: row)
        #expect(!model.canSetMax)
    }
}
