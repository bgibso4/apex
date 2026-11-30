/// A block's row under Blocks, in Progression: its name over one line.
/// Design: APEX README, Program overview ("Then Blocks: the current block's progress …, the others' start dates")
/// and Program preview ("Blocks rows (their weeks only)").
public nonisolated struct BlockRow: Equatable, Identifiable, Sendable {
    /// The block's place in the program, from 0.
    public let id: Int
    public let name: String
    /// "Weeks 1–4" for a program with no run. In a run, where the block stands: "Week 3 of 5", "Starts Sep 7"; and
    /// its weeks again, as with no run, while a pause leaves its days undated.
    public let line: String
    /// The block the run is in: its line is drawn in the accent.
    public let isCurrent: Bool

    static func all(of blocks: [WeeksBlock], progress: RunProgress?) -> [Self] {
        blocks.map { block in
            Self(
                id: block.id,
                name: block.name,
                line: progress.flatMap { $0.line(ofBlock: block.id) } ?? block.note,
                isCurrent: progress?.block == block.id
            )
        }
    }
}
