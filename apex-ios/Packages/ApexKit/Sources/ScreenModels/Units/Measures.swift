import Core
import Foundation

/// The one place a number that carries a unit becomes words (README "Units": "Every number that carries a unit goes
/// through them; no screen hard-codes a unit"). Storage holds pounds and meters; these convert for showing only,
/// following the Weight and Distance settings, pace following distance.
public nonisolated struct Measures: Equatable, Sendable {
    public let units: Units

    public init(_ units: Units) { self.units = units }

    /// Pounds, and the mocks' miles: what is shown with no setting stored.
    public static let standard = Self(.standard)

    // MARK: Weight

    /// "225", "162.5" in pounds, as entered and never rounded (up to two decimals; Ben, 2026-12-01, 10); "102.1",
    /// "100" in kilograms, to one decimal (the README gives no rounding for kilograms: the plainest).
    public func weight(_ pounds: Double) -> String {
        switch units.weight {
        case .pounds: pounds.formatted(.number.locale(.english).grouping(.never).precision(.fractionLength(0...2)))
        case .kilograms: Self.oneDecimal(shown(pounds))
        }
    }

    /// "lb", "kg": after a weight, and as its own word.
    public var weightUnit: String { units.weight.rawValue }

    /// "Lb", "Kg": a column headed by the unit (a carry's weight beside its meters).
    public var weightHeading: String { weightUnit.prefix(1).uppercased() + weightUnit.dropFirst() }

    /// "225 lb", "102.1 kg".
    public func weightWithUnit(_ pounds: Double) -> String { "\(weight(pounds)) \(weightUnit)" }

    /// "209", "95": to the nearest whole pound or kilogram, without the unit, as an est. 1RM is shown.
    public func wholeWeight(_ pounds: Double) -> String { "\(Int(shown(pounds).rounded()))" }

    /// "209 lb", "95 kg": to the nearest whole pound or kilogram, as an est. 1RM is shown.
    public func wholeWeightWithUnit(_ pounds: Double) -> String { "\(wholeWeight(pounds)) \(weightUnit)" }

    /// A weight in the Weight setting's unit, unrounded: a chart's scale is taken on round values of it.
    func weightValue(_ pounds: Double) -> Double { shown(pounds) }

    /// The pounds of `value`, a weight in the Weight setting's unit: a chart's scale line, back in pounds.
    func pounds(ofWeight value: Double) -> Double {
        switch units.weight {
        case .pounds: value
        case .kilograms: value / Self.kilogramsPerPound
        }
    }

    /// "+2.5", "+1.1": a weight gained, without the unit.
    public func gain(_ pounds: Double) -> String { "+\(weight(pounds))" }

    /// "+6": how much `pounds` is over `before`, both to the whole pound or kilogram as an est. 1RM is shown; "+<1"
    /// when both are written the same.
    public func wholeGain(_ pounds: Double, over before: Double) -> String {
        let gain = Int(shown(pounds).rounded()) - Int(shown(before).rounded())
        return gain > 0 ? "+\(gain)" : "+<1"
    }

    // MARK: Distance

    // periphery:ignore - the Run tab's first pull request shows distance and pace through it (README "Units")
    /// "3.1" miles or "5" kilometers from meters, to one decimal, as the mocks write a run.
    public func distance(_ meters: Double) -> String { Self.oneDecimal(distanceValue(meters)) }

    // periphery:ignore - the Run tab's first pull request shows distance and pace through it (README "Units")
    /// The shown distance as a plain number, unrounded: for a chart's scale.
    public func distanceValue(_ meters: Double) -> Double { meters / metersPerUnit }

    // periphery:ignore - the Run tab's first pull request shows distance and pace through it (README "Units")
    /// A distance kept as typed (a value and its own unit) in meters, for the calls here.
    public static func meters(_ value: Double, in unit: DistanceUnit) -> Double { value * metersPer(unit) }

    // periphery:ignore - the Run tab's first pull request shows distance and pace through it (README "Units")
    /// "mi", "km".
    public var distanceUnit: String { units.distance.rawValue }

    // periphery:ignore - the Run tab's first pull request shows distance and pace through it (README "Units")
    /// "3.1 mi", "5 km".
    public func distanceWithUnit(_ meters: Double) -> String { "\(distance(meters)) \(distanceUnit)" }

    // MARK: Pace

    // periphery:ignore - the Run tab's first pull request shows distance and pace through it (README "Units")
    /// "9:49": the time a mile or a kilometer took, to the second. Nil with no distance.
    public func pace(seconds: Double, meters: Double) -> String? {
        guard meters > 0 else { return nil }
        let perUnit = Int((seconds * metersPerUnit / meters).rounded())
        return "\(perUnit / 60):" + String(format: "%02d", perUnit % 60)
    }

    // periphery:ignore - the Run tab's first pull request shows distance and pace through it (README "Units")
    /// "/mi", "/km".
    public var paceUnit: String { "/\(distanceUnit)" }

    // periphery:ignore - the Run tab's first pull request shows distance and pace through it (README "Units")
    /// "9:49 /mi". Nil with no distance.
    public func paceWithUnit(seconds: Double, meters: Double) -> String? {
        pace(seconds: seconds, meters: meters).map { "\($0) \(paceUnit)" }
    }

    // MARK: -

    /// Exact, by definition (the international pound and mile).
    private static let kilogramsPerPound = 0.453_592_37
    private static let metersPerMile = 1_609.344

    /// A weight in the Weight setting's unit, unrounded.
    private func shown(_ pounds: Double) -> Double {
        switch units.weight {
        case .pounds: pounds
        case .kilograms: pounds * Self.kilogramsPerPound
        }
    }

    private var metersPerUnit: Double { Self.metersPer(units.distance) }

    private static func metersPer(_ unit: DistanceUnit) -> Double {
        switch unit {
        case .miles: metersPerMile
        case .kilometers: 1_000
        }
    }

    /// "102.1", "100": to one decimal, a half going up, a trailing ".0" dropped.
    private static func oneDecimal(_ value: Double) -> String {
        ((value * 10).rounded() / 10).formatted(
            .number.locale(.english).grouping(.never).precision(.fractionLength(0...1)))
    }
}
