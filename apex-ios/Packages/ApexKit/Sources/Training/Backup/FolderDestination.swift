import Foundation

/// The copies as files in one folder, every touch coordinated (`NSFileCoordinator`), as a folder iCloud Drive
/// syncs requires. The folder is asked for at each use, since iCloud can be turned off or on while the app runs;
/// it is made if missing. The Mac tests run this on a temporary folder.
public nonisolated struct FolderDestination: BackupDestination {
    private let folder: @Sendable () throws -> URL

    public init(folder: @escaping @Sendable () throws -> URL) {
        self.folder = folder
    }

    public func save(_ file: URL, as name: String) throws {
        let target = try made().appending(path: name)
        try coordinated(writing: target, options: .forReplacing) { target in
            try FileManager.default.moveItem(at: file, to: target)
        }
    }

    public func copies() throws -> [BackupCopy] {
        let folder = try made()
        return try coordinated(reading: folder) { folder in
            try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.fileSizeKey])
                .compactMap { file in
                    BackupCopy(
                        name: Self.copyName(file.lastPathComponent),
                        bytes: try file.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0)
                }
        }
    }

    public func fetch(_ copy: BackupCopy, to file: URL) throws {
        try coordinated(reading: try made().appending(path: copy.name)) { source in
            try FileManager.default.copyItem(at: source, to: file)
        }
    }

    public func remove(_ copy: BackupCopy) throws {
        try coordinated(writing: try made().appending(path: copy.name), options: .forDeleting) { file in
            try FileManager.default.removeItem(at: file)
        }
    }

    /// The name a file stands for: iCloud may show a copy that is only in the cloud as a hidden placeholder,
    /// `.apex-….sqlite.icloud`; reading the copy's own name downloads it (`fetch`).
    static func copyName(_ file: String) -> String {
        guard file.hasPrefix("."), file.hasSuffix(".icloud") else { return file }
        return String(file.dropFirst().dropLast(".icloud".count))
    }

    private func made() throws -> URL {
        let folder = try folder()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func coordinated<Result>(reading url: URL, _ body: (URL) throws -> Result) throws -> Result {
        var outcome: Swift.Result<Result, any Error>?
        var failure: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &failure) { url in
            outcome = Swift.Result { try body(url) }
        }
        return try Self.unwrapped(outcome, failure)
    }

    private func coordinated(
        writing url: URL, options: NSFileCoordinator.WritingOptions, _ body: (URL) throws -> Void
    ) throws {
        var outcome: Swift.Result<Void, any Error>?
        var failure: NSError?
        NSFileCoordinator().coordinate(writingItemAt: url, options: options, error: &failure) { url in
            outcome = Swift.Result { try body(url) }
        }
        try Self.unwrapped(outcome, failure)
    }

    /// What the coordinated access gave or threw, or the coordination's own error (then the access never ran).
    /// No room left is said as such.
    private static func unwrapped<Result>(_ outcome: Swift.Result<Result, any Error>?, _ failure: NSError?) throws
        -> Result
    {
        do {
            if let failure { throw failure }
            guard let outcome else { throw CocoaError(.fileNoSuchFile) }
            return try outcome.get()
        } catch let error as CocoaError where error.code == .fileWriteOutOfSpace {
            throw BackupFailure.full
        }
    }
}
