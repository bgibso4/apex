/// What Start asks before it ends the program the app is on. The screen shows it as the system's alert.
/// The wording is a default: the design says "wording to come". The title and the button are the preview demo's.
public nonisolated struct StartQuestion: Equatable, Sendable {
    public let title: String
    public let message: String
    /// The button that goes ahead.
    public let confirm: String

    public init(title: String, message: String, confirm: String) {
        self.title = title
        self.message = message
        self.confirm = confirm
    }

    /// Asks whether to end `active` and start `program`. `active` is nil for a program this build does not have.
    init(ending active: String?, starting program: String) {
        self.init(
            title: "End \(active ?? "your current program") and start \(program)?",
            message: "Ending a program is final.",
            confirm: "Start \(program)"
        )
    }
}
