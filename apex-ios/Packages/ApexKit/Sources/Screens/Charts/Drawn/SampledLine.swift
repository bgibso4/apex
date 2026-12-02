import SwiftUI

/// A line's heights as one animatable value, so SwiftUI can morph one line into another point by point. Both lines
/// are resampled to the same count first (`resampled(_:count:)`), which is what makes a change of range a morph
/// rather than a swap.
nonisolated struct SampledLine: VectorArithmetic {
    var values: [Double]

    static let count = 48

    static var zero: Self { Self(values: []) }

    /// `values` (each 0...1) read at `count` even steps from the first to the last, joined by straight lines.
    static func resampled(_ values: [Double], count: Int = count) -> Self {
        guard values.count > 1 else { return Self(values: Array(repeating: values.first ?? 0, count: count)) }
        return Self(
            values: (0..<count).map { step in
                let place = Double(step) / Double(count - 1) * Double(values.count - 1)
                let lower = Int(place.rounded(.down))
                let upper = min(lower + 1, values.count - 1)
                return values[lower] + (values[upper] - values[lower]) * (place - Double(lower))
            })
    }

    static func + (lhs: Self, rhs: Self) -> Self { combine(lhs, rhs, +) }
    static func - (lhs: Self, rhs: Self) -> Self { combine(lhs, rhs, -) }

    mutating func scale(by rhs: Double) { values = values.map { $0 * rhs } }

    var magnitudeSquared: Double { values.reduce(0) { $0 + $1 * $1 } }

    /// `zero` has no values: a missing value counts as 0.
    private static func combine(_ lhs: Self, _ rhs: Self, _ operation: (Double, Double) -> Double) -> Self {
        let count = max(lhs.values.count, rhs.values.count)
        func value(_ line: Self, _ index: Int) -> Double { index < line.values.count ? line.values[index] : 0 }
        return Self(values: (0..<count).map { operation(value(lhs, $0), value(rhs, $0)) })
    }
}
