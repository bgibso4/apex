#if DEBUG
    import Foundation
    import ScreenModels

    /// The Charts exhibit's sample data (from the charts spike, docs/decisions/2026-12-02-charts): Progress's
    /// training bars and RPE line for 6M (27 weeks, the last under way) and 1Y (12 months, the last under way).
    /// Deterministic: no randomness, the same picture every launch.
    enum ChartSamples {
        enum Range: String, CaseIterable {
            case sixMonths = "6M"
            case oneYear = "1Y"

            var slots: Int { self == .sixMonths ? 27 : 12 }
        }

        /// Sets a week: every fifth of 6M's weeks a deload, the last bar under way; the average over training
        /// weeks only, as Progress has it.
        static func sets(_ range: Range) -> WeeklyBars {
            let values = (0..<range.slots).map { index -> (value: Double, kind: WeeklyBars.Kind) in
                if index == range.slots - 1 { return (29, .underWay) }
                if range == .sixMonths, index % 5 == 4 { return (34, .deload) }
                return ((range == .sixMonths ? 66 : 61) + 8 * sin(Double(index) * 1.3), .training)
            }
            let training = values.filter { $0.kind == .training }.map(\.value)
            return WeeklyBars(values, average: training.reduce(0, +) / Double(training.count))
        }

        /// Average RPE a week (6M) or a month (1Y), on Progress's 5 to 10.
        static func rpe(_ range: Range) -> SparkSeries {
            let values = (0..<range.slots).map { index -> Double in
                let phase = Double(index) / Double(range.slots - 1)
                return 7.5 + 0.25 * sin(phase * (range == .sixMonths ? 9 : 4)) + (phase > 0.75 ? 0.4 : 0)
            }
            let finished = values.dropLast()
            return SparkSeries(values, average: finished.reduce(0, +) / Double(finished.count), scale: 5...10)
        }
    }
#endif
