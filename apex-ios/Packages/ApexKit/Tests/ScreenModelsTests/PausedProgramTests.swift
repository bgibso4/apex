import Core
import ScreenModels
import Store
import TestSupport
import Testing
import Training

/// What a program's screens say while its run is paused, and once it has been resumed: the overview demo's Pillars,
/// eleven weeks from Monday 2026-08-03, paused on Thursday 2026-08-20 (`design/export/app/program.dc.html`, ••• ›
/// Pause program). Nothing past the pause has a day until he resumes.
struct PausedProgramTests {
    private static let paused = [("2026-08-20", nil as String?)]
    private static let resumed = [("2026-08-20", "2026-08-25" as String?)]

    @Test func thisWeekKeepsTheDaysBehindThePauseAndUndatesTheRest() throws {
        let weeks = WeeksBlock.all(of: try .sample("pillars"), progress: try .pillars(pauses: Self.paused))

        let third = weeks.flatMap(\.weeks)[2].sessions
        #expect(third.map(\.day) == ["Mon 17", "Tue 18", "—", "—", "—"])
        #expect(third.map(\.name).dropFirst(2).first == "Upper Strength · Heavy Pull")
        #expect(third.map(\.isPast) == [true, true, false, false, false])
        // Nothing is due while paused: no session is today's.
        #expect(third.allSatisfy { $0.note == nil })
    }

    /// A check means a finished workout did the session, which a pause does not undo: a session done ahead of its
    /// day and then left undated by the pause keeps its check and opens its workout, and is never "Today".
    @Test func aDoneSessionThePauseUndatesKeepsItsCheck() throws {
        let progress = try RunProgress.pillars(pauses: Self.paused, done: [(week: 3, index: 3)])
        let third = WeeksBlock.all(of: try .sample("pillars"), progress: progress).flatMap(\.weeks)[2].sessions

        #expect(third.map(\.day) == ["Mon 17", "Tue 18", "—", "—", "—"])
        #expect(third.map { $0.workout != nil } == [false, false, false, true, false])
        #expect(third.allSatisfy { $0.note == nil })
        // This week still says it will be dated, not its count.
        let content = ProgramContentModel(
            program: try .sample("pillars"), storage: try Store(.inMemory), progress: progress)
        #expect(content.thisWeekNote == "Dated when you resume")
    }

    @Test func aWeekAheadHasNoDayToOpenOn() throws {
        let weeks = WeeksBlock.all(of: try .sample("pillars"), progress: try .pillars(pauses: Self.paused))
            .flatMap(\.weeks)

        #expect(weeks.map(\.note) == ["0 of 5", "0 of 5", "This week"] + Array(repeating: "—", count: 8))
        #expect(weeks.map(\.fill) == [.done, .done, .current] + Array(repeating: .upcoming, count: 8))
        #expect(weeks[3].sessions.map(\.day) == Array(repeating: "—", count: 5))
        #expect(weeks[0].sessions.map(\.day) == ["Mon 3", "Tue 4", "Thu 6", "Fri 7", "Sat 8"])
    }

    /// The mock's top card: the week he paused in, its bar grey, and no last day.
    @Test func theTopCardGreysTheWeekAndHasNoLastDay() throws {
        let card = OverviewCard(try .pillars(pauses: Self.paused))

        #expect(card.headline == "Week 3")
        #expect(card.note == "of 11 · Hypertrophy")
        #expect(
            card.bars.flatMap(\.bars).map(\.fill) == [.done, .done, .paused] + Array(repeating: .upcoming, count: 8))
        #expect(card.stats == [Stat(value: "Aug 3", label: "Started"), Stat(value: "—", label: "Ends")])
    }

    @Test func aBlockAheadHasNoDayToStartOn() throws {
        let progress = try RunProgress.pillars(pauses: Self.paused)

        #expect((0...2).map(progress.line(ofBlock:)) == ["Week 3 of 5", nil, nil])
        #expect(progress.days(ofBlock: 0) == nil)
        #expect(progress.days(ofBlock: 1) == nil)
    }

    @Test func aBlocksSheetLeavesOutTheDatesItDoesNotHave() throws {
        let pillars = try Program.sample("pillars")
        let progress = try RunProgress.pillars(pauses: Self.paused)

        let strength = try #require(BlockPlan(ofBlock: 1, in: pillars, progress: progress))
        #expect(strength.note == nil)
        #expect(strength.rows.first == Stat(value: "6–9", label: "Weeks"))
        let hypertrophy = try #require(BlockPlan(ofBlock: 0, in: pillars, progress: progress))
        #expect(hypertrophy.note == "Week 3 of 5")
        #expect(hypertrophy.rows.first == Stat(value: "1–5", label: "Weeks"))
    }

    /// A block behind the pause ended on a day that is known.
    @Test func aBlockBehindThePauseKeepsItsDates() throws {
        let progress = try RunProgress.pillars(on: "2026-09-20", pauses: [("2026-09-10", nil)])

        #expect((0...2).map(progress.line(ofBlock:)) == ["Ended Sep 6", "Week 1 of 4", nil])
        #expect(progress.days(ofBlock: 0)?.upperBound.iso == "2026-09-06")
    }

    /// Review focus: the day changes while he is paused. Nothing progresses, so nothing on the screen moves.
    @Test(arguments: ["2026-08-21", "2026-09-29", "2027-03-01"])
    func aLaterDayChangesNothingWhilePaused(iso: String) throws {
        let pillars = try Program.sample("pillars")
        let then = try RunProgress.pillars(pauses: Self.paused)
        let later = try RunProgress.pillars(on: iso, pauses: Self.paused)

        #expect(later.week == 3)
        #expect(OverviewCard(later) == OverviewCard(then))
        #expect(WeeksBlock.all(of: pillars, progress: later) == WeeksBlock.all(of: pillars, progress: then))
        #expect(PausedCard(later) == PausedCard(then))
    }

    @Test func thePausedCardSaysSinceWhenAndWhatComesNext() throws {
        let card = try #require(PausedCard(try .pillars(pauses: Self.paused)))

        #expect(card.eyebrow == "Paused")
        #expect(card.title == "Since Thu, Aug 20")
        #expect(card.line == "Next: Upper Strength · Heavy Pull")
        #expect(card.resume == "Resume program")
    }

    @Test func aRunThatIsNotPausedHasNoPausedCard() throws {
        #expect(PausedCard(try .pillars()) == nil)
        #expect(PausedCard(try .pillars(on: "2026-08-25", pauses: Self.resumed)) == nil)
    }

    /// Paused past the run's last session there is nothing to pick up at, and the run's last day is known.
    @Test func pausedWithNoSessionLeftTheCardNamesNone() throws {
        let progress = try RunProgress.pillars(on: "2026-10-18", pauses: [("2026-10-18", nil)])

        let card = try #require(PausedCard(progress))
        #expect(card.title == "Since Sun, Oct 18")
        #expect(card.line == nil)
        #expect(OverviewCard(progress).stats.last == Stat(value: "Oct 18", label: "Ends"))
    }

    /// Review focus: back on Tuesday August 25. Thursday's session is on the next Thursday, and everything after
    /// it a week later than planned.
    @Test func onceResumedTheRestOfTheRunIsAWeekLater() throws {
        let pillars = try Program.sample("pillars")
        let progress = try RunProgress.pillars(on: "2026-08-25", pauses: Self.resumed)

        let weeks = WeeksBlock.all(of: pillars, progress: progress).flatMap(\.weeks)
        #expect(progress.week == 3)
        #expect(weeks[2].sessions.map(\.day) == ["Mon 17", "Tue 18", "Thu 27", "Fri 28", "Sat 29"])
        #expect(weeks[2].sessions.map(\.isPast) == [true, true, false, false, false])
        #expect(weeks.map(\.note).prefix(5) == ["0 of 5", "0 of 5", "This week", "Aug 31", "Sep 7"])
        #expect(OverviewCard(progress).stats.last == Stat(value: "Oct 25", label: "Ends"))
        #expect(
            OverviewCard(progress).bars.flatMap(\.bars).map(\.fill)
                == [.done, .done, .current] + Array(repeating: .upcoming, count: 8))
        #expect((0...2).map(progress.line(ofBlock:)) == ["Week 3 of 5", "Starts Sep 14", "Starts Oct 12"])
        let strength = try #require(BlockPlan(ofBlock: 1, in: pillars, progress: progress))
        #expect(strength.rows.first == Stat(value: "6–9 · Sep 14 – Oct 11", label: "Weeks"))
    }

    /// The free days before the session he left off are still the week he paused in, and its day says Today when
    /// it comes.
    @Test func theSessionHeLeftOffIsTodayOnItsNewDay() throws {
        let progress = try RunProgress.pillars(on: "2026-08-27", pauses: Self.resumed)

        let third = WeeksBlock.all(of: try .sample("pillars"), progress: progress).flatMap(\.weeks)[2].sessions
        #expect(progress.week == 3)
        #expect(third.map(\.note) == [nil, nil, "Today", nil, nil])
    }
}
