import OSLog

extension StorageFailure {
    /// Makes a write a person asked for. Nil when it went through. When it did not, the failure, logged under
    /// `title`: the screen says it, and a write that failed never looks done.
    static func writing(_ title: String, logger: Logger, _ write: () throws -> Void) -> Self? {
        do {
            try write()
            return nil
        } catch {
            let failure = Self(reason: String(describing: error))
            logger.error("\(title, privacy: .public): \(failure.reason, privacy: .public)")
            return failure
        }
    }
}
