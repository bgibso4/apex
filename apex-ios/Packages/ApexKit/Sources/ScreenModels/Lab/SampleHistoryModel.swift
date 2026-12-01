#if DEBUG
    import Observation
    import OSLog

    /// The lab's sample history (APEX Dev, 2026-12-01): fill the database with weeks of sample workouts, or empty
    /// it. Both replace what is there, so each asks in the system's dialog first.
    @Observable public final class SampleHistoryModel {
        /// What a button asks before it is done.
        public enum Ask: Sendable {
            case fill
            case empty

            /// The dialog's question.
            public var title: String {
                switch self {
                case .fill: "Replace everything in APEX Dev with sample history?"
                case .empty: "Remove everything in APEX Dev?"
                }
            }

            /// The dialog's destructive button.
            public var action: String {
                switch self {
                case .fill: "Fill"
                case .empty: "Empty"
                }
            }
        }

        /// The dialog showing, until it is answered or dismissed.
        public var asking: Ask?
        /// What was done last, once it went through.
        public private(set) var said: String?
        /// A write that failed, for the alert.
        public var failure: StorageFailure?

        private let data: any SampleData
        private let logger = Logger(subsystem: "com.cadre.apex", category: "ScreenModels")

        public init(data: any SampleData) {
            self.data = data
        }

        public func ask(_ ask: Ask) {
            asking = ask
        }

        /// Does what the dialog asked, once it is confirmed.
        public func confirm(_ ask: Ask) {
            asking = nil
            said = nil
            var done: String?
            failure = StorageFailure.writing("Sample history", logger: logger) {
                switch ask {
                case .fill:
                    let summary = try data.fill()
                    done = "Filled · \(summary.workouts) workouts of \(summary.program) over \(summary.weeks) weeks"
                case .empty:
                    try data.empty()
                    done = "Emptied · APEX Dev starts from nothing"
                }
            }
            said = done
        }
    }
#endif
