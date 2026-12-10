import Core
import Foundation
import ScreenModels
import Testing
import Training

/// The report Settings' Bring over old records shows (Ben's pick 8, 2026-12-04; plan import-in-the-real-app, PR 2):
/// the import's counts in plain words, what came over and what was left out, with no mock to follow.
struct BringOverReportTests {
    private static func report(
        read: [String: Int] = [:],
        written: CarryOver.Counts = CarryOver.Counts(),
        leftOut: [CarryOverReport.LeftOut: Int] = [:],
        daysThatDisagree: Int = 0,
        capped: Int = 0,
        withoutProgram: [String: Int] = [:]
    ) -> BringOverReport {
        BringOverReport(
            CarryOverReport(
                read: read,
                written: written,
                leftOut: leftOut,
                daysThatDisagree: daysThatDisagree,
                capped: capped,
                withoutProgram: withoutProgram))
    }

    /// Ben, 2026-12-09 (issue 234): a program APEX lacks is said under Brought over, its workouts without a program,
    /// after the programs, one line for each old program.
    @Test func workoutsWithoutAProgramAreSaidByTheProgramTheyCameFrom() {
        let report = Self.report(
            written: CarryOver.Counts(runs: 2, ratings: 3),
            withoutProgram: ["Functional Athlete v2": 6, "Old One": 1])

        #expect(
            report.broughtOver == [
                "2 programs",
                "6 workouts without a program, from Functional Athlete v2",
                "1 workout without a program, from Old One",
                "3 RPEs",
            ])
    }

    private static func run(_ name: String, _ first: String, _ last: String, sessions: Int) throws
        -> CarryOverReport.LeftOutRun
    {
        CarryOverReport.LeftOutRun(
            name: name,
            firstDay: try #require(Day(iso: first)),
            lastDay: try #require(Day(iso: last)),
            sessions: sessions)
    }

    @Test func theFiguresAreWorkoutsSetsEstOneRepMaxesAndRuns() {
        let report = Self.report(
            written: CarryOver.Counts(workouts: 58, sets: 1_204, estimatedMaxes: 6, loggedRuns: 26))

        #expect(
            report.figures == [
                Stat(value: "58", label: "Workouts"),
                Stat(value: "1,204", label: "Sets"),
                Stat(value: "6", label: "Est. 1RMs"),
                Stat(value: "26", label: "Runs"),
            ])
    }

    /// What the old file held, to set beside what came over.
    @Test func theReportSaysWhatTheOldAppHeld() {
        let report = Self.report(read: ["programs": 3, "sessions": 1, "set_logs": 1_240, "run_logs": 26])

        #expect(report.read == "The old app held 3 programs · 1 session · 1,240 sets")
    }

    @Test func broughtOverSaysEachCountThatIsNotNoneInOneAndMany() {
        let report = Self.report(
            written: CarryOver.Counts(
                runs: 1,
                ratings: 40,
                protocols: 12,
                notes: 1,
                answers: 2,
                exercises: 3,
                links: 1,
                addedToWorkouts: 4,
                healthDays: 280),
            daysThatDisagree: 1,
            capped: 2)

        #expect(
            report.broughtOver == [
                "1 program",
                "40 RPEs",
                "12 warm-ups and protocols ticked",
                "1 note",
                "2 progressions accepted",
                "3 exercises APEX did not have, now in your library",
                "4 exercises added mid-workout",
                "1 resource link",
                "280 days of health data",
                "2 workouts longer than two hours, ended at two hours",
                "1 workout falls on another day in this time zone",
            ])
        #expect(Self.report().broughtOver.isEmpty)
    }

    /// Most first; a reason that names its row once, with no count; the two that are only the shadow of another
    /// (what a left-out session held, old library rows no workout needs) are not said.
    @Test func leftOutIsMostFirstAndLeavesOutTheTwoThatOnlyEchoAnother() throws {
        let report = Self.report(leftOut: [
            .notDone: 30,
            .noDistance: 2,
            .withWhatHeldIt: 90,
            .libraryNotNeeded: 40,
            .neverStarted(name: "Never Run"): 1,
            .programNotHere(try Self.run("Functional Athlete — v2", "2026-03-09", "2026-03-20", sessions: 6)): 1,
        ])

        #expect(
            report.leftOut == [
                "30 sets and protocols not done",
                "2 runs with no distance",
                "Functional Athlete — v2, Mar 9 – Mar 20, 2026, 6 sessions: a program APEX does not have",
                "Never Run, never started",
            ])
    }

    @Test func aLeftOutRunAcrossTwoYearsOrOfOneDaySaysItsDays() throws {
        let report = Self.report(leftOut: [
            .programNotHere(try Self.run("Old A", "2025-12-29", "2026-01-30", sessions: 1)): 1,
            .programNotHere(try Self.run("Old B", "2025-12-29", "2025-12-29", sessions: 0)): 1,
        ])

        #expect(
            report.leftOut == [
                "Old A, Dec 29, 2025 – Jan 30, 2026, 1 session: a program APEX does not have",
                "Old B, Dec 29, 2025, 0 sessions: a program APEX does not have",
            ])
    }

    /// Every reason the import counts has words of its own.
    @Test func everyReasonIsSaidInPlainWords() {
        let reasons: [CarryOverReport.LeftOut] = [
            .sample, .sessionNotInProgram, .noStart, .neverDone, .doneTwice, .notDone, .setNumberTwice,
            .ratingOutside, .outsideTable, .repeated, .blank, .protocolNotInSession, .maxNotHere, .workedOut,
            .noHome("weekly_checkins"), .noHome("old_things"), .fieldNoHome("run_logs.session_id"), .blankResource,
            .noDistance, .painOutside, .noNumbers, .otherSource, .notADay, .alreadySaved,
        ]

        let lines = Self.report(leftOut: Dictionary(uniqueKeysWithValues: reasons.map { ($0, 2) })).leftOut

        #expect(lines.count == reasons.count)
        #expect(Set(lines).count == reasons.count)
        #expect(lines.allSatisfy { $0.hasPrefix("2 ") && !$0.contains("_") })
    }

    /// One of a reason reads as one: "1 run with no distance", never "1 runs".
    @Test func oneOfAReasonIsSaidAsOne() {
        let reasons: [CarryOverReport.LeftOut] = [
            .sample, .sessionNotInProgram, .noStart, .neverDone, .doneTwice, .notDone, .setNumberTwice,
            .ratingOutside, .outsideTable, .repeated, .blank, .protocolNotInSession, .maxNotHere, .workedOut,
            .noHome("weekly_checkins"), .noHome("old_things"), .fieldNoHome("run_logs.session_id"),
            .fieldNoHome("runs.shoe"), .blankResource, .noDistance, .painOutside, .noNumbers, .otherSource, .notADay,
            .alreadySaved,
        ]

        for reason in reasons {
            let one = Self.report(leftOut: [reason: 1]).leftOut
            let many = Self.report(leftOut: [reason: 2]).leftOut

            #expect(one.count == 1 && many.count == 1, "\(reason)")
            #expect(one.first?.hasPrefix("1 ") == true, "\(reason)")
            #expect(one.first?.dropFirst(2) != many.first?.dropFirst(2), "\(reason) reads the same for one")
            #expect(one.allSatisfy { !$0.contains("_") && !$0.contains(".") || $0.contains("est. 1RM") }, "\(reason)")
        }
        #expect(Self.report(leftOut: [.noDistance: 1]).leftOut == ["1 run with no distance"])
        #expect(
            Self.report(leftOut: [.noHome("weekly_checkins"): 1]).leftOut == ["1 weekly check-in (no place for it yet)"]
        )
        #expect(
            Self.report(leftOut: [.alreadySaved: 3]).leftOut
                == ["3 days of health data WHOOP had already saved (WHOOP's numbers kept)"])
        #expect(Self.report(leftOut: [.notDone: 1_240]).leftOut == ["1,240 sets and protocols not done"])
    }
}
