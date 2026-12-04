import Core
import Foundation
import GRDB
import Training

/// The `setting` table: the Weight and Distance settings and the Notifications switches, one row each, changed in
/// place. A value this build does not know reads as the setting's default.
extension Store: UnitsStorage, NotificationSettingsStorage {
    public func units() throws -> Units {
        let values = try settings()
        return Units(
            weight: values["weight"].flatMap(WeightUnit.init(rawValue:)) ?? Units.standard.weight,
            distance: values["distance"].flatMap(DistanceUnit.init(rawValue:)) ?? Units.standard.distance)
    }

    /// Keeps the Weight setting, changed in place; the Distance setting is left as it is.
    public func setWeightUnit(_ unit: WeightUnit) throws { try set("weight", to: unit.rawValue) }

    /// Keeps the Distance setting, changed in place; the Weight setting is left as it is.
    public func setDistanceUnit(_ unit: DistanceUnit) throws { try set("distance", to: unit.rawValue) }

    public func notificationSettings() throws -> NotificationSettings {
        let values = try settings()
        func isOn(_ name: String) -> Bool { values[name] != Self.switchedOff }
        return NotificationSettings(restTimer: isOn("rest_timer"), painCheckIn: isOn("pain_check_in"))
    }

    /// Keeps Rest timer, changed in place; the other settings are left as they are.
    public func setRestTimer(_ isOn: Bool) throws {
        try set("rest_timer", to: isOn ? Self.switchedOn : Self.switchedOff)
    }

    /// Keeps Pain check-in, changed in place; the other settings are left as they are.
    public func setPainCheckIn(_ isOn: Bool) throws {
        try set("pain_check_in", to: isOn ? Self.switchedOn : Self.switchedOff)
    }

    /// A switch's two values. Anything else is the default, on.
    private static let switchedOn = "on"
    private static let switchedOff = "off"

    /// Every stored setting, by name.
    private func settings() throws -> [String: String] {
        try queue.read { database in
            try Dictionary(
                uniqueKeysWithValues: Row.fetchAll(database, sql: "SELECT name, value FROM setting").map {
                    ($0["name"] as String, $0["value"] as String)
                })
        }
    }

    /// The setting's one row, made or changed in place; a value it already holds changes nothing.
    private func set(_ name: String, to value: String) throws {
        let made = Stored.instant(now())
        try write { database in
            try database.execute(
                sql: """
                    INSERT INTO setting (id, name, value, created_at, updated_at) VALUES (?, ?, ?, ?, ?)
                    ON CONFLICT (name) DO UPDATE
                    SET value = excluded.value, updated_at = MAX(excluded.updated_at, created_at)
                    WHERE value <> excluded.value
                    """,
                arguments: [Stored.id(UUID()), name, value, made, made])
        }
    }
}
