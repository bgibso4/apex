import Foundation
import GRDB
import Training

/// The tables `exercise_link` and `hint_seen` (migration `v16`): Exercise detail's Resources, the links kept with
/// an exercise, and whether its one-time line has gone.
extension Store {
    public func links(of id: Exercise.ID) throws -> [ExerciseLink] {
        try queue.read { database in
            try Row.fetchAll(
                database,
                sql: """
                    SELECT id, exercise_id, address, title, created_at FROM exercise_link
                    WHERE exercise_id = ? ORDER BY created_at, id
                    """,
                arguments: [id]
            ).map { row in
                ExerciseLink(
                    id: try Stored.uuid(row["id"]),
                    exerciseID: row["exercise_id"],
                    address: row["address"],
                    title: row["title"],
                    added: try Stored.date(row["created_at"])
                )
            }
        }
    }

    public func addLink(to id: Exercise.ID, address: String, title: String) throws {
        try restoreLink(ExerciseLink(id: UUID(), exerciseID: id, address: address, title: title, added: now()))
    }

    public func editLink(_ id: UUID, address: String, title: String) throws {
        try write { database in
            try database.execute(
                sql: "UPDATE exercise_link SET address = ?, title = ?, updated_at = MAX(?, created_at) WHERE id = ?",
                arguments: [
                    Self.trimmed(address), Self.trimmed(title), Stored.instant(now()), Stored.id(id),
                ])
        }
    }

    public func removeLink(_ id: UUID) throws {
        try write { database in
            try database.execute(sql: "DELETE FROM exercise_link WHERE id = ?", arguments: [Stored.id(id)])
        }
    }

    public func restoreLink(_ link: ExerciseLink) throws {
        let changed = Stored.instant(now())
        try write { database in try Self.insert(link, changed: changed, in: database) }
    }

    /// Writes `link`, added when it says: what Resources' add and undo and the import write.
    static func insert(_ link: ExerciseLink, changed: String, in database: Database) throws {
        let added = Stored.instant(link.added)
        try database.execute(
            sql: """
                INSERT INTO exercise_link (id, exercise_id, address, title, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, MAX(?, ?))
                """,
            arguments: [
                Stored.id(link.id), link.exerciseID, trimmed(link.address), trimmed(link.title), added, changed,
                added,
            ])
    }

    public func hasSeenLinkHint() throws -> Bool {
        try queue.read { database in
            try Bool.fetchOne(
                database, sql: "SELECT EXISTS (SELECT 1 FROM hint_seen WHERE hint = 'resources-press-and-hold')")
                ?? false
        }
    }

    public func seeLinkHint() throws {
        let changed = Stored.instant(now())
        try write { database in
            try database.execute(
                sql: """
                    INSERT INTO hint_seen (hint, created_at, updated_at) VALUES ('resources-press-and-hold', ?, ?)
                    ON CONFLICT (hint) DO NOTHING
                    """,
                arguments: [changed, changed])
        }
    }

    private static func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
}
