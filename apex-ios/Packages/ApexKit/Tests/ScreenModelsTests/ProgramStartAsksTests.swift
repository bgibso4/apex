import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// Start asks for each main lift with no est. 1RM (exercise-decisions turn 54, e4a; Ben, 2026-11-29: "What do you
/// think your 1 rep max is?"): the same sheet as Set est. 1RM, titled Start <program>, one lift after another in
/// the program's order; ✓ on the last starts it. Summit's main lifts are Back Squat, Bench Press, Deadlift and
/// Overhead Press. Against the real store in memory.
struct ProgramStartAsksTests {
    private let store: Store
    private let today: Day

    init() throws {
        store = try Store(.inMemory)
        today = try #require(Day(iso: "2026-08-20"))
    }

    private func preview(_ storage: (any AppStorage)? = nil) throws -> ProgramPreviewModel {
        let programs = ProgramsModel(programs: Program.samples, storage: storage ?? store) { [today] in today }
        return try #require(programs.preview(of: "summit") {})
    }

    @Test func startAsksForEachMainLiftWithNoneAndStartsNothingYet() throws {
        try store.setEstimatedMax(225, for: "bench-press")
        let model = try preview()

        model.start()

        let sheet = try #require(model.asking)
        #expect(sheet.title == "Start Summit")
        #expect(sheet.heading == "Back Squat has no est. 1RM yet")
        #expect(
            sheet.line == "Summit works out its weights from it. Your best guess is fine; your first sets correct it.")
        #expect(sheet.liftName == "Back Squat" && sheet.draft.isEmpty)
        #expect(try store.currentRun() == nil)
    }

    @Test func eachTickKeepsItsLiftAndTheLastStartsTheProgram() throws {
        try store.setEstimatedMax(225, for: "bench-press")
        var started = 0
        let programs = ProgramsModel(programs: Program.samples, storage: store) { [today] in today }
        let model = try #require(programs.preview(of: "summit") { started += 1 })
        model.start()

        for (lift, pounds) in [("Back Squat", "315"), ("Deadlift", "405"), ("Overhead Press", "135")] {
            #expect(model.asking?.liftName == lift)
            #expect(try store.currentRun() == nil)
            model.asking?.draft = pounds
            model.asking?.save()
        }

        #expect(model.asking == nil)
        #expect(
            try store.estimatedMaxes()
                == ["back-squat": 315, "bench-press": 225, "deadlift": 405, "overhead-press": 135])
        #expect(try store.currentRun()?.programID == "summit")
        #expect(started == 1)
    }

    @Test func withEveryMainLiftsNumberStartStartsAtOnce() throws {
        for lift in ["back-squat", "bench-press", "deadlift", "overhead-press"] {
            try store.setEstimatedMax(200, for: lift)
        }
        let model = try preview()

        model.start()

        #expect(model.asking == nil)
        #expect(try store.currentRun()?.programID == "summit")
    }

    @Test func closedWithXNothingStartsAndStartAsksAgainFromTheFirstStillMissing() throws {
        let model = try preview()
        model.start()
        model.asking?.draft = "315"
        model.asking?.save()

        model.asking = nil
        #expect(try store.currentRun() == nil)
        model.start()

        #expect(model.asking?.liftName == "Bench Press")
    }

    @Test func aWriteThatFailsIsSaidOverTheSheetWhichStays() throws {
        let failing = FailingStorage(store)
        let model = try preview(failing)
        model.start()
        failing.failsWrites = true
        model.asking?.draft = "315"

        model.asking?.save()

        #expect(model.asking?.failure != nil && model.asking?.liftName == "Back Squat")
        #expect(try store.currentRun() == nil)
    }

    /// With another program active its question comes first; the lifts are asked once it is answered Start.
    @Test func withAnotherProgramActiveTheQuestionComesFirst() throws {
        try store.startRun(of: "pillars", on: today)
        let model = try preview()

        model.start()
        #expect(model.question != nil && model.asking == nil)
        model.confirmStart()

        #expect(model.asking?.liftName == "Back Squat")
        #expect(try store.currentRun()?.programID == "pillars")
    }

    /// The last ✓ keeps its number and then begins; a begin that fails is said over the sheet, which stays, so ✓
    /// again tries again.
    @Test func aStartThatFailsAfterTheLastTickIsSaidOverTheSheet() throws {
        for lift in ["back-squat", "bench-press", "deadlift"] {
            try store.setEstimatedMax(200, for: lift)
        }
        let failing = FailingStorage(store)
        let model = try preview(failing)
        model.start()
        model.asking?.draft = "135"
        failing.failsMaxesRead = true

        model.asking?.save()

        let sheet = try #require(model.asking)
        #expect(sheet.failure != nil && sheet.failureTitle == "Could not start Summit")
        #expect(try store.estimatedMaxes()["overhead-press"] == 135)
        #expect(try store.currentRun() == nil)

        failing.failsMaxesRead = false
        sheet.failure = nil
        sheet.save()
        #expect(model.asking == nil)
        #expect(try store.currentRun()?.programID == "summit")
    }

    /// Start tapped again before the sheet covers it keeps the sheet and what is typed in it.
    @Test func startTappedTwiceKeepsTheSheet() throws {
        let model = try preview()
        model.start()
        let sheet = try #require(model.asking)
        sheet.draft = "3"

        model.start()

        #expect(model.asking === sheet)
        #expect(sheet.draft == "3")
    }

    @Test func aWriteThatFailsSaysTheEstimatedMaxWasNotKept() throws {
        let failing = FailingStorage(store)
        let model = try preview(failing)
        model.start()
        failing.failsWrites = true
        model.asking?.draft = "315"

        model.asking?.save()

        #expect(model.asking?.failureTitle == "Could not keep the est. 1RM")
    }
}
