#if DEBUG
    import Foundation
    import GRDB
    import Training

    /// What the device lab asks of the database, to fill APEX Dev's with sample history and to empty it again.
    /// Debug builds only: a Release build is APEX, and nothing in it can empty Ben's data.
    extension Store {
        /// Removes every row of every table, in one write: the database is as a first launch leaves it, its schema
        /// and its record of migrations kept, and the links' pictures gone with their rows. A table added later is emptied too, with nothing to change here.
        public func eraseEverything() throws {
            try write { database in
                // Every table goes, so the order of the deletes cannot leave a reference pointing at nothing.
                try database.execute(sql: "PRAGMA defer_foreign_keys = ON")
                for table in try Self.tables(in: database) {
                    try database.execute(sql: "DELETE FROM \(table.quotedDatabaseIdentifier)")
                }
            }
            try sweepPreviews()
        }

        /// Runs `writes` on this database through a store that rings nothing, then rings this store's bell once,
        /// whether they all went through or not: hundreds of writes then make the screens read once, and the
        /// lock-screen card never starts for a workout dated weeks ago.
        public func quietly(_ writes: (Store) throws -> Void) throws {
            defer { bell.ring() }
            try writes(Store(queue: queue, now: now, bell: StorageBell(), previews: previews))
        }

        private init(queue: DatabaseQueue, now: @escaping @Sendable () -> Date, bell: StorageBell, previews: URL) {
            self.queue = queue
            self.now = now
            self.bell = bell
            self.previews = previews
        }
    }
#endif
