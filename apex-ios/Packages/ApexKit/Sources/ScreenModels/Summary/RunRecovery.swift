import Core
import Training

/// The Program summary's Recovery card (summary-decisions, "Recovery chart" and "Recovery reference", 10a locked):
/// the run's averages of recovery, sleep and strain, then a row per block with its recovery and sleep on 0 to 100 and
/// its strain as a number. Read day by day from Home's `RecoverySource`, so whatever source is plugged in behind it
/// answers here too.
public nonisolated struct RunRecovery: Equatable, Sendable {
    /// A block's row: its averages over its days, nil for a metric it has no day of.
    public struct Block: Equatable, Sendable, Identifiable {
        public let name: String
        /// 0 to 100: its bar's share of the scale.
        public let recovery: Int?
        public let sleep: Int?
        /// "10.8", at the row's end.
        public let strain: String?

        public var id: String { name }

        package init(name: String, recovery: Int?, sleep: Int?, strain: String?) {
            self.name = name
            self.recovery = recovery
            self.sleep = sleep
            self.strain = strain
        }
    }

    /// "71%", "82%", "11.4": the run's averages over every day it has a number for, "—" with none.
    public let recovery: String
    public let sleep: String
    public let strain: String
    /// The blocks with any number, in the program's order.
    public let blocks: [Block]

    /// The run's recovery over `blocks`, each block's days as the run dated them and cut at its last day, read from
    /// `source`. Nil when the source has nothing for any of them: the card has no form without a number. Throws
    /// when a day cannot be read.
    package init?(blocks: [(name: String, days: ClosedRange<Day>)], source: any RecoverySource) throws {
        var all = Days()
        var rows: [Block] = []
        for block in blocks {
            var days = Days()
            var day = block.days.lowerBound
            while day <= block.days.upperBound {
                if let report = try source.recovery(on: day, days: 1) { days.add(report, on: day) }
                day = day.adding(days: 1)
            }
            all.add(days)
            if !days.isEmpty {
                rows.append(
                    Block(
                        name: block.name,
                        recovery: Days.mean(days.recovery),
                        sleep: Days.mean(days.sleep),
                        strain: Days.mean(days.strain).map(RecoveryReport.shown(strain:))
                    ))
            }
        }
        guard !all.isEmpty else { return nil }
        recovery = Days.mean(all.recovery).map(RecoveryReport.shown(percent:)) ?? RunProgress.undated
        sleep = Days.mean(all.sleep).map(RecoveryReport.shown(percent:)) ?? RunProgress.undated
        strain = Days.mean(all.strain).map(RecoveryReport.shown(strain:)) ?? RunProgress.undated
        self.blocks = rows
    }

    /// The numbers of some days, each metric of the days that have it.
    private struct Days {
        var recovery: [Int] = []
        var sleep: [Int] = []
        var strain: [Double] = []

        var isEmpty: Bool { recovery.isEmpty && sleep.isEmpty && strain.isEmpty }

        mutating func add(_ report: RecoveryReport, on day: Day) {
            if let score = report.days.last(where: { $0.day == day })?.percent {
                recovery.append(RecoveryReport.held(score))
            }
            if let value = report.sleep { sleep.append(RecoveryReport.held(value)) }
            if let value = report.strain { strain.append(value) }
        }

        mutating func add(_ other: Self) {
            recovery += other.recovery
            sleep += other.sleep
            strain += other.strain
        }

        static func mean(_ values: [Int]) -> Int? {
            values.isEmpty ? nil : Int((Double(values.reduce(0, +)) / Double(values.count)).rounded())
        }

        static func mean(_ values: [Double]) -> Double? {
            values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
        }
    }
}
