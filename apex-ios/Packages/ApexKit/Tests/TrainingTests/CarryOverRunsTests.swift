import Core
import Foundation
import Testing

@testable import Training

/// The old app's runs and resources, which have a home now (`docs/plans/2026-12-03-import-runs-resources.md`): its
/// `run_logs` as the Run tab's logged runs, its `exercise_resources` as Resources' links.
struct CarryOverRunsTests {
    private static func runLog(
        on date: String = "2026-08-03",
        minutes: Double = 32.5,
        miles: Double? = 3.1,
        pain: Int? = 2,
        painNextDay: Int? = nil,
        notes: String? = nil,
        pickups: Bool = false,
        session: String? = nil,
        isSample: Bool = false
    ) -> OldRecords.RunLog {
        OldRecords.RunLog(
            date: date,
            minutes: minutes,
            miles: miles,
            pain: pain,
            painNextDay: painNextDay,
            notes: notes,
            pickups: pickups,
            sessionID: session,
            isSample: isSample)
    }

    private static func carried(_ old: OldRecords) -> CarryOver {
        var made = 0
        return CarryOver(old, zone: CarryOverTests.zone) {
            made += 1
            return "added-\(made)"
        }
    }

    @Test func aRunComesOverInMetersAndSeconds() throws {
        let carried = Self.carried(OldRecords(runLogs: [Self.runLog(pickups: true)]))
        let run = try #require(carried.loggedRuns.first)
        #expect(run.day == Day(iso: "2026-08-03"))
        #expect(abs(run.meters - 3.1 * 1_609.344) < 0.000_1)
        #expect(run.seconds == 1_950)
        #expect(run.hasIntervals)
        #expect(run.painDuring == 2)
        #expect(run.painAfter == nil)
        #expect(run.place == .treadmill)
        #expect(run.rpe == nil)
        #expect(carried.report.written.loggedRuns == 1)
    }

    @Test func aRunKeepsItsPainNextDayAndItsNoteTrimmed() throws {
        let carried = Self.carried(OldRecords(runLogs: [Self.runLog(painNextDay: 3, notes: "  calf tight \n")]))
        let run = try #require(carried.loggedRuns.first)
        #expect(run.painAfter == 3)
        #expect(run.note == "calf tight")
    }

    @Test func aNoteOfOnlySpacesIsNone() throws {
        let carried = Self.carried(OldRecords(runLogs: [Self.runLog(notes: "   ")]))
        #expect(try #require(carried.loggedRuns.first).note == nil)
    }

    @Test func aRunWithNoDistanceIsLeftOutAndCounted() {
        let carried = Self.carried(OldRecords(runLogs: [Self.runLog(miles: nil), Self.runLog(miles: 0)]))
        #expect(carried.loggedRuns.isEmpty)
        #expect(carried.report.leftOut[.noDistance] == 2)
    }

    @Test func aRunTheTableCannotHoldIsLeftOut() {
        let carried = Self.carried(OldRecords(runLogs: [Self.runLog(on: "Aug 3"), Self.runLog(minutes: 0)]))
        #expect(carried.loggedRuns.isEmpty)
        #expect(carried.report.leftOut[.outsideTable] == 2)
    }

    @Test func aSampleRunIsLeftOut() {
        let carried = Self.carried(OldRecords(runLogs: [Self.runLog(isSample: true)]))
        #expect(carried.loggedRuns.isEmpty)
        #expect(carried.report.leftOut[.sample] == 1)
    }

    @Test func aPainOutsideTheScaleIsDroppedAndItsRunComesOver() throws {
        let carried = Self.carried(OldRecords(runLogs: [Self.runLog(pain: 11, painNextDay: -1)]))
        let run = try #require(carried.loggedRuns.first)
        #expect(run.painDuring == nil)
        #expect(run.painAfter == nil)
        #expect(carried.report.leftOut[.painOutside] == 2)
    }

    @Test func aRunsSessionLinkHasNoHomeAndIsCountedByName() {
        let carried = Self.carried(OldRecords(runLogs: [Self.runLog(session: "s1"), Self.runLog()]))
        #expect(carried.loggedRuns.count == 2)
        #expect(carried.report.leftOut[.fieldNoHome("run_logs.session_id")] == 1)
    }

    @Test func runLogsAreNoLongerATableWithNoHome() {
        let carried = Self.carried(OldRecords(runLogs: [Self.runLog()]))
        #expect(carried.report.leftOut[.noHome("run_logs")] == nil)
        #expect(carried.report.read["run_logs"] == 1)
    }

    // MARK: - Resources

    private static func resource(
        of exercise: String,
        label: String = "Form video",
        url: String = "https://example.com/v",
        at created: String? = "2026-08-03 14:22:01"
    ) -> OldRecords.Resource {
        OldRecords.Resource(exerciseID: exercise, label: label, url: url, createdAt: created)
    }

    @Test func aResourceComesOverAsALinkOfItsExercise() throws {
        let squat = try #require(OldIDs.exercises.first { $0.value == "back-squat" }?.key)
        let carried = Self.carried(
            OldRecords(resources: [Self.resource(of: squat, label: " Squat cues ", url: " https://example.com/s ")]))
        let link = try #require(carried.links.first)
        #expect(link.exerciseID == "back-squat")
        #expect(link.title == "Squat cues")
        #expect(link.address == "https://example.com/s")
        #expect(link.added == (try CarryOverTests.moment("2026-08-03T14:22:01.000Z")))
        #expect(carried.report.written.links == 1)
        #expect(carried.report.read["exercise_resources"] == 1)
        #expect(carried.report.leftOut[.noHome("exercise_resources")] == nil)
    }

    @Test func aResourceOfAnExerciseNotHereAddsTheExerciseThoughNoWorkoutNamesIt() throws {
        let library = OldRecords.LibraryExercise(
            id: "nordic_curl", name: "Nordic Curl", type: "accessory", muscleGroups: "[]")
        let carried = Self.carried(OldRecords(exercises: [library], resources: [Self.resource(of: "nordic_curl")]))
        let added = try #require(carried.added.first)
        #expect(added.fields.name == "Nordic Curl")
        #expect(try #require(carried.links.first).exerciseID == added.id)
        #expect(carried.report.leftOut[.libraryNotNeeded] == nil)
    }

    @Test func aBlankResourceIsLeftOut() {
        let carried = Self.carried(
            OldRecords(resources: [Self.resource(of: "x", label: " "), Self.resource(of: "x", url: "")]))
        #expect(carried.links.isEmpty)
        #expect(carried.added.isEmpty)
        #expect(carried.report.leftOut[.blankResource] == 2)
        #expect(carried.report.lines.contains("Left out 2 · resources with no title or address"))
    }

    @Test func aResourceWithNoReadableMomentIsAddedWhenTheImportRan() throws {
        let imported = try CarryOverTests.moment("2026-12-03T12:00:00.000Z")
        let carried = CarryOver(
            OldRecords(resources: [Self.resource(of: "back_squat", at: "yesterday")]),
            zone: CarryOverTests.zone,
            importedAt: imported)
        #expect(try #require(carried.links.first).added == imported)
    }

    @Test func aRunOfADayOrMoreIsLeftOut() {
        let carried = Self.carried(
            OldRecords(runLogs: [Self.runLog(minutes: 1_440), Self.runLog(minutes: .infinity)]))
        #expect(carried.loggedRuns.isEmpty)
        #expect(carried.report.leftOut[.outsideTable] == 2)
    }

    @Test func theReportSaysWhatCameOverToTheRunTabAndResources() {
        let carried = Self.carried(
            OldRecords(runLogs: [Self.runLog(), Self.runLog()], resources: [Self.resource(of: "x")]))
        #expect(carried.report.lines.contains("2 runs for the Run tab · 1 resource"))
    }
}
