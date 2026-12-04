import Foundation
import GRDB
import Training

/// The `estimated_max` table: every statement that reads or writes it. A lift has one row, its est. 1RM in pounds.
extension Store {
    /// The est. 1RM of every lift that has one, in pounds, by the lift's id.
    public func estimatedMaxes() throws -> [Exercise.ID: Double] {
        let rows = try queue.read { database in
            try Row.fetchAll(database, sql: "SELECT lift_id, pounds FROM estimated_max")
        }
        return Dictionary(uniqueKeysWithValues: rows.map { ($0["lift_id"] as String, $0["pounds"] as Double) })
    }

    /// A lift's est. 1RM with when it was last stated (its row's change). Nil when it has none.
    public func statedMax(of liftID: Exercise.ID) throws -> StatedMax? {
        let row = try queue.read { database in
            try Row.fetchOne(
                database,
                sql: "SELECT pounds, kilograms, updated_at FROM estimated_max WHERE lift_id = ?",
                arguments: [liftID])
        }
        return try row.map {
            StatedMax(pounds: $0["pounds"], kilograms: $0["kilograms"], stated: try Stored.date($0["updated_at"]))
        }
    }

    /// States a lift's est. 1RM, in pounds, with its kilograms when typed in them: the lift's one row is made, or
    /// changed, both numbers at once. The table refuses a weight that is not above nothing and under 10,000 lb.
    public func setEstimatedMax(_ pounds: Double, kilograms: Double?, for liftID: Exercise.ID) throws {
        let made = Stored.instant(now())
        try write { database in
            try database.execute(
                sql: """
                    INSERT INTO estimated_max (id, lift_id, pounds, kilograms, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?)
                    ON CONFLICT (lift_id) DO UPDATE
                    SET pounds = excluded.pounds, kilograms = excluded.kilograms, updated_at = MAX(excluded.updated_at, created_at)
                    """,
                arguments: [Stored.id(UUID()), liftID, pounds, kilograms, made, made]
            )
        }
    }
}
