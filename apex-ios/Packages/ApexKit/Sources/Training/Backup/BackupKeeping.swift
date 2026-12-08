import Foundation

/// Which copies go (Ben, 2026-12-07, "sounds good" to: keep the newest 10 copies, plus the newest copy of each day
/// for the last 30 days). Days are the phone's own, so a copy at 23:30 and one at 00:30 are two days.
public nonisolated enum BackupKeeping {
    public static let newest = 10
    public static let days = 30

    /// The copies to remove: every one that is neither among the newest ten nor the newest of its day in the last
    /// thirty days (today and the 29 before it).
    public static func removed(from copies: [BackupCopy], now: Date, calendar: Calendar) -> [BackupCopy] {
        let byAge = copies.sorted { ($0.madeAt, $0.name) > ($1.madeAt, $1.name) }
        let today = calendar.startOfDay(for: now)
        guard let firstDay = calendar.date(byAdding: .day, value: -(days - 1), to: today) else { return [] }
        var kept = Set(byAge.prefix(newest))
        var daysSeen = Set<Date>()
        for copy in byAge {
            let day = calendar.startOfDay(for: copy.madeAt)
            guard day >= firstDay, daysSeen.insert(day).inserted else { continue }
            kept.insert(copy)
        }
        return byAge.filter { !kept.contains($0) }
    }
}
