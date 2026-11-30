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

    /// States a lift's est. 1RM, in pounds: the lift's one row is made, or changed. The table refuses a weight
    /// that is not above nothing and under 10,000 lb.
    public func setEstimatedMax(_ pounds: Double, for liftID: Exercise.ID) throws {
        let made = Stored.instant(now())
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO estimated_max (id, lift_id, pounds, created_at, updated_at) VALUES (?, ?, ?, ?, ?)
                    ON CONFLICT (lift_id) DO UPDATE
                    SET pounds = excluded.pounds, updated_at = MAX(excluded.updated_at, created_at)
                    """,
                arguments: [Stored.id(UUID()), liftID, pounds, made, made]
            )
        }
    }
}
