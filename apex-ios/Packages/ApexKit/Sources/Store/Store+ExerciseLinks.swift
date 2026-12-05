import Foundation
import GRDB
import Training

/// The tables `exercise_link` and `hint_seen` (migrations `v16` and `v27`): Exercise detail's Resources, the links kept with
/// an exercise, and whether its one-time line has gone.
extension Store {
    public func links(of id: Exercise.ID) throws -> [ExerciseLink] {
        try queue.read { database in
            try Row.fetchAll(
                database,
                sql: """
                    SELECT id, exercise_id, address, title, image_file, fetched_at, created_at FROM exercise_link
                    WHERE exercise_id = ? ORDER BY created_at, id
                    """,
                arguments: [id]
            ).map { row in
                ExerciseLink(
                    id: try Stored.uuid(row["id"]),
                    exerciseID: row["exercise_id"],
                    address: row["address"],
                    title: row["title"],
                    added: try Stored.date(row["created_at"]),
                    image: picture(row["image_file"]),
                    previewFetched: try (row["fetched_at"] as String?).map(Stored.date)
                )
            }
        }
    }

    @discardableResult
    public func addLink(to id: Exercise.ID, address: String, title: String) throws -> UUID {
        let link = ExerciseLink(id: UUID(), exerciseID: id, address: address, title: title, added: now())
        try restoreLink(link)
        return link.id
    }

    /// Another address lets the old page's preview go (its picture is swept at the next opening): the model
    /// fetches the new one.
    public func editLink(_ id: UUID, address: String, title: String) throws {
        let address = Self.trimmed(address)
        try write { database in
            try database.execute(
                sql: """
                    UPDATE exercise_link SET
                        image_file = CASE WHEN address = ? THEN image_file END,
                        fetched_at = CASE WHEN address = ? THEN fetched_at END,
                        address = ?, title = ?, updated_at = MAX(?, created_at)
                    WHERE id = ?
                    """,
                arguments: [address, address, address, Self.trimmed(title), Stored.instant(now()), Stored.id(id)])
        }
    }

    public func removeLink(_ id: UUID) throws {
        try write { database in
            try database.execute(sql: "DELETE FROM exercise_link WHERE id = ?", arguments: [Stored.id(id)])
        }
    }

    public func restoreLink(_ link: ExerciseLink) throws {
        let changed = Stored.instant(now())
        let file = try link.image.map { try keep($0, for: link.id) }
        try write { database in try Self.insert(link, imageFile: file, changed: changed, in: database) }
    }

    /// Writes `link`, added when it says: what Resources' add and undo and the import write. `imageFile` names its
    /// picture, already kept.
    static func insert(_ link: ExerciseLink, imageFile: String? = nil, changed: String, in database: Database) throws {
        let added = Stored.instant(link.added)
        try database.execute(
            sql: """
                INSERT INTO exercise_link (id, exercise_id, address, title, image_file, fetched_at, created_at,
                    updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, MAX(?, ?))
                """,
            arguments: [
                Stored.id(link.id), link.exerciseID, trimmed(link.address), trimmed(link.title), imageFile,
                link.previewFetched.map(Stored.instant), added, changed, added,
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
