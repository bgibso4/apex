import Core
import Training

/// The strip under the est. 1RM graph: one segment per block in the period, each placed from 0 to 1 along it as the
/// graph's sessions are (exercise-detail-notes, "Program blocks on the graph"; APEX README, "Program blocks on the
/// est. 1RM graph"). A deload week is its own segment, nearly blank; past `programsPast` blocks the strip shows
/// programs instead, while a day's readout still names its program · block.
public nonisolated struct TrendStrip: Equatable, Sendable {
    /// A block type's grey. A block has no type in code, so its place in its program stands for one (the demo's
    /// Hypertrophy, Strength, Peak: lighter to brighter; NEEDS BEN).
    public enum Shade: Sendable {
        case deload, first, second, third
    }

    public struct Segment: Equatable, Sendable {
        /// From 0 at the period's first day to 1 past its last.
        public let start: Double
        public let end: Double
        /// What the strip writes when the whole word fits: the block's name, or the program's; nil for a deload.
        public let name: String?
        public let shade: Shade
        /// The first segment of a program: a wider gap before it.
        public let opensProgram: Bool
        /// "Pillars · Peak", "Pillars · Deload".
        public let readout: String
        let days: ClosedRange<Day>
    }

    public let segments: [Segment]
    /// Each block's own piece, whichever the strip draws: what a day's readout names.
    private let blocks: [Segment]

    /// The strip shows programs once more blocks than this are in the period, its deload weeks not counted (the README's "over 10 blocks").
    static let programsPast = 10

    package init(runs: [ProgressRun], over days: ClosedRange<Day>) {
        let length = Double(max(days.upperBound.days(since: days.lowerBound), 1))
        func along(_ day: Day) -> Double { min(max(Double(day.days(since: days.lowerBound)) / length, 0), 1) }
        var blocks: [Segment] = []
        var programs: [Segment] = []
        // `runs` is the newest first.
        for run in runs.reversed() {
            let pieces = Self.pieces(of: run).compactMap { piece -> Segment? in
                let first = max(piece.days.lowerBound, days.lowerBound)
                let last = min(piece.days.upperBound, days.upperBound)
                guard first <= last else { return nil }
                return Segment(
                    start: along(first),
                    end: along(last.adding(days: 1)),
                    name: piece.name,
                    shade: piece.shade,
                    opensProgram: false,
                    readout: piece.readout,
                    days: first...last)
            }
            guard let first = pieces.first, let last = pieces.last else { continue }
            blocks += pieces.enumerated().map { index, piece in
                Segment(
                    start: piece.start,
                    end: piece.end,
                    name: piece.name,
                    shade: piece.shade,
                    opensProgram: index == 0,
                    readout: piece.readout,
                    days: piece.days)
            }
            let name = run.progress.program.name
            programs.append(
                Segment(
                    start: first.start,
                    end: last.end,
                    name: name,
                    shade: .first,
                    opensProgram: true,
                    readout: name,
                    days: first.days.lowerBound...last.days.upperBound))
        }
        self.blocks = blocks
        segments = blocks.filter { $0.shade != .deload }.count > Self.programsPast ? programs : blocks
    }

    /// The segment drawn over `day`, by its place in `segments`. Nil for a day no run holds.
    public func segment(on day: Day) -> Int? { segments.firstIndex { $0.days.contains(day) } }

    /// "Pillars · Peak": the program and block of `day`. Nil for a day no run holds.
    public func readout(on day: Day) -> String? { blocks.first { $0.days.contains(day) }?.readout }

    /// A block's weeks, or its deload week, of a run.
    private struct Piece {
        let days: ClosedRange<Day>
        let name: String?
        let shade: Shade
        let readout: String
    }

    /// A run's blocks, each block's weeks joined, a deload week split off: whole, not yet cut to a period.
    private static func pieces(of run: ProgressRun) -> [Piece] {
        let program = run.progress.program
        var pieces: [Piece] = []
        var last: (block: Int, isDeload: Bool)?
        for (offset, week) in program.blocks.flatMap(\.weeks).enumerated() {
            let number = offset + 1
            guard let block = program.blockIndex(ofWeek: number),
                let first = run.progress.run.firstDay(ofWeek: number, of: program),
                let end = run.progress.run.lastDay(ofWeek: number, of: program),
                first <= run.lastDay
            else { continue }
            let days = first...min(end, run.lastDay)
            if let last, last.block == block, last.isDeload == week.isDeload, let piece = pieces.popLast() {
                pieces.append(
                    Piece(
                        days: piece.days.lowerBound...days.upperBound,
                        name: piece.name,
                        shade: piece.shade,
                        readout: piece.readout))
                continue
            }
            last = (block, week.isDeload)
            let name = program.blocks[block].name
            pieces.append(
                week.isDeload
                    ? Piece(days: days, name: nil, shade: .deload, readout: "\(program.name) · Deload")
                    : Piece(
                        days: days, name: name, shade: Self.shade(ofBlock: block), readout: "\(program.name) · \(name)")
            )
        }
        return pieces
    }

    private static func shade(ofBlock index: Int) -> Shade {
        switch index {
        case 0: .first
        case 1: .second
        default: .third
        }
    }
}
