import Core
import Training

/// How much stronger a page says a lift is (progress-decisions, Locked "Strength comparison"; plan
/// 2026-12-02-progress, rules 7 and 8).
nonisolated extension LiftSessions {
    /// The lift's est. 1RM on `period` against its baseline there, as a share of the baseline: 0.1 is 10% up. Nil
    /// with nothing on either side: nothing to compare is no change shown. `runs` is every run, the newest first.
    package func change(on chip: ProgressChip, over period: ProgressPeriod, runs: [ProgressRun]) -> Double? {
        let sides: (now: Double?, base: Double?)
        switch chip {
        case .sixMonths, .year:
            sides = (
                estimatedMax(in: period.days),
                Self.estimatedMax(of: sessions.filter { $0.day < period.days.lowerBound })
            )
        case .all:
            // The best three of the first four sessions (the demo's rule: Locked says "All: open").
            sides = (
                estimatedMax(in: period.days), sessions.count > 4 ? Self.estimatedMax(of: sessions.prefix(4)) : nil
            )
        case .program:
            sides = ofProgram(period, runs: runs)
        }
        guard let now = sides.now, let base = sides.base, base > 0 else { return nil }
        return (now - base) / base
    }

    private func ofProgram(_ period: ProgressPeriod, runs: [ProgressRun]) -> (now: Double?, base: Double?) {
        guard let run = period.run, let index = runs.firstIndex(of: run) else { return (nil, nil) }
        let earlier = runs[(index + 1)...]
        let progress = run.progress
        guard run.endedOn == nil, let block = progress.block, let days = progress.days(ofBlock: block),
            days.lowerBound <= progress.today
        else {
            // A run that is over: the whole of it against the whole run before it (turn 14).
            return (estimatedMax(in: period.days), earlier.first.flatMap { estimatedMax(in: $0.days) })
        }
        // The run the app is on: the block it is in so far, against the last block of the same name through the
        // same number of days into it, of this run or an earlier one; per lift, the last such block that trained
        // it. A block has no type in code, so its name stands for one.
        let name = progress.program.blocks[block].name
        let into = progress.today.days(since: days.lowerBound)
        let before =
            [(run, Array((0..<block).reversed()))]
            + earlier.map { ($0, Array($0.progress.program.blocks.indices.reversed())) }
        let base = before.lazy
            .flatMap { run, blocks in
                blocks.lazy.filter { run.progress.program.blocks[$0].name == name }
                    .compactMap { run.progress.days(ofBlock: $0) }
            }
            .compactMap { self.estimatedMax(in: $0.lowerBound...min($0.upperBound, $0.lowerBound.adding(days: into))) }
            .first
        return (estimatedMax(in: days.lowerBound...progress.today), base)
    }
}
