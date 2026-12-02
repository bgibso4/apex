#if DEBUG
    import Foundation

    /// The charts spike's sample data (spike/ios-charts): a year of one main lift's sessions shaped like the 1Y mock
    /// (`crop_exercise_1Y_drag.png`: a PR of 360 on Thu, Sep 24 over a best of 353, in Pillars · Strength), and
    /// Progress's training bars and RPE line for 6M (27 weeks, the last under way) and 1Y (12 months). Deterministic:
    /// no randomness, the same picture every launch.
    enum ChartSamples {
        enum Range: String, CaseIterable {
            case sixMonths = "6M"
            case oneYear = "1Y"
        }

        private static let calendar = Calendar.current

        private static func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
            calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 17, minute: 30))
                ?? .distantPast
        }

        /// Where the line passes, read off the mock; the sessions between are joined straight, with a small wobble, and
        /// held to 5 lb so a climb sets a PR every few sessions, not every one (10 in the year).
        private static let shape: [(Date, Double)] = [
            (day(2025, 12, 1), 316), (day(2025, 12, 11), 323), (day(2026, 1, 5), 302), (day(2026, 1, 26), 306),
            (day(2026, 2, 12), 318), (day(2026, 2, 23), 321), (day(2026, 3, 5), 331), (day(2026, 3, 19), 309),
            (day(2026, 4, 9), 312), (day(2026, 4, 30), 330), (day(2026, 5, 11), 336), (day(2026, 5, 25), 317),
            (day(2026, 6, 22), 312), (day(2026, 7, 20), 322), (day(2026, 8, 17), 330), (day(2026, 8, 31), 346),
            (day(2026, 9, 14), 353), (day(2026, 9, 24), 360), (day(2026, 10, 8), 368), (day(2026, 10, 26), 342),
            (day(2026, 11, 30), 346),
        ]

        /// The sessions the mock's drag names, held exactly: no wobble lifts a session over the 353 the PR beats.
        private static let held: [Date: Double] = [
            day(2026, 9, 14): 353, day(2026, 9, 17): 349, day(2026, 9, 21): 351, day(2026, 9, 24): 360,
        ]

        static let pillarsRecord = day(2026, 9, 24)

        static let trend: TrendSeries = {
            let start = day(2025, 12, 1)
            let end = day(2026, 12, 1)
            var sessions: [TrendSeries.Session] = []
            var date = start
            while date < end {
                let index = sessions.count
                let value = held[date] ?? ((line(at: date) + 2.5 * sin(Double(index) * 1.7)) / 5).rounded() * 5
                // Epley at 5 reps, to the nearest 5 lb: 360 is a top set of 310 × 5.
                let weight = Int((value / (1 + 5.0 / 30) / 5).rounded()) * 5
                sessions.append(.init(id: index, date: date, value: value, topWeight: weight, topReps: 5))
                // Monday and Thursday.
                date = calendar.date(byAdding: .day, value: index.isMultiple(of: 2) ? 3 : 4, to: date) ?? end
            }
            let blocks = [
                block(0, "Strength B", "Deload", day(2025, 11, 17)..<day(2025, 12, 8), deload: true),
                block(1, "Strength B", "Volume", day(2025, 12, 8)..<day(2026, 3, 2)),
                block(2, "Strength B", "Deload", day(2026, 3, 2)..<day(2026, 5, 1), deload: true),
                block(3, "Base", "Hypertrophy", day(2026, 5, 1)..<day(2026, 7, 31)),
                block(4, "Pillars", "Strength", day(2026, 7, 31)..<day(2026, 11, 8)),
                block(5, "Pillars", "Deload", day(2026, 11, 8)..<day(2026, 12, 6), deload: true),
            ]
            return TrendSeries(sessions: sessions, blocks: blocks, start: start, end: end)
        }()

        /// The PR the mock's drag shows, as a press that snapped to it.
        static var recordPick: TrendSeries.Pick? {
            trend.sessions.firstIndex { $0.date == pillarsRecord }.map { TrendSeries.Pick(index: $0, snapped: true) }
        }

        private static func block(
            _ id: Int, _ program: String, _ name: String, _ span: Swift.Range<Date>, deload: Bool = false
        ) -> TrendSeries.Block {
            .init(id: id, program: program, name: name, start: span.lowerBound, end: span.upperBound, isDeload: deload)
        }

        private static func line(at date: Date) -> Double {
            guard let after = shape.firstIndex(where: { $0.0 >= date }) else { return shape.last?.1 ?? 0 }
            guard after > 0 else { return shape[0].1 }
            let (from, low) = shape[after - 1]
            let (until, high) = shape[after]
            return low + (high - low) * date.timeIntervalSince(from) / until.timeIntervalSince(from)
        }

        /// Sets a week: 6M's 27 weeks, every fifth a deload, the last under way; 1Y's 12 months, the last under way.
        static func sets(_ range: Range) -> WeeklyBars {
            let count = range == .sixMonths ? 27 : 12
            return WeeklyBars(
                bars: (0..<count).map { index in
                    let kind: WeeklyBars.Kind =
                        index == count - 1 ? .thisWeek : (range == .sixMonths && index % 5 == 4 ? .deload : .normal)
                    let value: Double =
                        switch kind {
                        case .thisWeek: 29
                        case .deload: 34
                        case .normal: (range == .sixMonths ? 66 : 61) + 8 * sin(Double(index) * 1.3)
                        }
                    return .init(id: index, value: value, kind: kind)
                })
        }

        /// Average RPE a week (6M) or a month (1Y).
        static func rpe(_ range: Range) -> SparkSeries {
            let count = range == .sixMonths ? 27 : 12
            return SparkSeries(
                values: (0..<count).map { index in
                    let phase = Double(index) / Double(count - 1)
                    return 7.5 + 0.25 * sin(phase * (range == .sixMonths ? 9 : 4)) + (phase > 0.75 ? 0.4 : 0)
                })
        }
    }
#endif
