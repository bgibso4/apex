import ScreenModels
import TestSupport
import Testing
import Training

/// The Weeks list of a program with a run: the overview demo's Pillars on Thursday 2026-08-20. The same list with
/// no run is the preview's (`ProgramPreviewModelTests`).
struct WeeksBlockTests {
    @Test func aWeekSaysHowManyOfItsSessionsAreDoneThatItIsThisWeekOrTheDayItOpens() throws {
        let blocks = WeeksBlock.all(of: try .sample("pillars"), progress: try .pillars())

        #expect(blocks.map(\.name) == ["Hypertrophy", "Strength", "Peak"])
        #expect(blocks.map(\.note) == ["Weeks 1–5", "Weeks 6–9", "Weeks 10–11"])
        let weeks = blocks.flatMap(\.weeks)
        #expect(
            weeks.map(\.note) == [
                "0 of 5", "0 of 5", "This week", "Aug 24", "Aug 31", "Sep 7", "Sep 14", "Sep 21", "Sep 28", "Oct 5",
                "Oct 12",
            ])
        #expect(weeks.map(\.fill) == [.done, .done, .current] + Array(repeating: .upcoming, count: 8))
    }

    /// A week behind says how many of its sessions a finished workout did, and has the check once all of them are
    /// (the overview demo's "5 of 5" and moss check). One with any missed has no check, and nor has one with none
    /// done (Ben, 2026-12-01: the check is "for all the ones that we actually completed"). A week behind is done by
    /// its workouts, not by the calendar; the week the run is in still says "This week".
    @Test func aWeekBehindSaysWhatWasDoneAndIsCheckedOnlyWhenAllWas() throws {
        let done =
            (0..<5).map { (week: 1, index: $0) } + [(week: 2, index: 0), (week: 2, index: 3)]
            + [(week: 3, index: 0), (week: 3, index: 1)]
        let weeks = WeeksBlock.all(of: try .sample("pillars"), progress: try .pillars(done: done)).flatMap(\.weeks)

        #expect(weeks.prefix(4).map(\.note) == ["5 of 5", "2 of 5", "This week", "Aug 24"])
        #expect(weeks.map(\.isDone) == [true] + Array(repeating: false, count: 10))
    }

    /// Past its last week every week is behind: each says its count, and the block rows none, no block being the
    /// one the run is in.
    @Test func aFinishedRunCountsEveryWeek() throws {
        let done = (1...11).flatMap { week in (0..<5).map { (week: week, index: $0) } }.filter {
            $0.week != 11 || $0.index != 4
        }
        let weeks = WeeksBlock.all(of: try .sample("pillars"), progress: try .pillars(on: "2026-11-01", done: done))
            .flatMap(\.weeks)

        #expect(weeks.map(\.note) == Array(repeating: "5 of 5", count: 10) + ["4 of 5"])
        #expect(weeks.map(\.isDone) == Array(repeating: true, count: 10) + [false])
    }

    /// A week ahead keeps its date and no check, even with a session done ahead of its day.
    @Test func aWeekAheadKeepsItsDateWhateverIsDone() throws {
        let weeks = WeeksBlock.all(of: try .sample("pillars"), progress: try .pillars(done: [(week: 4, index: 0)]))
            .flatMap(\.weeks)

        #expect(weeks[3].note == "Aug 24")
        #expect(!weeks[3].isDone)
        #expect(weeks[3].sessions.first?.workout != nil)
    }

    /// In a run a deload week is tagged as in the preview: the tag says what kind of week, the note when it opens
    /// (Ben, 2026-12-01: "like we have in the exercise detail within progression tab").
    @Test func aDeloadWeekIsTaggedInARunToo() throws {
        let program = try Program.sample("pillars")
        let weeks = WeeksBlock.all(of: program, progress: try .pillars()).flatMap(\.weeks)
        let deloads = program.blocks.flatMap(\.weeks).enumerated().filter(\.element.isDeload).map { $0.offset + 1 }

        #expect(!deloads.isEmpty)
        #expect(weeks.filter(\.isDeload).map(\.number) == deloads)
    }

    @Test func aWeeksSessionsHaveTheirDatesAndTodayIsSaid() throws {
        let weeks = WeeksBlock.all(of: try .sample("pillars"), progress: try .pillars()).flatMap(\.weeks)

        let third = weeks[2].sessions
        #expect(third.map(\.day) == ["Mon 17", "Tue 18", "Thu 20", "Fri 21", "Sat 22"])
        #expect(third.map(\.name).first == "Lower Strength · Squat")
        #expect(third.map(\.note) == [nil, nil, "Today", nil, nil])
        #expect(third.map(\.isPast) == [true, true, false, false, false])

        // A week that crosses into the next month.
        #expect(weeks[4].sessions.map(\.day) == ["Mon 31", "Tue 1", "Thu 3", "Fri 4", "Sat 5"])
        #expect(weeks[0].sessions.map(\.isPast) == Array(repeating: true, count: 5))
        #expect(weeks[3].sessions.allSatisfy { !$0.isPast && $0.note == nil })
    }

    /// A rest day is nobody's "Today".
    @Test func onARestDayNoSessionIsToday() throws {
        let weeks = WeeksBlock.all(of: try .sample("pillars"), progress: try .pillars(on: "2026-08-19"))

        #expect(weeks.flatMap(\.weeks).flatMap(\.sessions).allSatisfy { $0.note == nil })
    }

    @Test func withNoRunAWeekShowsNoProgressAndItsSessionsNoDates() throws {
        let week = try #require(WeeksBlock.all(of: try .sample("pillars")).first?.weeks.first)

        #expect(week.fill == .plain)
        #expect(week.note == "5 sessions")
        #expect(week.sessions.map(\.day) == ["Mon", "Tue", "Thu", "Fri", "Sat"])
        #expect(week.sessions.allSatisfy { $0.note == nil && !$0.isPast })
    }
}
