import Core
import ScreenModels
import TestSupport
import Testing
import Training

/// The Program summary's Recovery card (design/export/app/summary.dc.html; summary-decisions, "Recovery chart" and
/// "Recovery reference", 10a locked; plan 2026-12-02-program-summary, 15c): the run's averages on top, then a row
/// per block.
struct RunRecoveryTests {
    /// Two blocks of three days: recovery 80, 70, 60 then 50, 40, nothing; sleep and strain the same each day.
    private let blocks: [(name: String, days: ClosedRange<Day>)]

    init() throws {
        func day(_ iso: String) throws -> Day { try #require(Day(iso: iso)) }
        blocks = [
            ("Hypertrophy", try day("2026-08-03")...day("2026-08-05")),
            ("Strength", try day("2026-08-06")...day("2026-08-08")),
        ]
    }

    /// Each block's averages over its own days, and the run's over every day it has a number for (not the mean of
    /// the blocks'): a day the source has nothing for counts in neither.
    @Test func averagesEachBlockAndTheRunOverTheDaysWithANumber() throws {
        let source = Scripted(days: [
            "2026-08-03": .init(recovery: 80, sleep: 90, strain: 10.0),
            "2026-08-04": .init(recovery: 70, sleep: 80, strain: 11.0),
            "2026-08-05": .init(recovery: 60, sleep: 70, strain: 12.0),
            "2026-08-06": .init(recovery: 50, sleep: 60, strain: 13.0),
            "2026-08-07": .init(recovery: 40, sleep: 50, strain: 14.5),
        ])

        let recovery = try #require(try RunRecovery(blocks: blocks, source: source))

        #expect(recovery.recovery == "60%")
        #expect(recovery.sleep == "70%")
        #expect(recovery.strain == "12.1")
        #expect(
            recovery.blocks == [
                RunRecovery.Block(name: "Hypertrophy", recovery: 70, sleep: 80, strain: "11.0"),
                RunRecovery.Block(name: "Strength", recovery: 45, sleep: 55, strain: "13.8"),
            ])
    }

    /// A percent the source gives outside 0 to 100 is drawn at its end, as Home's card draws it; a metric a block
    /// has no day of has no bar, and a block with nothing at all has no row.
    @Test func clampsPercentsAndLeavesOutWhatHasNoNumber() throws {
        let source = Scripted(days: [
            "2026-08-03": .init(recovery: 120, sleep: nil, strain: nil),
            "2026-08-04": .init(recovery: -10, sleep: nil, strain: nil),
        ])

        let recovery = try #require(try RunRecovery(blocks: blocks, source: source))

        #expect(recovery.recovery == "50%")
        #expect(recovery.sleep == "—")
        #expect(recovery.strain == "—")
        #expect(recovery.blocks == [RunRecovery.Block(name: "Hypertrophy", recovery: 50, sleep: nil, strain: nil)])
    }

    /// A source with nothing for any day of the run gives no card.
    @Test func nothingFromTheSourceIsNoCard() throws {
        #expect(try RunRecovery(blocks: blocks, source: Scripted(days: [:])) == nil)
    }

    /// A read that fails is thrown, for the summary to log and leave the card out (AGENTS.md, "Data": the Recovery
    /// card's exception).
    @Test func aFailedReadThrows() {
        #expect(throws: Unreadable.self) { try RunRecovery(blocks: blocks, source: Failing()) }
    }

    private struct Unreadable: Error {}

    private struct Failing: RecoverySource {
        let name = "Failing"
        func recovery(on day: Day, days: Int) throws -> RecoveryReport? { throw Unreadable() }
    }

    /// A day's recovery, sleep and strain as the test states them; nothing on any other day.
    private struct Scripted: RecoverySource {
        let days: [String: DayNumbers]
        let name = "Scripted"

        func recovery(on day: Day, days count: Int) -> RecoveryReport? {
            guard let numbers = days[day.iso] else { return nil }
            return RecoveryReport(
                days: [.init(day: day, percent: numbers.recovery)],
                thirtyDayAverage: nil,
                sleep: numbers.sleep,
                strain: numbers.strain
            )
        }
    }
}

/// A day's recovery, sleep and strain, as `RunRecoveryTests` states them.
private struct DayNumbers {
    let recovery: Int?
    let sleep: Int?
    let strain: Double?
}
