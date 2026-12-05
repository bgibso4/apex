import Core
import Foundation
import GRDB
import OSLog

/// A link's preview (migration `v27`): its picture is a JPEG file in the store's `previews` folder, named for the
/// link (`<id>.jpg`), so the database the backup copies stays small; a database restored without its pictures shows
/// the link tile. A removed link's file stays while Undo can bring it back, and goes at the next opening's sweep.
extension Store {
    /// The pictures' folder for the database at `database`: `apex-link-previews` beside `apex.sqlite`, so the UI
    /// tests' `uitest.sqlite` has a folder of its own.
    package static func previewsFolder(of database: URL) -> URL {
        database.deletingLastPathComponent().appending(
            path: "\(database.deletingPathExtension().lastPathComponent)-link-previews")
    }

    /// Keeps the preview fetched for the link `id` while its address is still `address`: the picture, if one came,
    /// and the page's title in place of the link's own while that is still `madeTitle` (the one made from its address:
    /// a title Ben edited is never overwritten). The moment is kept found or not, so the row knows it was asked.
    /// A link removed, or given another address since the fetch began, keeps nothing.
    public func keepPreview(_ preview: LinkPreview, of id: UUID, at address: String, replacingTitle madeTitle: String)
        throws
    {
        let fetched = Stored.instant(now())
        let title = preview.title?.trimmingCharacters(in: .whitespacesAndNewlines)
        try write { database in
            guard
                try Bool.fetchOne(
                    database,
                    sql: "SELECT EXISTS (SELECT 1 FROM exercise_link WHERE id = ? AND address = ?)",
                    arguments: [Stored.id(id), address]
                ) == true
            else { return }
            let file = try preview.image.map { try keep($0, for: id) }
            try database.execute(
                sql: """
                    UPDATE exercise_link SET
                        image_file = COALESCE(?, image_file),
                        title = CASE WHEN title = ? AND COALESCE(?, '') <> '' THEN ? ELSE title END,
                        fetched_at = ?, updated_at = MAX(?, created_at)
                    WHERE id = ?
                    """,
                arguments: [file, madeTitle, title, title, fetched, fetched, Stored.id(id)])
        }
    }

    /// Writes `image` as the link `id`'s picture, returning its file's name.
    func keep(_ image: Data, for id: UUID) throws -> String {
        try FileManager.default.createDirectory(at: previews, withIntermediateDirectories: true)
        let name = "\(Stored.id(id)).jpg"
        try image.write(to: previews.appending(path: name), options: .atomic)
        return name
    }

    /// The picture named `file`, or nil: none was kept, or its file is gone (a database restored without its
    /// pictures), which reads as no picture rather than a failure.
    func picture(_ file: String?) -> Data? {
        // try? because a missing file is a link with no picture, not a failed read (the README's tile).
        file.flatMap { try? Data(contentsOf: previews.appending(path: $0)) }
    }

    /// Removes every picture in the folder that no link names: a removed link's, and an old address's.
    /// The sweep at opening: a failure is logged and the database opens all the same, since a picture left over only
    /// takes room.
    func sweepPreviewsOrLog() {
        do {
            try sweepPreviews()
        } catch {
            Logger(subsystem: "com.cadre.apex", category: "Store").error(
                "The link pictures could not be swept: \(String(describing: error), privacy: .public)")
        }
    }

    func sweepPreviews() throws {
        guard FileManager.default.fileExists(atPath: previews.path) else { return }
        let named = Set(
            try queue.read { database in
                try String.fetchAll(database, sql: "SELECT image_file FROM exercise_link WHERE image_file IS NOT NULL")
            })
        for file in try FileManager.default.contentsOfDirectory(atPath: previews.path) where !named.contains(file) {
            try FileManager.default.removeItem(at: previews.appending(path: file))
        }
    }
}
