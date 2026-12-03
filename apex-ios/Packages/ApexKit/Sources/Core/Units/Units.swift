/// The units every number that carries one is shown in (README "Units"; settings-decisions 2b, Locked): two
/// settings, each switching the whole app. The database holds pounds and meters whatever they say.
public struct Units: Equatable, Sendable {
    public var weight: WeightUnit
    /// Pace follows it.
    public var distance: DistanceUnit

    public init(weight: WeightUnit, distance: DistanceUnit) {
        self.weight = weight
        self.distance = distance
    }

    /// Pounds and miles: what the mocks use, and the units with no setting stored.
    public static let standard = Self(weight: .pounds, distance: .miles)
}

/// The Weight setting. Its raw value is its word on the screen and in storage.
public enum WeightUnit: String, CaseIterable, Sendable {
    case pounds = "lb"
    case kilograms = "kg"
}

/// The Distance setting, which pace follows. Its raw value is its word on the screen and in storage.
public enum DistanceUnit: String, CaseIterable, Sendable {
    case miles = "mi"
    case kilometers = "km"

    /// The meters in one: exact, by definition (the international mile).
    public var meters: Double {
        switch self {
        case .miles: 1_609.344
        case .kilometers: 1_000
        }
    }
}
