#if DEBUG
    import Foundation
    import Observation
    import OSLog
    import Training

    /// The lab's Backup (issue 224): so Ben can try the backup before Settings › Backup has its mocks. APEX Dev's
    /// own database and its own iCloud Drive folder only: the last copy, the last failure, the copies, Make a copy
    /// now, and Restore this copy after a plain confirm.
    @Observable public final class BackupLabModel {
        /// What a button asks before it is done.
        public enum Ask: Equatable, Sendable {
            case restore(BackupCopy)
            case undo

            public var title: String {
                switch self {
                case .restore(let copy):
                    "Replace everything in APEX Dev with the copy of \(BackupLabModel.moment(copy.madeAt))? "
                        + "What is there now is kept aside, so this can be undone."
                case .undo: "Put back what APEX Dev held before the last restore?"
                }
            }

            public var action: String {
                switch self {
                case .restore: "Restore"
                case .undo: "Undo restore"
                }
            }
        }

        /// The copies, newest first; nil until the first read.
        public private(set) var copies: Loaded<[BackupCopy]>?
        public private(set) var status: BackupStatus
        public private(set) var canUndo: Bool
        /// A copy or restore under way: the buttons wait.
        public private(set) var isWorking = false
        /// What was done last, once it went through.
        public private(set) var said: String?
        /// The dialog showing, until it is answered or dismissed.
        public var asking: Ask?
        /// A copy or restore that failed, for the alert.
        public var failure: StorageFailure?

        private let backups: Backups
        private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

        public init(backups: Backups) {
            self.backups = backups
            status = backups.status
            canUndo = backups.canUndoRestore
        }

        /// Reads the folder's copies and the status again.
        public func read() async {
            do {
                copies = .loaded(try await backups.copies())
            } catch {
                copies = .failed(StorageFailure(reason: String(describing: error)))
            }
            status = backups.status
            canUndo = backups.canUndoRestore
        }

        public func copyNow() async {
            await work("Make a copy now") {
                try await backups.copyNow()
                return "Copied · \(Self.moment(backups.status.lastCopy ?? .now))"
            }
        }

        public func ask(_ ask: Ask) {
            asking = ask
        }

        /// Does what the dialog asked, once it is confirmed.
        public func confirm(_ ask: Ask) async {
            asking = nil
            switch ask {
            case .restore(let copy):
                await work("Restore this copy") {
                    try await backups.restore(copy)
                    return "Restored the copy of \(Self.moment(copy.madeAt))"
                }
            case .undo:
                await work("Undo restore") {
                    try await backups.undoRestore()
                    return "Put back what was there before the restore"
                }
            }
        }

        /// A copy's line: when it was made, on this phone's clock, and its size.
        public static func line(_ copy: BackupCopy) -> String {
            "\(moment(copy.madeAt)) · \(copy.bytes.formatted(.byteCount(style: .file)))"
        }

        public static func moment(_ date: Date) -> String {
            date.formatted(.dateTime.month(.abbreviated).day().hour().minute().second())
        }

        private func work(_ title: String, _ action: () async throws -> String) async {
            isWorking = true
            said = nil
            do {
                said = try await action()
            } catch {
                let failure = StorageFailure(reason: String(describing: error))
                logger.error("\(title, privacy: .public): \(failure.reason, privacy: .public)")
                self.failure = failure
            }
            isWorking = false
            await read()
        }
    }
#endif
