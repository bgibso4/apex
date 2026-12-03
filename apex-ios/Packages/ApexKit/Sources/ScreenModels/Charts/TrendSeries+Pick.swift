import Core

/// Pressing the graph (exercise-detail-notes, "Main-lift graph"): PR dots closer than `mergeDistance` merge, a drag
/// snaps to a PR within `snapDistance`, else it picks the nearest session. Widths and places are in points.
extension TrendSeries {
    /// The one tap of any chart, as a drag snaps to a PR: "subtle", its strength to settle on a device (the notes).
    public static let snapTap = HapticTap.selection

    /// A drag taps as it snaps to a PR, or to another group of them: never while it stays, between sessions, or
    /// letting go.
    public static func snaps(from old: TrendPick?, to new: TrendPick?) -> Bool {
        guard case .records = new else { return false }
        return new != old
    }

    /// PR dots closer than this merge into one (the notes: 7pt).
    static let mergeDistance = 7.0
    /// A drag this close to a PR dot snaps to it (the mocks' 6pt, "still to settle on device").
    static let snapDistance = 6.0

    /// The PRs, the oldest first, those whose dots fall closer than `mergeDistance` to the one before in one group.
    /// A group's dot is drawn at its last PR.
    public func recordGroups(width: Double) -> [[Int]] {
        var groups: [[Int]] = []
        for index in sessions.indices where sessions[index].isRecord {
            if let previous = groups.last?.last,
                (sessions[index].along - sessions[previous].along) * width < Self.mergeDistance
            {
                groups[groups.count - 1].append(index)
            } else {
                groups.append([index])
            }
        }
        return groups
    }

    /// What a finger at `finger` across a plot `width` wide picks: the nearest PR dot within `snapDistance`, else the
    /// nearest session. Nil with no session.
    public func pick(at finger: Double, width: Double) -> TrendPick? {
        let finger = min(max(finger, 0), width)
        func distance(_ index: Int) -> Double { abs(sessions[index].along * width - finger) }
        let groups = recordGroups(width: width).filter { distance($0[$0.count - 1]) <= Self.snapDistance }
        if let group = groups.min(by: { distance($0[$0.count - 1]) < distance($1[$1.count - 1]) }) {
            return .records(group)
        }
        return sessions.indices.min { distance($0) < distance($1) }.map(TrendPick.session)
    }

    /// The session a pick marks with its rule and dot: a group's last.
    public func marked(by pick: TrendPick) -> Int {
        switch pick {
        case .session(let index): index
        case .records(let group): group[group.count - 1]
        }
    }

    /// The strip's segment a pick lights, and the column over the plot: its marked session's.
    public func segment(of pick: TrendPick) -> Int? { strip.segment(on: sessions[marked(by: pick)].day) }

    public func readout(of pick: TrendPick) -> TrendReadout {
        let session = sessions[marked(by: pick)]
        func context(_ isRecord: Bool = false) -> String {
            [strip.readout(on: session.day), session.topSet.map { "Top set \($0)" }, isRecord ? "PR" : nil]
                .compactMap(\.self).joined(separator: " · ")
        }
        switch pick {
        case .session:
            return TrendReadout(
                label: session.day.weekdayMonthAndDay,
                value: pounds(session.estimatedMax),
                cornerLabel: "Best then",
                corner: pounds(session.best),
                context: context(session.isRecord))
        case .records(let group) where group.count == 1:
            let before = group[0] > 0 ? sessions[group[0] - 1].best : bestBefore
            return TrendReadout(
                label: "PR · \(session.day.weekdayMonthAndDay)",
                value: pounds(session.estimatedMax),
                cornerLabel: "Previous best",
                corner: before.map(pounds) ?? "",
                context: context())
        case .records(let group):
            return TrendReadout(
                label: "\(group.count) PRs · \(sessions[group[0]].day.monthAndDay) – \(session.day.monthAndDay)",
                value: pounds(session.estimatedMax),
                cornerLabel: "From",
                corner: group.map { pounds(sessions[$0].estimatedMax) }.joined(separator: " → "),
                context: context())
        }
    }

    /// "340", "154": to the whole pound or kilogram.
    private func pounds(_ value: Double) -> String { measures.wholeWeight(value) }
}
