import Foundation

/// A main lift's est. 1RM over a range, in the app's terms: what Exercise detail's graph draws (APEX README, "Est.
/// 1RM graph" and "Program blocks on the est. 1RM graph"). The chart views read it; no renderer's type appears here.
nonisolated struct TrendSeries: Sendable {
    struct Session: Sendable, Identifiable {
        let id: Int
        let date: Date
        let value: Double
        let topWeight: Int
        let topReps: Int
    }

    struct Block: Sendable, Identifiable {
        let id: Int
        let program: String
        let name: String
        let start: Date
        let end: Date
        let isDeload: Bool
    }

    /// One corner of the best-so-far staircase.
    struct Step: Sendable, Identifiable {
        let id: Int
        let date: Date
        let value: Double
    }

    /// What a press on the graph picked: a session, and whether it snapped there to a PR.
    struct Pick: Equatable, Sendable {
        let index: Int
        let snapped: Bool
    }

    let sessions: [Session]
    let blocks: [Block]
    let start: Date
    let end: Date
    /// The est. 1RM line: each session's value, smoothed with its neighbours (¼ · ½ · ¼).
    let smoothed: [Double]
    /// The best so far at each session.
    let best: [Double]
    /// The sessions that set a new best.
    let records: [Int]
    /// The three labelled lines: foot, middle, top. Round to 10 lb, the middle a round number too.
    let gridlines: [Double]
    /// The middle of every other month in the range: where the months' labels go, each centred in its month as in
    /// the mock.
    let monthTicks: [Date]

    init(sessions: [Session], blocks: [Block], start: Date, end: Date, calendar: Calendar = .current) {
        self.sessions = sessions
        self.blocks = blocks
        self.start = start
        self.end = end
        let values = sessions.map(\.value)
        smoothed = values.indices.map { index in
            let before = values[max(index - 1, 0)]
            let after = values[min(index + 1, values.count - 1)]
            return (before + 2 * values[index] + after) / 4
        }
        var best: [Double] = []
        var records: [Int] = []
        for (index, value) in values.enumerated() {
            let previous = best.last ?? -.infinity
            if value > previous { records.append(index) }
            best.append(max(previous, value))
        }
        self.best = best
        self.records = records
        let low = ((values.min() ?? 0) / 10).rounded(.down) * 10 - 10
        var high = ((values.max() ?? 0) / 10).rounded(.up) * 10 + 10
        if Int((high - low) / 10).isMultiple(of: 2) == false { high += 10 }
        gridlines = [low, (low + high) / 2, high]
        let firstMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: start)) ?? start
        monthTicks = stride(from: 0, through: 12, by: 2)
            .compactMap { calendar.date(byAdding: .month, value: $0, to: firstMonth) }
            .compactMap { calendar.date(byAdding: .hour, value: 15 * 24 - 12, to: $0) }
            .filter { $0 >= start && $0 < end }
    }

    var domain: ClosedRange<Double> { gridlines[0]...gridlines[2] }

    /// The staircase's corners: each session's best, held to the end of the range.
    var steps: [Step] {
        let corners = sessions.indices.map { Step(id: $0, date: sessions[$0].date, value: best[$0]) }
        return corners + [Step(id: sessions.count, date: end, value: best.last ?? 0)]
    }

    /// The best before a session: what a PR beat.
    func previousBest(before index: Int) -> Double? { index > 0 ? best[index - 1] : nil }

    func block(containing date: Date) -> Block? { blocks.first { $0.start <= date && date < $0.end } }

    /// The session a finger at `finger` picks: a PR whose dot is within `snapDistance`, otherwise the nearest session.
    /// `position` places a date on the same axis as the finger, whichever renderer drew it.
    func pick(atX finger: CGFloat, snapDistance: CGFloat, position: (Date) -> CGFloat) -> Pick? {
        func distance(_ index: Int) -> CGFloat { abs(position(sessions[index].date) - finger) }
        if let record = records.min(by: { distance($0) < distance($1) }), distance(record) <= snapDistance {
            return Pick(index: record, snapped: true)
        }
        return sessions.indices.min(by: { distance($0) < distance($1) }).map { Pick(index: $0, snapped: false) }
    }
}
