import Core
import Foundation
import Training

/// The one place a number that carries a unit becomes words (README "Units": "Every number that carries a unit goes
/// through them; no screen hard-codes a unit"). Storage holds pounds and meters; these convert for showing only,
/// following the Weight and Distance settings, pace following distance.
public nonisolated struct Measures: Hashable, Sendable {
    public let units: Units

    public init(_ units: Units) { self.units = units }

    /// Pounds, and the mocks' miles: what is shown with no setting stored.
    public static let standard = Self(.standard)

    // MARK: Weight

    /// "225", "162.5" in pounds, as entered and never rounded (up to two decimals; Ben, 2026-12-01, 10); "102.1",
    /// "100" in kilograms, to one decimal (the README gives no rounding for kilograms: the plainest).
    public func weight(_ pounds: Double) -> String {
        switch units.weight {
        case .pounds: Self.asTyped(pounds)
        case .kilograms: Self.oneDecimal(weightValue(pounds))
        }
    }

    /// A set's weight, as `weight(_:)` writes it; in kilograms one typed in kilograms is written as typed, never
    /// rounded ("101.25"), as pounds are (issue 262, 4). Nil with no weight.
    public func weight(of values: SetValues) -> String? {
        values.pounds.map { weight($0, typed: values.kilograms) }
    }

    /// A set's weight from its pounds and, typed in kilograms, those as typed (`weight(of:)`): a record's.
    func weight(_ pounds: Double, typed kilograms: Double?) -> String {
        guard units.weight == .kilograms, let kilograms else { return weight(pounds) }
        return Self.asTyped(kilograms)
    }

    /// The number `weight(_:typed:)` writes, as a plain number: what a count rises to.
    func weightValue(_ pounds: Double, typed kilograms: Double?) -> Double {
        guard units.weight == .kilograms, let kilograms else { return weightValue(pounds) }
        return kilograms
    }

    /// `weight(_:typed:)` with the unit: "20.25 kg".
    func weightWithUnit(_ pounds: Double, typed kilograms: Double?) -> String {
        "\(weight(pounds, typed: kilograms)) \(weightUnit)"
    }

    /// A set's weight as the number shown (`weight(of:)`): where the set editor starts. Nil with no weight.
    public func shownWeight(of values: SetValues) -> Double? {
        guard let pounds = values.pounds else { return nil }
        switch units.weight {
        case .pounds: return pounds
        case .kilograms: return values.kilograms ?? (weightValue(pounds) * 10).rounded() / 10
        }
    }

    /// `values` holding `weight`, typed in the Weight setting's unit: in pounds as typed, with no kilograms; in
    /// kilograms as typed, beside the pounds it is. A weight written the same as the one shown (`shownWeight(of:)`,
    /// compared as written, so "223.22" for 223.218 lb) keeps the set's own, so a weight kept without a change
    /// never loses what was typed (issue 262, 4).
    public func holding(_ weight: Double?, in values: SetValues) -> SetValues {
        guard weight.map(Self.asTyped) != shownWeight(of: values).map(Self.asTyped) else { return values }
        var held = values
        held.pounds = weight.map(pounds(ofWeight:))
        held.kilograms = units.weight == .kilograms ? weight : nil
        return held
    }

    /// The number typed or on a wheel, written as typed: "225", "101.25".
    public func typedWeight(_ value: Double) -> String { Self.asTyped(value) }

    /// "lb", "kg": after a weight, and as its own word.
    public var weightUnit: String { units.weight.rawValue }

    /// "Lb", "Kg": a column headed by the unit (a carry's weight beside its meters).
    public var weightHeading: String { weightUnit.prefix(1).uppercased() + weightUnit.dropFirst() }

    /// "225 lb", "102.1 kg".
    public func weightWithUnit(_ pounds: Double) -> String { "\(weight(pounds)) \(weightUnit)" }

    /// "209", "95": to the nearest whole pound or kilogram, without the unit, as an est. 1RM is shown.
    public func wholeWeight(_ pounds: Double) -> String { "\(Int(weightValue(pounds).rounded()))" }

    /// "209 lb", "95 kg": to the nearest whole pound or kilogram, as an est. 1RM is shown.
    public func wholeWeightWithUnit(_ pounds: Double) -> String { "\(wholeWeight(pounds)) \(weightUnit)" }

    /// The pounds of `value`, a weight in the Weight setting's unit: a chart's scale line, back in pounds.
    func pounds(ofWeight value: Double) -> Double {
        switch units.weight {
        case .pounds: value
        case .kilograms: value / Self.kilogramsPerPound
        }
    }

    /// The weight a program plans at `percent` of `max` (pounds), in pounds: to a bar's step in the Weight setting's
    /// unit, 5 lb or 2.5 kg (`PlannedWeight`), so "117.5 kg" is shown, never 117.9 (units plan, NEEDS BEN 1).
    public func plannedWeight(percent: Double, of max: Double) -> Double {
        switch units.weight {
        case .pounds: Double(PlannedWeight.pounds(percent: percent, of: max))
        case .kilograms: pounds(ofWeight: PlannedWeight.kilograms(weightValue(percent * max / 100)))
        }
    }

    /// A weight of an exercise whose load is `load`, as a plan or a record writes it: "260" for a whole load, "+29"
    /// for one added to the body (Ben, 2026-12-05, issue 375; the overview, summary, review and Progress demos). A
    /// set row never signs it ("45 lb", not "+45": session-decisions, turn 1), nor the workout's own screens, whose
    /// demos write "45 lb": they write `weight(of:)` instead. With `typed` kilograms, as typed (`weight(_:typed:)`).
    public func load(_ pounds: Double, typed kilograms: Double? = nil, as load: Exercise.Weight) -> String {
        Self.signed(weight(pounds, typed: kilograms), as: load)
    }

    /// `load(_:typed:as:)` with the unit: "260 lb", "+29 lb".
    public func loadWithUnit(_ pounds: Double, typed kilograms: Double? = nil, as load: Exercise.Weight) -> String {
        "\(self.load(pounds, typed: kilograms, as: load)) \(weightUnit)"
    }

    /// An est. 1RM of an exercise whose load is `load`, to the whole pound or kilogram (`wholeWeight`): "209",
    /// "+52".
    public func wholeLoad(_ pounds: Double, as load: Exercise.Weight) -> String {
        Self.signed(wholeWeight(pounds), as: load)
    }

    /// `wholeLoad(_:as:)` with the unit: "209 lb", "+52 lb".
    public func wholeLoadWithUnit(_ pounds: Double, as load: Exercise.Weight) -> String {
        "\(wholeLoad(pounds, as: load)) \(weightUnit)"
    }

    /// `weight` as an exercise whose load is `load` writes it: a load added to the body signed.
    private static func signed(_ weight: String, as load: Exercise.Weight) -> String {
        switch load {
        case .none, .whole: weight
        case .added: "+\(weight)"
        }
    }

    /// "+2.5", "+1.1": a weight gained, without the unit.
    public func gain(_ pounds: Double) -> String { "+\(weight(pounds))" }

    /// "+6": how much `pounds` is over `before`, both to the whole pound or kilogram as an est. 1RM is shown; "+<1"
    /// when both are written the same.
    public func wholeGain(_ pounds: Double, over before: Double) -> String {
        let gain = Int(weightValue(pounds).rounded()) - Int(weightValue(before).rounded())
        return gain > 0 ? "+\(gain)" : "+<1"
    }

    // MARK: Distance

    /// "3.1", "3.0" miles or "5.0" kilometers from meters: always one decimal, as the mocks write a run (Ben,
    /// 2026-12-05: "3.0 mi"). A weight drops its ".0"; a run's distance never does.
    public func distance(_ meters: Double) -> String { distance(shown: distanceValue(meters)) }

    /// "12.0": a distance already in the Distance setting's unit (a trend's week or average), by `distance(_:)`'s
    /// rule.
    public func distance(shown value: Double) -> String {
        value.formatted(.number.locale(.english).grouping(.never).precision(.fractionLength(1)))
    }

    /// "3", "3.4": a run's distance as the distance field holds it to edit, to one decimal with no ".0", as it was
    /// typed. A field holds the number, so the one-decimal rule for showing a run (`distance(_:)`) is not its.
    public func typedDistance(_ meters: Double) -> String { Self.oneDecimal(distanceValue(meters)) }

    /// The shown distance as a plain number, unrounded: for a chart's scale.
    public func distanceValue(_ meters: Double) -> Double { meters / metersPerUnit }

    /// A distance kept as typed (a value and its own unit) in meters, for the calls here.
    public static func meters(_ value: Double, in unit: DistanceUnit) -> Double { value * unit.meters }

    /// "mi", "km".
    public var distanceUnit: String { units.distance.rawValue }

    /// "3.1 mi", "5.0 km".
    public func distanceWithUnit(_ meters: Double) -> String { "\(distance(meters)) \(distanceUnit)" }

    // MARK: Pace

    /// "9:49": the time a mile or a kilometer took, to the second. Nil with no distance.
    public func pace(seconds: Double, meters: Double) -> String? {
        guard meters > 0 else { return nil }
        let perUnit = Int((seconds * metersPerUnit / meters).rounded())
        return "\(perUnit / 60):" + String(format: "%02d", perUnit % 60)
    }

    /// "/mi", "/km".
    public var paceUnit: String { "/\(distanceUnit)" }

    /// "9:49 /mi". Nil with no distance.
    public func paceWithUnit(seconds: Double, meters: Double) -> String? {
        pace(seconds: seconds, meters: meters).map { "\($0) \(paceUnit)" }
    }

    // MARK: -

    /// Exact, by definition (the international pound).
    private static let kilogramsPerPound = 0.453_592_37

    /// A weight in the Weight setting's unit, unrounded: what every weight here is written from, and what a chart's
    /// scale is taken on round values of.
    func weightValue(_ pounds: Double) -> Double {
        switch units.weight {
        case .pounds: pounds
        case .kilograms: pounds * Self.kilogramsPerPound
        }
    }

    private var metersPerUnit: Double { units.distance.meters }

    /// "162.5", "101.25": up to two decimals, as typed.
    private static func asTyped(_ value: Double) -> String {
        value.formatted(.number.locale(.english).grouping(.never).precision(.fractionLength(0...2)))
    }

    /// "102.1", "100": to one decimal, a half going up, a trailing ".0" dropped.
    private static func oneDecimal(_ value: Double) -> String {
        ((value * 10).rounded() / 10).formatted(
            .number.locale(.english).grouping(.never).precision(.fractionLength(0...1)))
    }
}
