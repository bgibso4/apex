#if DEBUG
    import Observation

    /// The device lab: a screen in Debug builds where Ben tries a few values of a token on his phone (issue 96).
    /// It is shown over the app while it is open.
    @Observable public final class LabModel {
        public var isOpen = false
        /// The exhibits opened on top of the lab's list, the last one showing.
        public var path: [LabExhibit] = []
        /// The sample history, on the app's own database. Nil on a designed state's, which is made in memory.
        public var sampleHistory: SampleHistoryModel?
        /// The backup's copies, on the app's own database and folder. Nil where nothing is copied.
        public var backup: BackupLabModel?

        public init() {}

        /// Opens the lab straight at `exhibit`, as a `lab.<exhibit>` launch state asks.
        public func open(at exhibit: LabExhibit) {
            path = [exhibit]
            isOpen = true
        }
    }
#endif
