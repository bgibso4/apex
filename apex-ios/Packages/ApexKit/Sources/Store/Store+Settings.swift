import Core
import Foundation
import GRDB
import Training

/// The `setting` table: the Weight and Distance settings, one row each, changed in place.
extension Store: UnitsStorage {
    public func units() throws -> Units {
        let values = try queue.read { database in
            try Dictionary(
                uniqueKeysWithValues: Row.fetchAll(database, sql: "SELECT name, value FROM setting").map {
                    ($0["name"] as String, $0["value"] as String)
                })
        }
        return Units(
            weight: values["weight"].flatMap(WeightUnit.init(rawValue:)) ?? Units.standard.weight,
            distance: values["distance"].flatMap(DistanceUnit.init(rawValue:)) ?? Units.standard.distance)
    }

    /// Keeps the Weight setting, changed in place; the Distance setting is left as it is.
    public func setWeightUnit(_ unit: WeightUnit) throws { try set("weight", to: unit.rawValue) }

    /// Keeps the Distance setting, changed in place; the Weight setting is left as it is.
    public func setDistanceUnit(_ unit: DistanceUnit) throws { try set("distance", to: unit.rawValue) }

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
