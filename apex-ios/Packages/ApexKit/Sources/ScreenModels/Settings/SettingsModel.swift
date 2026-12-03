import Core
import OSLog
import Observation
import Training

/// Settings, pushed from Home's gear (settings-decisions 1a, 2b, 3a; README "Settings"). Weight and Distance are
/// written as they are picked and each switches the whole app (README "Units"); the rest of the screen's rows wait
/// on work not built yet and are the screen's alone (`docs/areas/settings.md`).
@Observable public final class SettingsModel {
    /// The units as last read, or the failure of that read.
    public private(set) var units: Loaded<Units>
    /// A pick that could not be written. It is said over the screen, and the control shows what is stored: a write
    /// that fails never looks done.
    public var failure: StorageFailure?
    /// The failure's title.
    public let failureTitle = "Could not change the units"
    /// The app's version and build, "0.1.0 (1)", as the app was given it.
    public let version: String

    private let storage: any UnitsStorage
    private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

    init(storage: any UnitsStorage, version: String) {
        self.storage = storage
        self.version = version
        units = .reading("The units", logger: logger) { try storage.units() }
    }

    /// Weight: lb or kg.
    public func setWeight(_ unit: WeightUnit) {
        guard !isStored({ $0.weight == unit }) else { return }
        write { try storage.setWeightUnit(unit) }
    }

    /// Distance: mi or km; pace follows it.
    public func setDistance(_ unit: DistanceUnit) {
        guard !isStored({ $0.distance == unit }) else { return }
        write { try storage.setDistanceUnit(unit) }
    }

    /// Whether the units last read already say so: a tap on the unit shown writes nothing, and rings no bell.
    private func isStored(_ says: (Units) -> Bool) -> Bool {
        if case .loaded(let units) = units { says(units) } else { false }
    }

    private func write(_ change: () throws -> Void) {
        failure = StorageFailure.writing(failureTitle, logger: logger, change)
        units = .reading("The units", logger: logger) { try storage.units() }
    }
}

extension SettingsModel: nonisolated Hashable {
    public nonisolated static func == (lhs: SettingsModel, rhs: SettingsModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
