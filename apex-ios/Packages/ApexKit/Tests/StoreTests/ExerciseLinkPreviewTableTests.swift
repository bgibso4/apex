import Foundation
import GRDB
import Testing

@testable import Store

/// Migration `v27`'s two columns on `exercise_link`: the preview's picture file and when it was fetched. Rows go in
/// as SQL, past the store's own statements, as a restore or a later writer could.
struct ExerciseLinkPreviewTableTests {
    private static let id = "0b5f8a52-3c1d-4e6f-9a7b-1c2d3e4f5a6b"
    private static let moment = "2026-08-20T14:03:27.123Z"

    private func insert(imageFile: String?, fetchedAt: String?, into queue: DatabaseQueue) throws {
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO exercise_link
                        (id, exercise_id, address, title, image_file, fetched_at, created_at, updated_at)
                    VALUES (?, 'back-squat', 'https://youtu.be/a', 'YouTube video', ?, ?, ?, ?)
                    """,
                arguments: [Self.id, imageFile, fetchedAt, Self.moment, Self.moment])
        }
    }

    @Test func theTableTakesALinkInEveryShapeItAsksFor() throws {
        for (imageFile, fetchedAt) in [(nil, nil), (nil, Self.moment), ("\(Self.id).jpg", Self.moment)] {
            try insert(imageFile: imageFile, fetchedAt: fetchedAt, into: try migrated())
        }
    }

    /// The picture is named for its own link, so a file can never belong to two.
    @Test(arguments: ["", "picture.jpg", "00000000-0000-4000-8000-000000000001.jpg", "\(id).png", "../\(id).jpg"])
    func aPictureNotNamedForItsLinkIsRefused(name: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try insert(imageFile: name, fetchedAt: Self.moment, into: queue) }
    }

    @Test(arguments: ["", "2026-08-20", "2026-08-20T14:03:27Z", "2026-08-20 14:03:27.123"])
    func aMomentOfFetchingNotInItsShapeIsRefused(text: String) throws {
        let queue = try migrated()
        #expect(throws: DatabaseError.self) { try insert(imageFile: nil, fetchedAt: text, into: queue) }
    }

    /// Every link before `v27` is kept as it was, with nothing fetched: it keeps today's row.
    @Test func v27KeepsEveryLinkWithNothingFetched() throws {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue, upTo: "v26")
        try queue.write { database in
            try database.execute(
                sql: """
                    INSERT INTO exercise_link (id, exercise_id, address, title, created_at, updated_at)
                    VALUES (?, 'back-squat', 'https://youtu.be/a', 'YouTube video', ?, ?)
                    """,
                arguments: [Self.id, Self.moment, Self.moment])
        }

        try Migrations.migrator.migrate(queue, upTo: "v27")

        let row = try #require(
            try queue.read { database in
                try Row.fetchOne(
                    database, sql: "SELECT address, title, image_file, fetched_at, updated_at FROM exercise_link")
            })
        #expect(row["address"] as String == "https://youtu.be/a" && row["title"] as String == "YouTube video")
        #expect((row["image_file"] as String?) == nil && (row["fetched_at"] as String?) == nil)
        #expect(row["updated_at"] as String == Self.moment)
    }

    private func migrated() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try Migrations.migrator.migrate(queue)
        return queue
    }
}
