import ScreenModels
import TestSupport
import Testing
import Training

/// The Weeks list of a program with a run: the overview demo's Pillars on Thursday 2026-08-20. The same list with
/// no run is the preview's (`ProgramPreviewModelTests`).
struct WeeksBlockTests {
    @Test func aWeekSaysThatItIsThisWeekOrTheDayItOpens() throws {
        let blocks = WeeksBlock.all(of: try .sample("pillars"), progress: try .pillars())

        #expect(blocks.map(\.name) == ["Hypertrophy", "Strength", "Peak"])
        #expect(blocks.map(\.note) == ["Weeks 1–5", "Weeks 6–9", "Weeks 10–11"])
        let weeks = blocks.flatMap(\.weeks)
        #expect(
            weeks.map(\.note) == [
                "Aug 3", "Aug 10", "This week", "Aug 24", "Aug 31", "Sep 7", "Sep 14", "Sep 21", "Sep 28", "Oct 5",
                "Oct 12",
            ])
        #expect(weeks.map(\.fill) == [.done, .done, .current] + Array(repeating: .upcoming, count: 8))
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
