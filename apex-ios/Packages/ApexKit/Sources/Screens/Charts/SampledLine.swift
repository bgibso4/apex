import SwiftUI

/// A line's heights as one animatable value, so SwiftUI can morph one line into another point by point. Every line
/// is read at the same count of even steps first, which is what makes a change of range a morph and not a swap
/// (from the charts spike, docs/decisions/2026-12-02-charts).
nonisolated struct SampledLine: VectorArithmetic {
    var values: [Double]

    static let count = 48
    static var zero: Self { Self(values: []) }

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
